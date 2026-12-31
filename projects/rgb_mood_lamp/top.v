module top (
    input  wire CLK,    // 48 MHz clock on pin 35
    input  wire ICE_PB, // active-low onboard button on pin 10
    output wire LED_G,  // active-low pin 39
    output wire LED_B,  // active-low pin 40
    output wire LED_R   // active-low pin 41
);
    // --- 1. Button synchronizer + debounce (~21 ms at 48 MHz) ---
    reg [1:0]  btn_sync = 2'b11; // active-low idle HIGH
    reg [19:0] btn_cnt  = 20'd0;
    reg        btn_db   = 1'b1;  // debounced button state
    reg        btn_prev = 1'b1;
    reg [1:0]  mode     = 2'd0;  // 0..3 behavior modes

    always @(posedge CLK) begin
        // Synchronize button to CLK domain
        btn_sync <= {btn_sync[0], ICE_PB};

        // Update debounced state only after ~21 ms of stability
        if (btn_sync[1] == btn_db) begin
            btn_cnt <= 20'd0;
        end else begin
            btn_cnt <= btn_cnt + 20'd1;
            if (&btn_cnt) begin
                btn_db <= btn_sync[1];
            end
        end

        // Detect falling edge (press: 1 -> 0) and cycle mode
        btn_prev <= btn_db;
        if (btn_prev && !btn_db) begin
            mode <= mode + 2'd1;
        end
    end

    // --- 2. Timing counters ---
    reg [7:0]  pwm_cnt = 8'd0;
    reg [25:0] phase   = 26'd0;

    always @(posedge CLK) begin
        pwm_cnt <= pwm_cnt + 8'd1;
        phase   <= phase + 26'd1;
    end

    // Mode 0: Smooth breathing RGB cycle
    wire [7:0] ramp   = phase[25] ? ~phase[24:17] : phase[24:17];
    wire [7:0] duty_g = (phase[25:24] == 2'd0) ? ramp : 8'd0;
    wire [7:0] duty_b = (phase[25:24] == 2'd1) ? ramp : 8'd0;
    wire [7:0] duty_r = (phase[25:24] == 2'd2) ? ramp : 8'd0;

    wire g_m0 = ~(pwm_cnt < duty_g);
    wire b_m0 = ~(pwm_cnt < duty_b);
    wire r_m0 = ~(pwm_cnt < duty_r);

    // Mode 1: Fast strobe (one color at a time)
    wire g_m1 = ~(phase[23:22] == 2'd0);
    wire b_m1 = ~(phase[23:22] == 2'd1);
    wire r_m1 = ~(phase[23:22] == 2'd2);

    // Mode 2: Slow 3-bit binary counter (all 8 RGB combos)
    wire g_m2 = ~phase[23];
    wire b_m2 = ~phase[24];
    wire r_m2 = ~phase[25];

    // Mode 3: All ON (active-low: 0 = ON)
    wire g_m3 = 1'b0;
    wire b_m3 = 1'b0;
    wire r_m3 = 1'b0;

    // --- 3. Output mux based on mode ---
    assign LED_G = (mode == 2'd0) ? g_m0 :
                   (mode == 2'd1) ? g_m1 :
                   (mode == 2'd2) ? g_m2 : g_m3;

    assign LED_B = (mode == 2'd0) ? b_m0 :
                   (mode == 2'd1) ? b_m1 :
                   (mode == 2'd2) ? b_m2 : b_m3;

    assign LED_R = (mode == 2'd0) ? r_m0 :
                   (mode == 2'd1) ? r_m1 :
                   (mode == 2'd2) ? r_m2 : r_m3;
endmodule