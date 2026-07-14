module REG_FILE(
    input [4:0] read_reg_num1,
    input [4:0] read_reg_num2,
    input [4:0] write_reg,
    input [31:0] write_data,
    output [31:0] read_data1,
    output [31:0] read_data2,
    input regwrite,
    input clock,
    input reset
);

    reg [31:0] reg_memory [31:0]; // 32 memory locations each 32 bits wide
    integer i;

    // When reset is triggered, initialize the registers using a loop
    always @(posedge reset) begin
        for (i = 0; i < 32; i = i + 1) begin
            // Using non-blocking assignment '<=' for sequential logic
            reg_memory[i] <= i; 
        end
    end

    // The register file will always output the values corresponding to read register numbers 
    // It is independent of any other signal (combinational logic)
    assign read_data1 = reg_memory[read_reg_num1];
    assign read_data2 = reg_memory[read_reg_num2];

    // If clock edge is positive, regwrite is 1, and we aren't writing to x0
    always @(posedge clock) begin
        // RISC-V specific: Register 0 is hardwired to 0 and cannot be overwritten
        if (regwrite && write_reg != 5'd0) begin
            reg_memory[write_reg] <= write_data;
        end     
    end

endmodule
