`default_nettype none
module tt_um_jacksparrow_gpu (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);
    assign uo_out[7:1] = 7'b0;
    assign uio_out = 8'b0;
    assign uio_oe  = 8'b0;
    wire _unused = &{ena, ui_in[7:3], uio_in, 1'b0};

    GPU130nmTop u_gpu (
        .rst_n(rst_n),
        .spi_sclk(ui_in[0]),
        .spi_mosi(ui_in[1]),
        .spi_cs_n(ui_in[2]),
        .spi_miso(uo_out[0]),
        .busy(),
        .done(),
        .clk(clk)
    );
endmodule
