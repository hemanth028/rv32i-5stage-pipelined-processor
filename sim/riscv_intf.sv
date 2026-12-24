interface riscv_intf(input logic clk);

	// driver signals
	logic        rst;
	logic        load_en;
	logic [9:0]  load_addr;
	logic [31:0] load_instr;

	// monitor signals
	logic        RegWriteW;
	logic [4:0]  RdW;
	logic [31:0] ResultW;
	logic        MemWriteM;
	logic [31:0] ALUResultM;
	logic [31:0] WriteDataM;

	// hazard signals
	logic        StallF, FlushD;
	logic [1:0]  ForwardAE, ForwardBE;

	clocking drv_cb @(posedge clk);
		output rst, load_en, load_addr, load_instr;
	endclocking

	clocking mon_cb @(posedge clk);
		input rst, RegWriteW, RdW, ResultW;
		input MemWriteM, ALUResultM, WriteDataM;
		input load_en, load_addr, load_instr;
		input StallF, FlushD, ForwardAE, ForwardBE;
	endclocking

endinterface
