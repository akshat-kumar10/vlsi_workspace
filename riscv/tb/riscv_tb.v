`timescale 1ns/1ps

module riscv_tb;
    reg clk;
    reg rst;
    wire [31:0] x3;

    riscv_core dut (
        .clk(clk),
        .rst(rst),
        .x3(x3)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("waveform.vcd");
        $dumpvars(0, riscv_tb);

        clk = 0;
        rst = 1;
        #20;
        rst = 0;
        #100;

        $display("x3 = %0d", x3);
        $finish;
    end
endmodule

// Simple placeholder for unknown module 'riscv_core'
module riscv_core(
    input clk,
    input rst,
    output reg [31:0] x3
);

    always @(posedge clk or posedge rst) begin
        if (rst)
            x3 <= 32'd0;
        else
            x3 <= x3 + 1;
    end

endmodule
