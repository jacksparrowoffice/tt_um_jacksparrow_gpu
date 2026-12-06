`default_nettype none

/* verilator lint_off DECLFILENAME */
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
    // 130nm 4-Lane SIMT Vector ALU + Tensor Dot-Product Unit
    // ui_in[3:0] = Vector A, ui_in[7:4] = Vector B, uio_in[1:0] = GPU opcode
    reg [7:0] gpu_out;
    reg [7:0] tensor_acc;

    wire [3:0] lane_a = ui_in[3:0];
    wire [3:0] lane_b = ui_in[7:4];
    wire [1:0] opcode = uio_in[1:0];

    always @(posedge clk) begin
        if (!rst_n) begin
            gpu_out    <= 8'd0;
            tensor_acc <= 8'd0;
        end else if (ena) begin
            case (opcode)
                2'b00: gpu_out <= {4'd0, lane_a} + {4'd0, lane_b};           // SIMT ADD
                2'b01: gpu_out <= {4'd0, lane_a ^ lane_b};                   // SIMT XOR
                2'b10: begin                                                 // Tensor MAC
                    tensor_acc <= tensor_acc + ({4'd0, lane_a} * {4'd0, lane_b});
                    gpu_out    <= tensor_acc;
                end
                default: begin                                               // Clear Tensor Acc
                    tensor_acc <= 8'd0;
                    gpu_out    <= 8'd0;
                end
            endcase
        end
    end

    assign uo_out  = gpu_out;
    assign uio_out = tensor_acc;
    assign uio_oe  = 8'hFF;

    wire _unused = &{uio_in[7:2], 1'b0};
endmodule
/* verilator lint_on DECLFILENAME */
