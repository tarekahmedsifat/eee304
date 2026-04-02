`timescale 1ns / 1ps

module top (
    input  wire CLK100MHZ,
    input  wire CPU_RESETN,

    output wire [7:0] AN,
    output wire CA, CB, CC, CD, CE, CF, CG, DP
);

    // ----------------------------
    // 1 second sample enable
    // ----------------------------
    reg [26:0] counter;
    reg        sample_en;

    always @(posedge CLK100MHZ) begin
        if (!CPU_RESETN) begin
            counter   <= 0;
            sample_en <= 0;
        end else if (counter == 100_000_000) begin
            counter   <= 0;
            sample_en <= 1;
        end else begin
            counter   <= counter + 1;
            sample_en <= 0;
        end
    end

    // ----------------------------
    // XADC temperature module
    // ----------------------------
    wire signed [15:0] temp_c;

    ourproj xadc_inst (
        .clk(CLK100MHZ),
        .rst(!CPU_RESETN),
        .sample_en(sample_en),
        .raw_temp(),
        .temp_c(temp_c)
    );

    // ----------------------------
    // 7-segment display module
    // ----------------------------
    sevensegment seg_inst (
        .clk(CLK100MHZ),
        .temp_c_x100(temp_c),
        .AN(AN),
        .CA(CA), .CB(CB), .CC(CC), .CD(CD),
        .CE(CE), .CF(CF), .CG(CG), .DP(DP)
    );

endmodule
