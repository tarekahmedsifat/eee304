module xadc_vccint (
    input  wire        clk,
    input  wire        rst,
    input  wire        sample_en,
    output reg [15:0]  raw_vccint,
    output reg [15:0]  vccint_mv
);

    reg  [6:0]  daddr;
    reg         den;
    wire        drdy;
    wire [15:0] do_out;

    localparam IDLE = 2'd0,
               READ = 2'd1,
               WAIT = 2'd2;

    reg [1:0] state;

    xadc_wiz_0 xadc_inst (
        .dclk_in  (clk),
        .reset_in (rst),
        .di_in    (16'b0),
        .daddr_in (daddr),
        .den_in   (den),
        .dwe_in   (1'b0),
        .drdy_out (drdy),
        .do_out   (do_out),
        .vp_in    (1'b0),
        .vn_in    (1'b0),
        .channel_out (),
        .eoc_out     (),
        .eos_out     (),
        .busy_out    ()
    );

    always @(posedge clk) begin
        if (rst) begin
            state       <= IDLE;
            den         <= 1'b0;
            daddr       <= 7'h01;  // VCCINT register
            raw_vccint  <= 0;
            vccint_mv   <= 0;
        end else begin
            case (state)
                IDLE: begin
                    if (sample_en) begin
                        daddr <= 7'h01; // VCCINT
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
                        raw_vccint <= do_out;

                        // Convert to millivolts
                        vccint_mv <= (do_out[15:4] * 3000) >> 12;

                        state <= IDLE;
                    end
                end
            endcase
        end
    end
endmodule
