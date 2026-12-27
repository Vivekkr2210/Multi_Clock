#!/bin/bash

# use verilator to compile and generate simulation files 

verilator --binary -j 0 -Wall clk_mux.v clk_divider.v multi_clk_tb.v --top multi_clk_tb --timing --trace --CFLAGS "c++20" -Wno-UNUSEDSIGNAL

# move to object directory
cd obj_dir || { echo "obj_dir not found"; exit 1; }

#compile the simulation binary

make -f Vmulti_clk_tb.mk Vmulti_clk_tb ||{ echo "Compilation Error"; exit 1; }

# run the simulation 
./Vmulti_clk_tb || { echo "Simulation Failed"; exit 1; }

# open the waveform in GTKWave 
gtkwave multi_clk.vcd



