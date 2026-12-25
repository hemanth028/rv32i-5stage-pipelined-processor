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
    reg [31:0] datamem [0:127];    // 128 words

    initial $readmemh("data_mem.mem", datamem);

    wire [6:0] word_no = A[8:2];   // which word
    wire [1:0] byte_no = A[1:0];   // which byte in the word

    // bring the required byte / halfword to the bottom
    wire [31:0] data = datamem[word_no] >> (8 * byte_no);

    // load
    always @(*) begin
        case (LoadSRC)
`ifdef BUG5
            3'b000:  RD = {24'b0, data[7:0]};             // BUG5 : LB no sign
`else
            3'b000:  RD = {{24{data[7]}},  data[7:0]};    // LB
`endif
            3'b001:  RD = {{16{data[15]}}, data[15:0]};   // LH
            3'b100:  RD = {24'b0, data[7:0]};             // LBU
            3'b101:  RD = {16'b0, data[15:0]};            // LHU
            default: RD = datamem[word_no];               // LW
        endcase
    end

    // store
    always @(posedge clk) begin
        if (WE) begin
            case (StoreSRC)
                2'b00:   datamem[word_no][8*byte_no +: 8]  <= WD[7:0];    // SB
                2'b01:   datamem[word_no][8*byte_no +: 16] <= WD[15:0];   // SH
                2'b10:   datamem[word_no] <= WD;                          // SW
                default: ;
            endcase
        end
    end
endmodule
