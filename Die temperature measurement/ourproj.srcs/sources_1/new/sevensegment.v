module sevensegment (
    input  wire        clk,          // 100 MHz
    input  wire [15:0] temp_c_x100,   // temperature ×100

    output reg  [7:0]  AN,            // anodes
    output reg         CA, CB, CC, CD, CE, CF, CG, DP
);

    // -------- Clock divider (~1 kHz refresh) --------
    reg [16:0] div_cnt;
    reg [1:0]  digit_sel;

    always @(posedge clk) begin
        div_cnt <= div_cnt + 1;
        if (div_cnt == 100_000) begin
            div_cnt   <= 0;
            digit_sel <= digit_sel + 1;
        end
    end

    // -------- Digit extraction --------
    wire [15:0] abs_temp = temp_c_x100;
    wire [7:0] int_part  = abs_temp / 100;   // integer °C
    wire [3:0] frac_part = (abs_temp % 100) / 10; // first decimal

    wire [3:0] d3 = int_part / 10;   // tens
    wire [3:0] d2 = int_part % 10;   // ones
    wire [3:0] d1 = frac_part;       // tenths

    reg [3:0] digit;
    reg [6:0] seg;

    // -------- Digit select --------
    always @(*) begin
        AN = 8'b1111_1111;
        DP = 1'b1;
        digit = 4'd0;

        case (digit_sel)
            2'd0: begin
                AN    = 8'b1111_1110; // rightmost
                digit = d1;
            end
            2'd1: begin
                AN    = 8'b1111_1101;
                digit = d2;
                DP    = 1'b0;         // decimal point
            end
            2'd2: begin
                AN    = 8'b1111_1011;
                digit = d3;
            end
            default: begin
                AN = 8'b1111_1111;
            end
        endcase
    end

    // -------- 7-seg decoder (0–9) --------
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

    // -------- Segment outputs --------
    always @(*) begin
        {CA, CB, CC, CD, CE, CF, CG} = seg;
    end

endmodule
