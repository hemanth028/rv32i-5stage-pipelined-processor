`timescale 1ns / 1ps
module pc(
    input clk,
    input rst,
    input [31:0] PCNext,
    input StallF,  
	output reg [31:0] PC
    );
    always@(posedge clk or negedge rst)
    begin
        if(!rst)
        	PC <= 32'b0;
    	else if(!StallF)           
			PC <= PCNext;
	end        
endmodule
