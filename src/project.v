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
    // SPI Host Interface: ui_in[0]=SCLK, ui_in[1]=MOSI, ui_in[2]=CS_N
    wire sclk = ui_in[0];
    wire mosi = ui_in[1];
    wire cs_n = ui_in[2];

    reg [2:0] sclk_sync, cs_sync;
    reg [1:0] mosi_sync;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sclk_sync <= 3'b000;
            cs_sync   <= 3'b111;
            mosi_sync <= 2'b00;
        end else begin
            sclk_sync <= {sclk_sync[1:0], sclk};
            cs_sync   <= {cs_sync[1:0], cs_n};
            mosi_sync <= {mosi_sync[0], mosi};
        end
    end

    wire sclk_rise = (sclk_sync[2:1] == 2'b01);
    wire cs_active = ~cs_sync[1];
    wire cs_rise   = (cs_sync[2:1] == 2'b01);

    // 24-bit SPI packet: [23:20]=Opcode, [19:18]=Reserved, [17:16]=DstReg, [15:8]=SrcA, [7:0]=SrcB
    reg [23:0] rx_shift;
    reg [23:0] tx_shift;
    reg [4:0]  bit_cnt;
    reg        exec_valid;
    reg [23:0] cmd_reg;

    // 4-Lane SIMT Register File (4 lanes x 4 registers x 8-bit) + Tensor Accumulator
    reg [7:0] regfile [0:3][0:3];
    reg [15:0] tensor_acc;
    reg [3:0]  exec_mask;
    reg        busy;

    wire [3:0] opcode = cmd_reg[23:20];
    wire [1:0] dst    = cmd_reg[17:16];
    wire [7:0] imm_a  = cmd_reg[15:8];
    wire [7:0] imm_b  = cmd_reg[7:0];

    integer lane, r;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_shift   <= 24'd0;
            tx_shift   <= 24'd0;
            bit_cnt    <= 5'd0;
            exec_valid <= 1'b0;
            cmd_reg    <= 24'd0;
            tensor_acc <= 16'd0;
            exec_mask  <= 4'b1111;
            busy       <= 1'b0;
            for (lane = 0; lane < 4; lane = lane + 1)
                for (r = 0; r < 4; r = r + 1)
                    regfile[lane][r] <= 8'd0;
        end else begin
            exec_valid <= 1'b0;
            if (!cs_active) begin
                bit_cnt <= 5'd0;
                if (cs_rise && (bit_cnt == 5'd24)) begin
                    cmd_reg    <= rx_shift;
                    exec_valid <= 1'b1;
                end
            end else if (sclk_rise) begin
                rx_shift <= {rx_shift[22:0], mosi_sync[1]};
                tx_shift <= {tx_shift[22:0], 1'b0};
                bit_cnt  <= bit_cnt + 5'd1;
            end

            if (exec_valid) begin
                busy <= 1'b1;
                case (opcode)
                    4'h1: begin // SIMT Vector Load Immediate + Lane ID
                        for (lane = 0; lane < 4; lane = lane + 1)
                            if (exec_mask[lane])
                                regfile[lane][dst] <= imm_a + lane[7:0];
                        tx_shift <= {8'hA5, imm_a, 8'h01};
                    end
                    4'h2: begin // SIMT Vector ADD
                        for (lane = 0; lane < 4; lane = lane + 1)
                            if (exec_mask[lane])
                                regfile[lane][dst] <= regfile[lane][imm_a[1:0]] + regfile[lane][imm_b[1:0]];
                        tx_shift <= {8'hA5, regfile[0][dst], 8'h02};
                    end
                    4'h3: begin // SIMT Vector MUL (Low 8-bit)
                        for (lane = 0; lane < 4; lane = lane + 1)
                            if (exec_mask[lane])
                                regfile[lane][dst] <= regfile[lane][imm_a[1:0]] * regfile[lane][imm_b[1:0]];
                        tx_shift <= {8'hA5, regfile[0][dst], 8'h03};
                    end
                    4'h4: begin // Tensor Dot-Product MAC across all 4 SIMT lanes
                        tensor_acc <= tensor_acc
                            + (regfile[0][imm_a[1:0]] * regfile[0][imm_b[1:0]])
                            + (regfile[1][imm_a[1:0]] * regfile[1][imm_b[1:0]])
                            + (regfile[2][imm_a[1:0]] * regfile[2][imm_b[1:0]])
                            + (regfile[3][imm_a[1:0]] * regfile[3][imm_b[1:0]]);
                        tx_shift <= {8'h5A, tensor_acc[15:0]};
                    end
                    4'h5: begin // Set SIMT Thread Predication Mask
                        exec_mask <= imm_a[3:0];
                        tx_shift  <= {12'h000, imm_a[3:0], 8'h05};
                    end
                    4'h6: begin // Read Tensor Accumulator
                        tx_shift <= {8'hCC, tensor_acc};
                    end
                    default: begin // Clear Tensor Accumulator
                        tensor_acc <= 16'd0;
                        tx_shift   <= 24'h000000;
                    end
                endcase
            end else begin
                busy <= 1'b0;
            end
        end
    end

    assign uo_out[0]   = tx_shift[23];
    assign uo_out[1]   = busy;
    assign uo_out[5:2] = exec_mask;
    assign uo_out[7:6] = tensor_acc[1:0];
    assign uio_out     = tensor_acc[15:8];
    assign uio_oe      = 8'hFF;

    wire _unused = &{ena, ui_in[7:3], uio_in, imm_a[7:2], imm_b[7:2], cmd_reg[19:18], 1'b0};
endmodule
