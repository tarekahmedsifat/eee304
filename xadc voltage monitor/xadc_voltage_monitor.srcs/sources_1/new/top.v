`timescale 1ns / 1ps
module top (
    input  wire        CLK100MHZ,
    input  wire        CPU_RESETN,
    // Seven-segment (unchanged)
    output wire [7:0]  AN,
    output wire        CA, CB, CC, CD, CE, CF, CG, DP,
    // VGA (Nexys A7: 4-bit per channel)
    output wire [3:0]  VGA_R,
    output wire [3:0]  VGA_G,
    output wire [3:0]  VGA_B,
    output wire        VGA_HS,
    output wire        VGA_VS
);

    // ── 1 Hz sample strobe ──────────────────────────────────────────────────
    reg [26:0] counter;
    reg        sample_en;
    always @(posedge CLK100MHZ) begin
        if (!CPU_RESETN) begin
            counter   <= 0;
            sample_en <= 0;
        end else if (counter == 1_000_000 - 1) begin
            counter   <= 0;
            sample_en <= 1;
        end else begin
            counter   <= counter + 1;
            sample_en <= 0;
        end
    end

    // ── XADC ────────────────────────────────────────────────────────────────
    wire [15:0] vccint_mv;
    xadc_vccint vcc_inst (
        .clk      (CLK100MHZ),
        .rst      (!CPU_RESETN),
        .sample_en(sample_en),
        .raw_vccint(),
        .vccint_mv(vccint_mv)
    );

    // ── Seven-segment (unchanged) ────────────────────────────────────────────
    sevensegment seg (
        .clk      (CLK100MHZ),
        .voltage_mv(vccint_mv),
        .AN(AN),
        .CA(CA), .CB(CB), .CC(CC), .CD(CD),
        .CE(CE), .CF(CF), .CG(CG), .DP(DP)
    );

    // ── 25 MHz pixel clock ───────────────────────────────────────────────────
    wire pclk, pll_locked;
    clk_25mhz pll_inst (
        .clk_in (CLK100MHZ),
        .resetn (CPU_RESETN),
        .clk_out(pclk),
        .locked (pll_locked)
    );

    wire resetn_vga = CPU_RESETN & pll_locked;

    // ── VGA sync ─────────────────────────────────────────────────────────────
    wire        video_on;
    wire [9:0]  hcount, vcount;
    vga_sync sync_inst (
        .pclk    (pclk),
        .resetn  (resetn_vga),
        .hsync   (VGA_HS),
        .vsync   (VGA_VS),
        .video_on(video_on),
        .hcount  (hcount),
        .vcount  (vcount)
    );

    // ── Waveform buffer ──────────────────────────────────────────────────────
    wire [9:0]  buf_addr;
    wire [15:0] buf_data;
    wave_buffer wbuf (
        .clk     (CLK100MHZ),
        .resetn  (CPU_RESETN),
        .wr_en   (sample_en),
        .data_in (vccint_mv),
        .rd_addr (buf_addr),
        .data_out(buf_data)
    );

    // ── Plot renderer ────────────────────────────────────────────────────────
    plot_renderer renderer (
        .pclk    (pclk),
        .resetn  (resetn_vga),
        .video_on(video_on),
        .hcount  (hcount),
        .vcount  (vcount),
        .buf_data(buf_data),
        .buf_addr(buf_addr),
        .vga_r   (VGA_R),
        .vga_g   (VGA_G),
        .vga_b   (VGA_B)
    );

endmodule