`timescale 1ns / 1ps
// Simulation-only wrapper around the Vivado testbench (Icarus Verilog / Verilator).
// Dumps a waveform, prints a per-cycle pipeline trace, and self-checks the
// register file against the expected results of the test program.

module sim_top;
    testbench tb ();

    // shorthand for the DUT
    `define DP tb.datapath_tb

    integer cycle = 0;
    integer errors = 0;

    // mirror the registers the test program writes, so they appear in the waveform
    wire [31:0] reg4 = `DP.RegFile.registers[4];
    wire [31:0] reg5 = `DP.RegFile.registers[5];
    wire [31:0] reg6 = `DP.RegFile.registers[6];
    wire [31:0] reg7 = `DP.RegFile.registers[7];
    wire [31:0] reg8 = `DP.RegFile.registers[8];
    wire [31:0] reg9 = `DP.RegFile.registers[9];

    initial begin
        $dumpfile("sim/build/cpu.vcd");
        $dumpvars(0, sim_top);
        $display("cyc  pc   IF/ID inst  wpcir fwda fwdb  EXE r      MEM mr     WB data    wreg->rd");
    end

    // sample 1 ns before each rising edge, when combinational logic has settled
    always @(posedge tb.clk_tb) begin
        cycle = cycle + 1;
    end
    always @(negedge tb.clk_tb) begin
        #4;
        $display("%3d  %3d  %h    %b     %0d    %0d     %h   %h   %h   %b->$%0d",
                 cycle, `DP.pc, `DP.dinstOut, `DP.wpcir, `DP.fwda, `DP.fwdb,
                 `DP.r, `DP.mr, `DP.wbData, `DP.wwreg, `DP.wdestReg);
    end

    task check(input integer n, input [31:0] expected);
        begin
            if (`DP.RegFile.registers[n] !== expected) begin
                $display("FAIL  $%0d = %h, expected %h", n, `DP.RegFile.registers[n], expected);
                errors = errors + 1;
            end else
                $display("PASS  $%0d = %h", n, expected);
        end
    endtask

    initial begin
        #150;   // 6 instructions + 1 lw-use stall + 4 cycles to drain the pipeline
        $display("");
        // lw  $9, 4($1)    -> mem[1]
        check(9, 32'h10000011);
        // add $8, $8, $9   -> 0x60000066 + 0x10000011   (lw-use: stall + forward)
        check(8, 32'h70000077);
        // sub $4, $9, $8   -> 0x10000011 - 0x70000077   (EXE + MEM forwarding)
        check(4, 32'h9fffff9a);
        // or  $5, $8, $9
        check(5, 32'h70000077);
        // xor $6, $8, $9
        check(6, 32'h60000066);
        // and $7, $8, $9
        check(7, 32'h10000011);
        // register file init: $11 keeps its value, $31 is zeroed
        check(11, 32'h90000099);
        check(31, 32'h00000000);
        if (errors == 0) $display("\nALL TESTS PASSED");
        else             $display("\n%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
