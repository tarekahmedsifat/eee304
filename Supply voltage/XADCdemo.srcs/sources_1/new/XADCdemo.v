//==============================================================================
// XADCdemo v4 - Nexys A7-100T
// Segment patterns hardcoded from Nexys A7 schematic directly
// No encoding functions - zero ambiguity
//==============================================================================
`timescale 1ns / 1ps

module XADCdemo (
    input         CLK100MHZ,
    input         vauxp3,
    input         vauxn3,
    input         vp_in,
    input         vn_in,
    output [15:0] LED,
    output [7:0]  an,
    output        dp,
    output [6:0]  seg
);
    wire        eoc, drdy;
    wire [15:0] xadc_raw;
    wire [3:0]  d0,d1,d2,d3,d4,d5,d6,d7;

    xadc_wiz_0 u_xadc (
        .dclk_in(CLK100MHZ), .daddr_in(8'h13),
        .den_in(eoc),        .di_in(16'd0),
        .dwe_in(1'b0),       .reset_in(1'b0),
        .vauxp3(vauxp3),     .vauxn3(vauxn3),
        .vp_in(vp_in),       .vn_in(vn_in),
        .eoc_out(eoc),       .drdy_out(drdy),
        .do_out(xadc_raw),
        .busy_out(), .alarm_out(), .channel_out()
    );

    LEDBar     u_led  (.clk(CLK100MHZ),.drdy(drdy),.raw(xadc_raw),.led(LED));
    VoltCalc   u_calc (.clk(CLK100MHZ),.drdy(drdy),.raw(xadc_raw),
                       .d0(d0),.d1(d1),.d2(d2),.d3(d3),
                       .d4(d4),.d5(d5),.d6(d6),.d7(d7));
    SegDriver  u_seg  (.clk(CLK100MHZ),
                       .d0(d0),.d1(d1),.d2(d2),.d3(d3),
                       .d4(d4),.d5(d5),.d6(d6),.d7(d7),
                       .an(an),.dp(dp),.seg(seg));
endmodule

//==============================================================================
// LED BAR
//==============================================================================
module LEDBar (
    input             clk, drdy,
    input  [15:0]     raw,
    output reg [15:0] led
);
    always @(posedge clk)
        if (drdy)
            case (raw[15:12])
                4'd0:  led <= 16'b0000000000000001;
                4'd1:  led <= 16'b0000000000000011;
                4'd2:  led <= 16'b0000000000000111;
                4'd3:  led <= 16'b0000000000001111;
                4'd4:  led <= 16'b0000000000011111;
                4'd5:  led <= 16'b0000000000111111;
                4'd6:  led <= 16'b0000000001111111;
                4'd7:  led <= 16'b0000000011111111;
                4'd8:  led <= 16'b0000000111111111;
                4'd9:  led <= 16'b0000001111111111;
                4'd10: led <= 16'b0000011111111111;
                4'd11: led <= 16'b0000111111111111;
                4'd12: led <= 16'b0001111111111111;
                4'd13: led <= 16'b0011111111111111;
                4'd14: led <= 16'b0111111111111111;
                4'd15: led <= 16'b1111111111111111;
                default: led <= 16'b0000000000000001;
            endcase
endmodule

//==============================================================================
// VOLTAGE CALCULATOR
//==============================================================================
module VoltCalc (
    input             clk, drdy,
    input  [15:0]     raw,
    output reg [3:0]  d0,d1,d2,d3,d4,d5,d6,d7
);
    localparam REFRESH = 32'd10_000_000;
    reg [31:0] cnt   = 0;
    reg [11:0] raw12 = 0;
    reg [31:0] val   = 0;

    always @(posedge clk) begin
        if (drdy) raw12 <= raw[15:4];

        if (cnt >= REFRESH) begin
            cnt <= 0;
            if (raw12 >= 12'd4093) begin
                d7<=0; d6<=1; d5<=0; d4<=0; d3<=0; d2<=0; d1<=0; d0<=0;
            end else begin
                val <= (raw12 * 32'd244141) / 32'd1000;
                d0  <= (val          ) % 10;
                d1  <= (val / 10     ) % 10;
                d2  <= (val / 100    ) % 10;
                d3  <= (val / 1000   ) % 10;
                d4  <= (val / 10000  ) % 10;
                d5  <= (val / 100000 ) % 10;
                d6  <= (val / 1000000) % 10;
                d7  <= 4'd0;
            end
        end else
            cnt <= cnt + 1;
    end
endmodule

//==============================================================================
// 7-SEGMENT DRIVER
//
// Nexys A7 physical segment connections (from Digilent schematic):
//
//   FPGA Pin | Segment | Our port
//   ---------+---------+---------
//     T10    |   CG    | seg[6]
//     R10    |   CF    | seg[5]
//     K16    |   CE    | seg[4]
//     K13    |   CD    | seg[3]
//     P15    |   CC    | seg[2]
//     T11    |   CB    | seg[1]
//     L18    |   CA    | seg[0]
//     H15    |   DP    | dp
//
// Segment layout:
//      --A--
//     |     |
//     F     B
//     |     |
//      --G--
//     |     |
//     E     C
//     |     |
//      --D--
//
// seg port = {CG,CF,CE,CD,CC,CB,CA} = {seg6,seg5,seg4,seg3,seg2,seg1,seg0}
// ALL active LOW (0 = segment ON)
//
// Digit patterns (active low, GFEDCBA order):
//   0 → segments A B C D E F on, G off  → 1000000
//   1 → segments B C on               → 1111001
//   2 → segments A B D E G on         → 0100100
//   3 → segments A B C D G on         → 0110000
//   4 → segments B C F G on           → 0011001
//   5 → segments A C D F G on         → 0010010
//   6 → segments A C D E F G on       → 0000010
//   7 → segments A B C on             → 1111000
//   8 → all segments on               → 0000000
//   9 → segments A B C D F G on       → 0010000
//==============================================================================
module SegDriver (
    input        clk,
    input  [3:0] d0,d1,d2,d3,d4,d5,d6,d7,
    output reg [7:0] an,
    output reg       dp,
    output reg [6:0] seg
);
    // Segment constants - GFEDCBA, active LOW
    localparam SEG_0 = 7'b0000001;
    localparam SEG_1 = 7'b1001111;
    localparam SEG_2 = 7'b0010010;
    localparam SEG_3 = 7'b0000110;
    localparam SEG_4 = 7'b1001100;
    localparam SEG_5 = 7'b0100100;
    localparam SEG_6 = 7'b0100000;
    localparam SEG_7 = 7'b0001111;
    localparam SEG_8 = 7'b0000000;
    localparam SEG_9 = 7'b0000100;
    localparam SEG_BLANK = 7'b1111111;

    // Scan clock: 100MHz / 50000 / 2 = 1kHz
    reg [15:0] div  = 0;
    reg        sclk = 0;
    always @(posedge clk) begin
        if (div == 16'd49_999) begin div <= 0; sclk <= ~sclk; end
        else div <= div + 1;
    end

    reg [2:0] sel = 0;
    always @(posedge sclk) sel <= sel + 1;

    // Convert BCD digit to segment pattern
    function [6:0] seg_of;
        input [3:0] d;
        case (d)
            4'd0: seg_of = SEG_0;
            4'd1: seg_of = SEG_1;
            4'd2: seg_of = SEG_2;
            4'd3: seg_of = SEG_3;
            4'd4: seg_of = SEG_4;
            4'd5: seg_of = SEG_5;
            4'd6: seg_of = SEG_6;
            4'd7: seg_of = SEG_7;
            4'd8: seg_of = SEG_8;
            4'd9: seg_of = SEG_9;
            default: seg_of = SEG_BLANK;
        endcase
    endfunction

    // Fully registered output on sclk
    always @(posedge sclk) begin
        case (sel)
            // an is active LOW - only selected digit pulled low
            // dp active LOW - only digit 6 gets decimal point
            3'd0: begin an<=8'b11111110; dp<=1'b1; seg<=seg_of(d0); end
            3'd1: begin an<=8'b11111101; dp<=1'b1; seg<=seg_of(d1); end
            3'd2: begin an<=8'b11111011; dp<=1'b1; seg<=seg_of(d2); end
            3'd3: begin an<=8'b11110111; dp<=1'b1; seg<=seg_of(d3); end
            3'd4: begin an<=8'b11101111; dp<=1'b1; seg<=seg_of(d4); end
            3'd5: begin an<=8'b11011111; dp<=1'b1; seg<=seg_of(d5); end
            3'd6: begin an<=8'b10111111; dp<=1'b0; seg<=seg_of(d6); end
            3'd7: begin an<=8'b01111111; dp<=1'b1; seg<=seg_of(d7); end
            default: begin an<=8'hFF; dp<=1'b1; seg<=SEG_BLANK; end
        endcase
    end

endmodule