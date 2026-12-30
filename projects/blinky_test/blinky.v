module top (
    output wire LED_G,
    output wire LED_B,
    output wire LED_R
);
    reg [25:0] counter = 0;

    always @(posedge CLK) begin
        counter <= counter + 1'b1;
    end

    // Active-low RGB LEDs: ~bit turns the LED on
    assign LED_G = ~counter[25]; // slowest blink
    assign LED_B = ~counter[24]; // ~2x faster than LED_G
    assign LED_R = 1'b1;         // off (1 = inactive on active-low)
endmodule