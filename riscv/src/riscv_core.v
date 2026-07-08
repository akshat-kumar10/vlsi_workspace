`timescale 1ns/1ps

module riscv_core (
    input wire clk,
    input wire rst,
    output wire [31:0] x3
);
    localparam RESET_PC = 32'h00000000;

    reg [31:0] pc;

    reg [31:0] if_id_pc;
    reg [31:0] if_id_instr;

    reg [31:0] id_ex_pc;
    reg [31:0] id_ex_rs1_data;
    reg [31:0] id_ex_rs2_data;
    reg [31:0] id_ex_imm;
    reg [4:0] id_ex_rd;
    reg [2:0] id_ex_funct3;
    reg [6:0] id_ex_opcode;
    reg [1:0] id_ex_alu_op;
    reg id_ex_mem_read;
    reg id_ex_mem_write;
    reg id_ex_reg_write;
    reg id_ex_branch;
    reg id_ex_jump;

    reg [31:0] ex_mem_alu_out;
    reg [31:0] ex_mem_rs2_data;
    reg [4:0] ex_mem_rd;
    reg ex_mem_mem_read;
    reg ex_mem_mem_write;
    reg ex_mem_reg_write;

    reg [31:0] mem_wb_alu_out;
    reg [31:0] mem_wb_mem_data;
    reg [4:0] mem_wb_rd;
    reg mem_wb_mem_read;
    reg mem_wb_reg_write;

    reg [31:0] regfile [0:31];
    reg [31:0] imem [0:1023];
    reg [31:0] dmem [0:1023];

    reg [31:0] rs1_data;
    reg [31:0] rs2_data;
    reg [31:0] decoded_imm;
    reg [1:0] decoded_alu_op;
    reg decoded_mem_read;
    reg decoded_mem_write;
    reg decoded_reg_write;
    reg decoded_branch;
    reg decoded_jump;
    reg [2:0] decoded_funct3;
    reg [4:0] decoded_rd;
    reg [6:0] decoded_opcode;

    reg [31:0] alu_result;
    reg [31:0] next_pc;
    reg branch_taken;
    reg [31:0] alu_src_a;
    reg [31:0] alu_src_b;

    integer i;

    assign x3 = regfile[3];

    wire [31:0] instr = if_id_instr;
    wire [6:0] opcode = instr[6:0];
    wire [4:0] rs1_addr = instr[19:15];
    wire [4:0] rs2_addr = instr[24:20];
    wire [4:0] rd_addr = instr[11:7];
    wire [2:0] funct3 = instr[14:12];
    wire [6:0] funct7 = instr[31:25];
    wire [31:0] imm_i = {{20{instr[31]}}, instr[31:20]};
    wire [31:0] imm_s = {{20{instr[31]}}, instr[31:25], instr[11:7]};
    wire [31:0] imm_b = {{19{instr[31]}}, instr[7], instr[30:25], instr[11:8], 1'b0};
    wire [31:0] imm_j = {{11{instr[31]}}, instr[19:12], instr[20], instr[30:21], 1'b0};

    initial begin
        pc = RESET_PC;
        if_id_pc = 32'h0;
        if_id_instr = 32'h00000013;

        for (i = 0; i < 32; i = i + 1) begin
            regfile[i] = 32'h0;
        end

        for (i = 0; i < 1024; i = i + 1) begin
            imem[i] = 32'h00000013;
            dmem[i] = 32'h0;
        end

        imem[0] = 32'h00100093; // addi x1, x0, 1
        imem[1] = 32'h00200113; // addi x2, x0, 2
        imem[2] = 32'h002081b3; // add x3, x1, x2
        imem[3] = 32'h00000013; // nop
    end

    always @(*) begin
        rs1_data = regfile[rs1_addr];
        rs2_data = regfile[rs2_addr];

        decoded_imm = 32'h0;
        decoded_alu_op = 2'b00;
        decoded_mem_read = 1'b0;
        decoded_mem_write = 1'b0;
        decoded_reg_write = 1'b0;
        decoded_branch = 1'b0;
        decoded_jump = 1'b0;
        decoded_funct3 = funct3;
        decoded_rd = rd_addr;
        decoded_opcode = opcode;

        case (opcode)
            7'b0110011: begin
                decoded_alu_op = 2'b10;
                decoded_reg_write = 1'b1;
            end
            7'b0010011: begin
                decoded_imm = imm_i;
                decoded_alu_op = 2'b01;
                decoded_reg_write = 1'b1;
            end
            7'b0000011: begin
                decoded_imm = imm_i;
                decoded_alu_op = 2'b01;
                decoded_mem_read = 1'b1;
                decoded_reg_write = 1'b1;
            end
            7'b0100011: begin
                decoded_imm = imm_s;
                decoded_alu_op = 2'b01;
                decoded_mem_write = 1'b1;
            end
            7'b1100011: begin
                decoded_imm = imm_b;
                decoded_alu_op = 2'b11;
                decoded_branch = 1'b1;
            end
            7'b1101111: begin
                decoded_imm = imm_j;
                decoded_alu_op = 2'b01;
                decoded_jump = 1'b1;
                decoded_reg_write = 1'b1;
            end
            default: begin
                decoded_imm = 32'h0;
            end
        endcase
    end

    always @(*) begin
        alu_src_a = id_ex_rs1_data;
        alu_src_b = id_ex_rs2_data;

        if (id_ex_opcode == 7'b0010011 || id_ex_opcode == 7'b0000011 || id_ex_opcode == 7'b0100011) begin
            alu_src_b = id_ex_imm;
        end

        case (id_ex_alu_op)
            2'b01: begin
                alu_result = alu_src_a + alu_src_b;
            end
            2'b10: begin
                case (id_ex_funct3)
                    3'b000: begin
                        if (funct7[5] && id_ex_opcode == 7'b0110011) begin
                            alu_result = alu_src_a - alu_src_b;
                        end else begin
                            alu_result = alu_src_a + alu_src_b;
                        end
                    end
                    3'b001: alu_result = alu_src_a << alu_src_b[4:0];
                    3'b010: alu_result = ($signed(alu_src_a) < $signed(alu_src_b)) ? 32'h1 : 32'h0;
                    3'b011: alu_result = (alu_src_a < alu_src_b) ? 32'h1 : 32'h0;
                    3'b100: alu_result = alu_src_a ^ alu_src_b;
                    3'b101: alu_result = alu_src_a >> alu_src_b[4:0];
                    3'b110: alu_result = alu_src_a | alu_src_b;
                    3'b111: alu_result = alu_src_a & alu_src_b;
                    default: alu_result = alu_src_a + alu_src_b;
                endcase
            end
            2'b11: begin
                alu_result = alu_src_a + alu_src_b;
            end
            default: begin
                alu_result = alu_src_a + alu_src_b;
            end
        endcase

        branch_taken = id_ex_branch && (id_ex_rs1_data == id_ex_rs2_data);
        next_pc = branch_taken ? (id_ex_pc + id_ex_imm) : (pc + 4);
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pc <= RESET_PC;
            if_id_pc <= 32'h0;
            if_id_instr <= 32'h00000013;
            id_ex_pc <= 32'h0;
            id_ex_rs1_data <= 32'h0;
            id_ex_rs2_data <= 32'h0;
            id_ex_imm <= 32'h0;
            id_ex_rd <= 5'h0;
            id_ex_funct3 <= 3'h0;
            id_ex_opcode <= 7'h0;
            id_ex_alu_op <= 2'b00;
            id_ex_mem_read <= 1'b0;
            id_ex_mem_write <= 1'b0;
            id_ex_reg_write <= 1'b0;
            id_ex_branch <= 1'b0;
            id_ex_jump <= 1'b0;
            ex_mem_alu_out <= 32'h0;
            ex_mem_rs2_data <= 32'h0;
            ex_mem_rd <= 5'h0;
            ex_mem_mem_read <= 1'b0;
            ex_mem_mem_write <= 1'b0;
            ex_mem_reg_write <= 1'b0;
            mem_wb_alu_out <= 32'h0;
            mem_wb_mem_data <= 32'h0;
            mem_wb_rd <= 5'h0;
            mem_wb_mem_read <= 1'b0;
            mem_wb_reg_write <= 1'b0;
        end else begin
            if (mem_wb_reg_write && mem_wb_rd != 5'h0) begin
                regfile[mem_wb_rd] <= mem_wb_mem_read ? mem_wb_mem_data : mem_wb_alu_out;
            end

            if (ex_mem_mem_write) begin
                dmem[ex_mem_alu_out[9:2]] <= ex_mem_rs2_data;
            end

            mem_wb_alu_out <= ex_mem_alu_out;
            mem_wb_mem_data <= ex_mem_mem_read ? dmem[ex_mem_alu_out[9:2]] : 32'h0;
            mem_wb_rd <= ex_mem_rd;
            mem_wb_mem_read <= ex_mem_mem_read;
            mem_wb_reg_write <= ex_mem_reg_write;

            ex_mem_alu_out <= alu_result;
            ex_mem_rs2_data <= id_ex_rs2_data;
            ex_mem_rd <= id_ex_rd;
            ex_mem_mem_read <= id_ex_mem_read;
            ex_mem_mem_write <= id_ex_mem_write;
            ex_mem_reg_write <= id_ex_reg_write;

            id_ex_pc <= if_id_pc;
            id_ex_rs1_data <= rs1_data;
            id_ex_rs2_data <= rs2_data;
            id_ex_imm <= decoded_imm;
            id_ex_rd <= decoded_rd;
            id_ex_funct3 <= decoded_funct3;
            id_ex_opcode <= decoded_opcode;
            id_ex_alu_op <= decoded_alu_op;
            id_ex_mem_read <= decoded_mem_read;
            id_ex_mem_write <= decoded_mem_write;
            id_ex_reg_write <= decoded_reg_write;
            id_ex_branch <= decoded_branch;
            id_ex_jump <= decoded_jump;

            if_id_pc <= pc;
            if_id_instr <= imem[pc[11:2]];

            pc <= next_pc;
        end
    end
endmodule
