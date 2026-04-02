`timescale 1ns / 1ps

module ourproj (
    input  wire        clk,          // 100 MHz system clock
    input  wire        rst,          // Active high reset
    input  wire        sample_en,    // 1 pulse per second recommended
    output reg [15:0]  raw_temp,     // RAW XADC data (12-bit left aligned)
    output reg signed [15:0] temp_c  // Temperature in °C (integer)
);

    // DRP signals
    reg  [6:0]  daddr;
    reg         den;
    wire        drdy;
    wire [15:0] do_out;

    // FSM states
    localparam IDLE = 2'd0,
               READ = 2'd1,
               WAIT = 2'd2;

    reg [1:0] state;

    // XADC Wizard instance
    xadc_wiz_0 xadc_inst (
        .dclk_in   (clk),
        .reset_in  (rst),
        .di_in     (16'b0),
        .daddr_in  (daddr),
        .den_in    (den),
        .dwe_in    (1'b0),
        .drdy_out  (drdy),
        .do_out    (do_out),
        .vp_in     (1'b0),
        .vn_in     (1'b0),
        .channel_out (),
        .eoc_out     (),
        .eos_out     (),
        .busy_out    ()
    );

    // FSM to read temperature register 0x00
    always @(posedge clk) begin
        if (rst) begin
            state    <= IDLE;
            den      <= 1'b0;
            daddr    <= 7'h00;
            raw_temp <= 16'd0;
            temp_c   <= 16'sd0;
        end else begin
            case (state)
                IDLE: begin
                    den <= 1'b0;
                    if (sample_en) begin
                        daddr <= 7'h00;   // Temperature register
                        den   <= 1'b1;
                        state <= READ;
                    end
                end

                READ: begin
                    den   <= 1'b0;
                    state <= WAIT;
                end

                WAIT: begin
                    if (drdy) begin
                        raw_temp <= do_out;

                        // Extract 12-bit ADC value
                        // raw12 = do_out[15:4]
                        // Celsius conversion
                        temp_c <= ((do_out[15:4] * 50398) >>> 12) - 27315;

                        state <= IDLE;
                    end
                end
            endcase
        end
    end

endmodule

