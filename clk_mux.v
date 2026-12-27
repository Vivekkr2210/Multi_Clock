// Clock multiplexer to select between two clock sources
`timescale 1ns/1ps

module clk_mux (
	input clk0,
	input clk1,
	input sel,
	input rst_n,
	output clk_out
);

	reg en0;
	reg en1;

	// Enable clock 0
	always @(negedge clk0 or negedge rst_n) begin
		if (!rst_n)
			en0 <= 1'b1;
		else 
			en0 <= ~sel & ~en1;
	end


	// Enable clock 1
	//
	always @(negedge clk1 or negedge rst_n) begin
		if (!rst_n)
			en1 <= 1'b0;
		else
			en1 <= sel & ~en0;
	end

	//Clock selection

	assign clk_out = (clk0 & en0) | (clk1 & en1);

endmodule
