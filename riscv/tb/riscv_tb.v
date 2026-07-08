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
