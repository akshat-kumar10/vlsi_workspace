module riscv_control_unit (
    input  wire [6:0] opcode,   // Opcode from instruction
    input  wire [2:0] funct3,   // Funct3 from instruction
    input  wire [6:0] funct7,   // Funct7 from instruction
    output reg  [3:0] alu_op,   // 4-bit output to drive your ALU
    output reg        alu_src,  // 0: Use RS2 (Reg), 1: Use Immediate
    output reg        reg_write,// 1: Write to RD register
    output reg        mem_to_reg,// 1: Memory to Reg, 0: ALU to Reg
    output reg        mem_write,// 1: Write to RAM (Store)
    output reg        mem_read, // 1: Read from RAM (Load)
    output reg        branch    // 1: Branch instruction
);

    // Internal 2-bit ALU Control signal from Main Decoder
    reg [1:0] alu_op_main;

    // ==========================================
    // 1. MAIN DECODER (Generates Global Signals)
    // ==========================================
    always @(*) begin
        // Default control states
        reg_write   = 1'b0;
        alu_src     = 1'b0;
        mem_to_reg  = 1'b0;
        mem_write   = 1'b0;
        mem_read    = 1'b0;
        branch      = 1'b0;
        alu_op_main = 2'b00;

        case (opcode)
            // R-type (add, sub, and, or, xor, sll, srl, sra)
            7'b0110011: begin
                reg_write   = 1'b1;
                alu_op_main = 2'b10; // Look at funct fields
            end

            // I-type ALU (addi, andi, ori, xori, slli, srli, srai)
            7'b0010011: begin
                reg_write   = 1'b1;
                alu_src     = 1'b1;  // Use immediate value
                alu_op_main = 2'b11; // Look at funct3 field
            end

            // Load instructions (lw, lb, lh)
            7'b0000011: begin
                reg_write   = 1'b1;
                alu_src     = 1'b1;  // Compute address using immediate
                mem_to_reg  = 1'b1;  // Route memory contents to reg file
                mem_read    = 1'b1;
                alu_op_main = 2'b00; // ALU needs to ADD for address offset
            end

            // Store instructions (sw, sb, sh)
            7'b0100011: begin
                alu_src     = 1'b1;  // Compute address using immediate
                mem_write   = 1'b1;
                alu_op_main = 2'b00; // ALU needs to ADD for address offset
            end

            // Branch instructions (beq, bne, blt, bge)
            7'b1100011: begin
                branch      = 1'b1;
                alu_op_main = 2'b01; // ALU needs to SUB to compare registers
            end

            default: begin
                // Keeps default values set at the top of the block
            end
        endcase
    end

    // ==========================================
    // 2. ALU DECODER (Generates 4-bit ALU Op)
    // ==========================================
    always @(*) begin
        case (alu_op_main)
            2'b00: alu_op = 4'b0000; // Force ADD (for Loads/Stores)
            2'b01: alu_op = 4'b0001; // Force SUB (for Branch comparisons)
            
            // R-type instructions (Depends on both funct3 and funct7[5])
            2'b10: begin
                case (funct3)
                    3'b000: alu_op = (funct7[5]) ? 4'b0001 : 4'b0000; // SUB : ADD
                    3'b111: alu_op = 4'b0010; // AND
                    3'b110: alu_op = 4'b0011; // OR
                    3'b100: alu_op = 4'b0100; // XOR
                    3'b001: alu_op = 4'b0101; // SLL
                    3'b101: alu_op = (funct7[5]) ? 4'b0111 : 4'b0110; // SRA : SRL
                    default: alu_op = 4'b0000;
                endcase
            end

            // I-type instructions (Depends on funct3; handles shifts with funct7[5])
            2'b11: begin
                case (funct3)
                    3'b000: alu_op = 4'b0000; // ADDI
                    3'b111: alu_op = 4'b0010; // ANDI
                    3'b110: alu_op = 4'b0011; // ORI
                    3'b100: alu_op = 4'b0100; // XORI
                    3'b001: alu_op = 4'b0101; // SLLI
                    3'b101: alu_op = (funct7[5]) ? 4'b0111 : 4'b0110; // SRAI : SRLI
                    default: alu_op = 4'b0000;
                endcase
            end

            default: alu_op = 4'b0000;
        endcase
    end

endmodule
