`timescale 1ns / 1ps
module data_mem(
    input         clk,
    input         rst,
    input         WE,
    input  [1:0]  StoreSRC,
    input  [2:0]  LoadSRC,
    input  [31:0] A,
    input  [31:0] WD,
    output reg [31:0] RD
);
    reg [31:0] datamem [0:127];
    initial $readmemh("data_mem.mem", datamem);

    wire [6:0]  idx   = A[8:2];
    wire [31:0] word  = datamem[idx];
    wire [31:0] shift = word >> (8*A[1:0]);

    always @(*) begin
        case (LoadSRC)
`ifdef BUG5
            3'b000:  RD = {24'b0, shift[7:0]};    // BUG5 : LB no sign
`else
            3'b000:  RD = {{24{shift[7]}},  shift[7:0]};   // LB
`endif
            3'b001:  RD = {{16{shift[15]}}, shift[15:0]};  // LH
            3'b100:  RD = {24'b0, shift[7:0]};             // LBU
            3'b101:  RD = {16'b0, shift[15:0]};            // LHU
            default: RD = word;                            // LW
        endcase
    end

    always @(posedge clk) begin
        if (WE) begin
            case (StoreSRC)
                2'b00:   datamem[idx][8*A[1:0] +: 8] <= WD[7:0];   // SB
                2'b01:   datamem[idx][16*A[1] +: 16] <= WD[15:0];  // SH
                2'b10:   datamem[idx] <= WD;                       // SW
                default: ;
            endcase
        end
    end
endmodule
