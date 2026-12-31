module top (
    input  wire CLK,   // 48 MHz clock (confirm pin in your .pcf)
    output wire LED_G,
    output wire LED_B,
    output wire LED_R
);
    localparam [26:0] TICKS_2S = 27'd96_000_000; // 96,000,000

    reg [26:0] counter = 0;
    reg [1:0]  state   = 0; // 0: Green, 1: Blue, 2: Red

    always @(posedge CLK) begin
        if (counter == TICKS_2S - 1) begin
            counter <= 0;
            state   <= (state == 2'd2) ? 2'd0 : (state + 2'd1);
        end else begin
            counter <= counter + 27'd1;
        end
    end

    // Active-low RGB LEDs: 0 = ON, 1 = OFF
    assign LED_G = ~(state == 2'd0);
    assign LED_B = ~(state == 2'd1);
    assign LED_R = ~(state == 2'd2);
endmodule