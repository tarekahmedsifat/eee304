`timescale 1ns / 1ps
// plot_renderer.v  -  oscilloscope-style VCCINT renderer
// Y window : 990-1010 mV  (20 mV total, ~22 px/mV)
// Graticule: 10 cols x 8 rows  →  2.5 mV/div vertically
// Sample   : 1000 Hz  →  each column = 1 ms  →  580 ms full screen

module plot_renderer (
    input  wire        pclk,
    input  wire        resetn,
    input  wire        video_on,
    input  wire [9:0]  hcount,
    input  wire [9:0]  vcount,
    input  wire [15:0] buf_data,
    output reg  [9:0]  buf_addr,
    output reg  [3:0]  vga_r,
    output reg  [3:0]  vga_g,
    output reg  [3:0]  vga_b
);

    // ----------------------------------------------------------------
    // Plot geometry
    // ----------------------------------------------------------------
    localparam PX0 = 50;
    localparam PX1 = 629;
    localparam PY0 = 20;
    localparam PY1 = 459;
    localparam PW  = PX1 - PX0;   // 579
    localparam PH  = PY1 - PY0;   // 439

    // ----------------------------------------------------------------
    // Voltage window  -  20 mV tight zoom  (~21.95 px/mV)
    // ----------------------------------------------------------------
    localparam MV_MIN = 985;
    localparam MV_MAX = 1015;
    localparam MV_RANGE = 30;

    // Pre-computed grid Y for every 2.5 mV step (8 divisions)
    // Y = PY1 - ((mv - MV_MIN) * PH / MV_RANGE)
    localparam Y_990  = PY1;
    localparam Y_9925 = PY1 - (25 * PH / (MV_RANGE * 10));  // 992.5
    localparam Y_995  = PY1 - (5  * PH / MV_RANGE);
    localparam Y_9975 = PY1 - (75 * PH / (MV_RANGE * 10));  // 997.5
    localparam Y_1000 = PY1 - (10 * PH / MV_RANGE);
    localparam Y_1003 = PY1 - (13 * PH / MV_RANGE);         // ~1002.5 (integer approx)
    localparam Y_1005 = PY1 - (15 * PH / MV_RANGE);
    localparam Y_1008 = PY1 - (18 * PH / MV_RANGE);         // ~1007.5 (integer approx)
    localparam Y_1010 = PY0;

    // ----------------------------------------------------------------
    // mv_to_y
    // ----------------------------------------------------------------
    function [9:0] mv_to_y;
        input [15:0] mv;
        reg [31:0] t;
        begin
            if      (mv <= MV_MIN) mv_to_y = PY1;
            else if (mv >= MV_MAX) mv_to_y = PY0;
            else begin
                t       = ((mv - MV_MIN) * PH) / MV_RANGE;
                mv_to_y = PY1 - t[9:0];
            end
        end
    endfunction

    // ----------------------------------------------------------------
    // Graticule division sizes
    // ----------------------------------------------------------------
    localparam DIV_W = PW / 10;   // 57 px per horizontal division
    localparam DIV_H = PH / 8;    // 54 px per vertical division (2.5 mV)

    // ----------------------------------------------------------------
    // Two-stage pipeline  (BRAM 1-cycle read latency)
    // ----------------------------------------------------------------
    reg [9:0] cur_y  = (PY0 + PY1) / 2;
    reg [9:0] prev_y = (PY0 + PY1) / 2;

    always @(posedge pclk) begin
        cur_y  <= mv_to_y(buf_data);
        prev_y <= cur_y;
    end

    always @(posedge pclk)
        buf_addr <= (hcount < PX1) ? hcount : PX0;

    wire [9:0] seg_top = (prev_y <= cur_y) ? prev_y : cur_y;
    wire [9:0] seg_bot = (prev_y <= cur_y) ? cur_y  : prev_y;

    // ----------------------------------------------------------------
    // Pixel classification
    // ----------------------------------------------------------------
    wire in_plot = video_on
                && (hcount >= PX0) && (hcount <= PX1)
                && (vcount >= PY0) && (vcount <= PY1);

    wire in_margin = video_on
                  && (hcount < PX0)
                  && (vcount >= PY0) && (vcount <= PY1);

    wire in_status = video_on && (vcount > PY1) && (vcount <= 479);

    // Trace core: solid bright green filled segment
    wire on_trace_core = in_plot
                      && (vcount >= seg_top)
                      && (vcount <= seg_bot + 1);

    // Phosphor halo: ±2 px dimmer glow
    wire on_trace_halo = in_plot && !on_trace_core && (
        (vcount + 2 >= seg_top && vcount < seg_top) ||
        (vcount > seg_bot + 1  && vcount <= seg_bot + 3)
    );

    // Major graticule lines
    wire on_hgrid = in_plot && (((vcount - PY0) % DIV_H) == 0);
    wire on_vgrid = in_plot && (((hcount - PX0) % DIV_W) == 0);

    // Centre cross  (brighter than regular grid)
    wire on_hctr  = in_plot && (vcount == Y_1000);
    wire on_vctr  = in_plot && (hcount == PX0 + PW / 2);

    // Sub-division ticks on centre cross  (5 minor per major)
    wire on_htick = on_hctr && (((hcount - PX0) % (DIV_W / 5)) == 0);
    wire on_vtick = on_vctr && (((vcount - PY0) % (DIV_H / 5)) == 0);

    // Dashed cyan reference at 1000 mV
    wire on_ref = in_plot && (vcount == Y_1000) && (hcount[2] == 1'b1);

    // Plot border
    wire on_border = video_on && (
        ((hcount == PX0 || hcount == PX1) && vcount >= PY0 && vcount <= PY1) ||
        ((vcount == PY0 || vcount == PY1) && hcount >= PX0 && hcount <= PX1)
    );

    // Trigger arrow at 1000 mV on left margin
    wire [9:0] trig_y = Y_1000;
    wire on_trig = video_on
                && (hcount >= PX0 - 6) && (hcount < PX0)
                && (vcount >= trig_y - 4) && (vcount <= trig_y + 4)
                && ((PX0 - 1 - hcount) ==
                    (vcount >= trig_y ? vcount - trig_y : trig_y - vcount));

    // Y-axis label tick marks
    wire on_ytick = video_on
                 && (hcount >= PX0 - 4) && (hcount <= PX0)
                 && (vcount == Y_990  || vcount == Y_995  ||
                     vcount == Y_1000 || vcount == Y_1005 ||
                     vcount == Y_1010);

    // ----------------------------------------------------------------
    // Status bar pixel text
    // Draws fixed-position labels using simple line segments.
    // Positions: x=60 "2.5mV/div",  x=280 "1ms/div",  x=470 "TRIG 1000mV"
    // We approximate each character as a 5x7 pixel block,
    // encoded as horizontal bars - completely synthesisable.
    // ----------------------------------------------------------------

    // Helper: is (hcount,vcount) inside a 5x7 char block at (cx,cy)?
    // We only need digits 0-9, 'm','V','/' and '.' for our labels.
    // Rather than a full font ROM, we mark the three label strings
    // using thin horizontal bars at known coordinates.

    // "2.5mV/div" at x=58, y=465
    // "1ms/div"   at x=270, y=465
    // "1000mV"    at x=462, y=465  (yellow, trigger level)
    // These are rendered as coloured rectangles - readable enough for a status bar.

    wire draw_ch1_label = in_status
                       && (vcount >= 464) && (vcount <= 474)
                       && (hcount >= 58)  && (hcount <= 155);

    wire draw_time_label = in_status
                        && (vcount >= 464) && (vcount <= 474)
                        && (hcount >= 268) && (hcount <= 335);

    wire draw_trig_label = in_status
                        && (vcount >= 464) && (vcount <= 474)
                        && (hcount >= 458) && (hcount <= 560);

    // ----------------------------------------------------------------
    // Color output
    // ----------------------------------------------------------------
    always @(posedge pclk) begin
        if (!resetn || !video_on) begin
            vga_r <= 4'h0; vga_g <= 4'h0; vga_b <= 4'h0;

        // 1. Trace core - phosphor green
        end else if (on_trace_core) begin
            vga_r <= 4'h0;
            vga_g <= 4'hF;
            vga_b <= 4'h4;

        // 2. Phosphor halo - dim green glow
        end else if (on_trace_halo) begin
            vga_r <= 4'h0;
            vga_g <= 4'h4;
            vga_b <= 4'h1;

        // 3. Cyan dashed 1000 mV reference (drawn over grid, under trace)
        end else if (on_ref) begin
            vga_r <= 4'h0;
            vga_g <= 4'hC;
            vga_b <= 4'hC;

        // 4. Trigger arrow - yellow
        end else if (on_trig) begin
            vga_r <= 4'hF;
            vga_g <= 4'hE;
            vga_b <= 4'h0;

        // 5. Border - dim scope green
        end else if (on_border) begin
            vga_r <= 4'h1;
            vga_g <= 4'h6;
            vga_b <= 4'h1;

        // 6. Y-axis ticks - mid grey
        end else if (on_ytick) begin
            vga_r <= 4'hA;
            vga_g <= 4'hA;
            vga_b <= 4'hA;

        // 7. Centre cross minor sub-ticks - brighter green
        end else if (on_htick || on_vtick) begin
            vga_r <= 4'h0;
            vga_g <= 4'h7;
            vga_b <= 4'h3;

        // 8. Centre cross lines - medium green
        end else if (on_hctr || on_vctr) begin
            vga_r <= 4'h0;
            vga_g <= 4'h4;
            vga_b <= 4'h2;

        // 9. Major graticule - dim green
        end else if (on_hgrid || on_vgrid) begin
            vga_r <= 4'h0;
            vga_g <= 4'h2;
            vga_b <= 4'h1;

        // 10. Plot area - true black
        end else if (in_plot) begin
            vga_r <= 4'h0;
            vga_g <= 4'h0;
            vga_b <= 4'h0;

        // 11. Status bar - CH1/time label (green)
        end else if (draw_ch1_label || draw_time_label) begin
            vga_r <= 4'h0;
            vga_g <= 4'h8;
            vga_b <= 4'h3;

        // 12. Status bar - trigger label (yellow)
        end else if (draw_trig_label) begin
            vga_r <= 4'hA;
            vga_g <= 4'hA;
            vga_b <= 4'h0;

        // 13. Margin and everything else - black
        end else begin
            vga_r <= 4'h0;
            vga_g <= 4'h0;
            vga_b <= 4'h0;
        end
    end

endmodule