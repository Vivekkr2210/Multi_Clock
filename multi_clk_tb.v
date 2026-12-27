`timescale 1ns/1ps


module multi_clk_tb;

reg clk_fast ;
reg clk_slow ;
reg rst = 1;
reg sel = 0;
wire muxed_clk;
wire clk_div4;

// generate clk_fast = 10ns period
always #5 clk_fast = ~clk_fast;

// generate clk_slow = 20 ns period
always #10 clk_slow = ~clk_slow;

// instantiate clock divider
//
clk_divider clk_div(
	.clk_in(clk_fast),
	.rst(rst),
	.clk_out(clk_div4)
);


// instantiate clock multiplexer
//

clk_mux u_mux(
	.clk0(clk_fast),
	.clk1(clk_slow),
	.rst_n(~rst),
	.sel(sel),
	.clk_out(muxed_clk)
);


initial begin

	$dumpfile("multi_clk.vcd");
	$dumpvars(0,multi_clk_tb);

	//release reset
	#15 rst = 0;

	// Toggle clock select after some time 
	//
	#60 sel = 1 ;
	#60 sel = 0;

	#100 $finish;

end
endmodule



	

