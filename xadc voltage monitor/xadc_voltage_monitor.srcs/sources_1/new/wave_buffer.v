// wave_buffer.v  -  stores last 640 VCCINT samples (one per pixel column)
// Write: on sample_en pulse (1 Hz or your chosen rate)
// Read:  combinational, addressed by pixel column
module wave_buffer (
    input  wire        clk,
    input  wire        resetn,
    input  wire        wr_en,        // one-cycle pulse per new sample
    input  wire [15:0] data_in,      // vccint_mv
    input  wire [9:0]  rd_addr,      // pixel column 0..639
    output reg  [15:0] data_out
);
    reg [15:0] mem [0:639];
    reg [9:0]  wr_ptr = 0;
    integer i;

    always @(posedge clk) begin
        if (!resetn) begin
            wr_ptr <= 0;
            for (i = 0; i < 640; i = i + 1) mem[i] <= 16'd1000; // 1000 mV default
        end else if (wr_en) begin
            mem[wr_ptr] <= data_in;
            wr_ptr <= (wr_ptr == 639) ? 0 : wr_ptr + 1;
        end
    end

    // Read: map column 0 to oldest sample (wr_ptr), column 639 to newest
    wire [9:0] mapped = (rd_addr + wr_ptr) % 640; // synthesis tool unrolls this
    always @(posedge clk)
        data_out <= mem[mapped];
endmodule