`timescale 1ns / 1ps

module sevensegment (
    input  wire        clk,           // 100 MHz
    input  wire [15:0] voltage_mv,     // Voltage in millivolts (e.g. 1004)

    output reg  [7:0]  AN,             // Anodes (active low)
    output reg         CA, CB, CC, CD, CE, CF, CG, DP
);

    // --------------------------------------------------
    // Clock divider (~1 kHz multiplex refresh)
    // --------------------------------------------------
    reg [16:0] div_cnt = 0;
    reg [2:0]  digit_sel = 0;

    always @(posedge clk) begin
        div_cnt <= div_cnt + 1;
        if (div_cnt == 100_000) begin
            div_cnt   <= 0;
            digit_sel <= digit_sel + 1;
        end
    end

    // --------------------------------------------------
    // Exact digit extraction from millivolts
    // Example: 1004 → 1 . 0 0 4
    // --------------------------------------------------
    wire [3:0] d3 = voltage_mv / 1000;         // Volts
    wire [3:0] d2 = (voltage_mv % 1000) / 100; // 0.1 V
    wire [3:0] d1 = (voltage_mv % 100) / 10;   // 0.01 V
    wire [3:0] d0 = voltage_mv % 10;           // 0.001 V

    reg [3:0] digit;
    reg [6:0] seg;

    // --------------------------------------------------
    // Digit selection and decimal placement
    // Format: X.XXX
    // --------------------------------------------------
    always @(*) begin
        AN    = 8'b1111_1111;  // all digits off
        DP    = 1'b1;          // decimal off
        digit = 4'd0;

        case (digit_sel)
            3'd0: begin
                AN    = 8'b1111_1110; // rightmost
                digit = d0;
            end
            3'd1: begin
                AN    = 8'b1111_1101;
                digit = d1;
            end
            3'd2: begin
                AN    = 8'b1111_1011;
                digit = d2;
            end
            3'd3: begin
                AN    = 8'b1111_0111;
                digit = d3;
                DP    = 1'b0;        // decimal AFTER volts digit
            end
            default: AN = 8'b1111_1111;
        endcase
    end

    // --------------------------------------------------
    // 7-segment decoder (common anode, active LOW)
    // --------------------------------------------------
    always @(*) begin
        case (digit)
            4'd0: seg = 7'b0000001;
            4'd1: seg = 7'b1001111;
            4'd2: seg = 7'b0010010;
            4'd3: seg = 7'b0000110;
            4'd4: seg = 7'b1001100;
            4'd5: seg = 7'b0100100;
            4'd6: seg = 7'b0100000;
            4'd7: seg = 7'b0001111;
            4'd8: seg = 7'b0000000;
            4'd9: seg = 7'b0000100;
            default: seg = 7'b1111111;
        endcase
    end

    // --------------------------------------------------
    // Drive segment outputs
    // --------------------------------------------------
    always @(*) begin
        {CA, CB, CC, CD, CE, CF, CG} = seg;
    end

endmodule
