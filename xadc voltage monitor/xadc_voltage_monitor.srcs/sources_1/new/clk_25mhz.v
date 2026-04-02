// clk_25mhz.v  -  generates 25.175 MHz from 100 MHz using MMCM
// Nexys A7-100T  (Artix-7)
module clk_25mhz (
    input  wire clk_in,
    input  wire resetn,
    output wire clk_out,
    output wire locked
);
    wire clkfb;
    MMCME2_BASE #(
        .CLKIN1_PERIOD  (10.0),   // 100 MHz input
        .CLKFBOUT_MULT_F(10.0),   // VCO = 1000 MHz
        .CLKOUT0_DIVIDE_F(39.75), // ~25.157 MHz (close enough for VGA)
        .DIVCLK_DIVIDE  (1)
    ) mmcm_inst (
        .CLKIN1  (clk_in),
        .CLKFBIN (clkfb),
        .RST     (~resetn),
        .PWRDWN  (1'b0),
        .CLKFBOUT(clkfb),
        .CLKOUT0 (clk_out),
        .LOCKED  (locked)
    );
endmodule