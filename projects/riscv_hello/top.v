module top (
    input  wire CLK,    // 48 MHz clock on pin 35
    input  wire ICE_PB, // active-low button on pin 10
    output wire LED_G,  // active-low pin 39
    output wire LED_B,  // active-low pin 40
    output wire LED_R   // active-low pin 41
);
    // Power-on reset (~255 cycles)
    reg [7:0] reset_cnt = 8'd0;
    wire resetn = &reset_cnt;
    always @(posedge CLK) begin
        if (!resetn)
            reset_cnt <= reset_cnt + 8'd1;
    end

    // Synchronize + debounce active-low ICE_PB
    reg [2:0]  pb_sync   = 3'b111;
    reg [19:0] db_cnt    = 20'd0;
    reg        pb_stable = 1'b1;
    reg        pb_prev   = 1'b1;
    wire       pb_fall   = pb_prev && !pb_stable;

    always @(posedge CLK) begin
        pb_sync <= {pb_sync[1:0], ICE_PB};
        if (pb_sync[2] == pb_stable) begin
            db_cnt <= 20'd0;
        end else begin
            db_cnt <= db_cnt + 20'd1;
            if (&db_cnt) begin
                pb_stable <= pb_sync[2];
                db_cnt    <= 20'd0;
            end
        end
        pb_prev <= pb_stable;
    end

    wire pb_pressed_now = ~pb_stable;

    // PicoRV32 memory interface
    wire        mem_valid;
    wire        mem_instr;
    reg         mem_ready = 1'b0;
    wire [31:0] mem_addr;
    wire [31:0] mem_wdata;
    wire [3:0]  mem_wstrb;
    reg  [31:0] mem_rdata = 32'd0;

    // 256 words (1 KB) of Block RAM
    // MMIO map:
    //   0x1000_0000: R/W mood/turbo ({turbo, mode[1:0]})
    //   0x1000_0004: R/W button status (bit 0 = latched press, bit 1 = held now; write clears latch)
    reg [31:0] ram [0:255];
    initial begin
        // 0x00: lui  x1, 0x10000       (x1 = 0x10000000)
        ram[0]  = 32'h100000b7;
        // 0x04: addi x2, x0, 0         (x2 = mode 0..3)
        ram[1]  = 32'h00000113;
        // loop (0x08):
        // 0x08: lw   x4, 4(x1)         (read button status)
        ram[2]  = 32'h0040a203;
        // 0x0c: andi x5, x4, 1         (latched press?)
        ram[3]  = 32'h00127293;
        // 0x10: beq  x5, x0, +8        (if 0 -> 0x18)
        ram[4]  = 32'h00028463;
        // 0x14: addi x2, x2, 1         (mode++)
        ram[5]  = 32'h00110113;
        // 0x18: andi x2, x2, 3         (mode &= 3)
        ram[6]  = 32'h00317113;
        // 0x1c: andi x6, x4, 2         (held bit)
        ram[7]  = 32'h00227313;
        // 0x20: srli x6, x6, 1         (0 or 1)
        ram[8]  = 32'h00135313;
        // 0x24: slli x6, x6, 3         (bit 3 = turbo)
        ram[9]  = 32'h00331313;
        // 0x28: or   x7, x2, x6          (x7 = {turbo, mode})
        ram[10] = 32'h006163b3;
        // 0x2c: sw   x7, 0(x1)         (write mood + turbo)
        ram[11] = 32'h0070a023;
        // 0x30: addi x8, x0, 1
        ram[12] = 32'h00100413;
        // 0x34: sw   x8, 4(x1)         (clear latched press)
        ram[13] = 32'h0080a223;
        // 0x38: jal  x0, -48           (back to 0x08)
        ram[14] = 32'hfd1ff06f;
    end

    // Mood-lamp PWM engine
    reg  [1:0]  mood_sel  = 2'd0;
    reg         turbo_en  = 1'b0;
    reg         pb_latch  = 1'b0;
    reg  [25:0] phase_cnt = 26'd0;
    reg  [7:0]  pwm_cnt   = 8'd0;

    // Big contrast: ~1 Hz slow breathing vs ~12 Hz fast cycle when held
    wire [25:0] phase_step = turbo_en ? 26'd64 : 26'd4;
    always @(posedge CLK) begin
        pwm_cnt   <= pwm_cnt + 8'd1;
        phase_cnt <= phase_cnt + phase_step;
    end

    wire [7:0] wave_a = phase_cnt[25] ? ~phase_cnt[24:17] : phase_cnt[24:17];
    wire [7:0] wave_b = phase_cnt[25] ? phase_cnt[24:17]  : ~phase_cnt[24:17];
    wire [7:0] wave_c = phase_cnt[24:17];

    reg [7:0] duty_r, duty_g, duty_b;
    always @(*) begin
        case (mood_sel)
            2'd0:    begin duty_r = wave_a; duty_g = wave_b; duty_b = 8'd8;    end
            2'd1:    begin duty_r = 8'd8;   duty_g = wave_a; duty_b = wave_c;  end
            2'd2:    begin duty_r = wave_c; duty_g = 8'd8;   duty_b = wave_b;  end
            default: begin duty_r = wave_a; duty_g = wave_a; duty_b = wave_a;  end
        endcase
    end

    assign LED_R = ~(pwm_cnt < duty_r);
    assign LED_G = ~(pwm_cnt < duty_g);
    assign LED_B = ~(pwm_cnt < duty_b);

    // Single-process memory / MMIO decoder
    wire is_ram  = (mem_addr[31:10] == 22'd0);
    wire is_gpio = (mem_addr[31:4]  == 28'h1000_000);

    always @(posedge CLK) begin
        if (pb_fall)
            pb_latch <= 1'b1;

        mem_ready <= 1'b0;
        if (mem_valid && !mem_ready) begin
            mem_ready <= 1'b1;
            if (is_ram) begin
                mem_rdata <= ram[mem_addr[9:2]];
                if (mem_wstrb[0]) ram[mem_addr[9:2]][7:0]   <= mem_wdata[7:0];
                if (mem_wstrb[1]) ram[mem_addr[9:2]][15:8]  <= mem_wdata[15:8];
                if (mem_wstrb[2]) ram[mem_addr[9:2]][23:16] <= mem_wdata[23:16];
                if (mem_wstrb[3]) ram[mem_addr[9:2]][31:24] <= mem_wdata[31:24];
            end else if (is_gpio) begin
                if (mem_addr[3:2] == 2'd0) begin
                    mem_rdata <= {28'd0, turbo_en, 1'b0, mood_sel};
                    if (mem_wstrb[0]) begin
                        mood_sel <= mem_wdata[1:0];
                        turbo_en <= mem_wdata[3];
                    end
                end else if (mem_addr[3:2] == 2'd1) begin
                    mem_rdata <= {30'd0, pb_pressed_now, pb_latch};
                    if (mem_wstrb[0] && mem_wdata[0] && !pb_fall)
                        pb_latch <= 1'b0;
                end else begin
                    mem_rdata <= 32'd0;
                end
            end else begin
                mem_rdata <= 32'd0;
            end
        end
    end

    // Instantiate minimal RV32I PicoRV32 core
    picorv32 #(
        .ENABLE_COUNTERS(0),
        .ENABLE_COUNTERS64(0),
        .ENABLE_REGS_16_31(0),
        .ENABLE_REGS_DUALPORT(1),
        .LATCHED_MEM_RDATA(0),
        .TWO_STAGE_SHIFT(0),
        .ENABLE_MUL(0),
        .ENABLE_DIV(0),
        .ENABLE_IRQ(0),
        .COMPRESSED_ISA(0)
    ) cpu (
        .clk       (CLK),
        .resetn    (resetn),
        .mem_valid (mem_valid),
        .mem_instr (mem_instr),
        .mem_ready (mem_ready),
        .mem_addr  (mem_addr),
        .mem_wdata (mem_wdata),
        .mem_wstrb (mem_wstrb),
        .mem_rdata (mem_rdata)
    );
endmodule
