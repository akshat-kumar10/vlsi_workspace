`timescale 1ns/1ps

module riscv_tb;
    reg clk;
    reg rst;

    // Clock generator
    always #5 clk = ~clk;

    initial begin
        // These lines generate the VCD file for GTKWave
        $dumpfile("waveform.vcd");
        $dumpvars(0, riscv_tb);

        // Initialize signals
        clk = 0;
        rst = 1;
        #20;
        rst = 0;
        #100;
        
        $finish;
    end
endmodule
