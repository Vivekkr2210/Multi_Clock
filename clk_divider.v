// Clock divider to generate slower clock (divide-by-4)
`timescale 1ns/1ps
module clk_divider (
	input clk_in,
	input rst,
	output reg clk_out
);

reg [1:0] counter;
always @(posedge clk_in or posedge rst) begin
	if (rst) begin
		counter <= 2'b0;
		clk_out <= 0;
	end
	else begin
		counter <= counter+1;
		clk_out <= counter[1]; // Output the MSB of the counter as the divided clock
	end
end



endmodule

