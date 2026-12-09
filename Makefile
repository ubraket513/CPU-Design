# Open-source simulation flow (OSS CAD Suite). Vivado project files are untouched.
RTL   := Final_Project.srcs/sources_1/new/datapath.v
TB    := Final_Project.srcs/sim_1/new/testbench.v sim/sim_top.v
BUILD := sim/build

.PHONY: sim wave lint clean

sim: $(BUILD)/cpu.vvp          ## compile, run, self-check, write sim/build/cpu.vcd
	vvp -n $<

$(BUILD)/cpu.vvp: $(RTL) $(TB)
	@mkdir -p $(BUILD)
	iverilog -g2012 -s sim_top -o $@ $(RTL) $(TB)

wave: sim                      ## open the waveform with the saved signal layout
	cd sim && gtkwave build/cpu.vcd cpu.gtkw &

lint:                          ## Verilator lint of the RTL
	verilator --lint-only -Wall --top-module datapath $(RTL)

clean:
	rm -rf $(BUILD)
