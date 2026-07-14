// ALU module for RISC-V processor
// 0000 - ADD
// 0001 - SUB
// 0010 - AND
// 0011 - OR
// 0100 - XOR
// 0101 - SLL
// 0110 - SRL
// 0111 - SRA
module alu (
    input [31:0] a,
    input [31:0] b,
    input [3:0] op,
    output reg [31:0] result
);

    always @(*) begin
        case (op)
            4'b0000: result = a + b; // ADD
            4'b0001: result = a - b; // SUB
            4'b0010: result = a & b; // AND
            4'b0011: result = a | b; // OR
            4'b0100: result = a ^ b; // XOR
            4'b0101: result = a << b[4:0]; // SLL
            4'b0110: result = a >> b[4:0]; // SRL
            4'b0111: result = $signed(a) >>> b[4:0]; // SRA
            default: result = 32'd0;
        endcase
    end
endmodule