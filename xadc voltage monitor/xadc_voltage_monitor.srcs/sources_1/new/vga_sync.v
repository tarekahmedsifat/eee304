// vga_sync.v  -  standard 640x480 @ 60 Hz timing
module vga_sync (
    input  wire        pclk,     // 25 MHz pixel clock
    input  wire        resetn,
    output reg         hsync,
    output reg         vsync,
    output wire        video_on, // high when inside active area
    output wire [9:0]  hcount,   // 0..799
    output wire [9:0]  vcount    // 0..524
);
    // Horizontal: 640 active + 16 fp + 96 sync + 48 bp = 800
    // Vertical:   480 active +  10 fp +  2 sync + 33 bp = 525
    localparam H_ACTIVE = 640, H_FP = 16, H_SYNC = 96, H_BP = 48, H_TOTAL = 800;
    localparam V_ACTIVE = 480, V_FP = 10, V_SYNC =  2, V_BP = 33, V_TOTAL = 525;

    reg [9:0] hc = 0, vc = 0;
    assign hcount   = hc;
    assign vcount   = vc;
    assign video_on = (hc < H_ACTIVE) && (vc < V_ACTIVE);

    always @(posedge pclk) begin
        if (!resetn) begin
            hc <= 0; vc <= 0; hsync <= 1; vsync <= 1;
        end else begin
            if (hc == H_TOTAL - 1) begin
                hc <= 0;
                vc <= (vc == V_TOTAL - 1) ? 0 : vc + 1;
            end else hc <= hc + 1;
            hsync <= ~((hc >= H_ACTIVE + H_FP) && (hc < H_ACTIVE + H_FP + H_SYNC));
            vsync <= ~((vc >= V_ACTIVE + V_FP) && (vc < V_ACTIVE + V_FP + V_SYNC));
        end
    end
endmodule