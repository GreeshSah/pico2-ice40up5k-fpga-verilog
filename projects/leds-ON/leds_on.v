module top (
    output wire LED_G,
    output wire LED_B,
    output wire LED_R
);
    // On most iCE40 RGB LEDs, 0 = ON (active-low open-drain/sink) and 1 = OFF.
    // Change to 1'b1 if your board's LEDs are active-high.
    assign LED_R = 1'b0;
    assign LED_G = 1'b0;
    assign LED_B = 1'b0;
endmodule