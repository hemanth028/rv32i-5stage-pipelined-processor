module top;
    bit clk;
    riscv_intf pif (clk);
    always #5 clk = ~clk;
    top_pipelined dut (
        .clk (clk),
        .rst (pif.rst)
    );
    always @(posedge clk)
        if (pif.load_en)
            dut.u_inst_mem.instr[pif.load_addr] = pif.load_instr;

    // Writeback and Memory Stage
    assign pif.RegWriteW  = dut.RegWriteW;
    assign pif.RdW        = dut.RdW;
    assign pif.ResultW    = dut.ResultW;
    assign pif.MemWriteM  = dut.MemWriteM;
    assign pif.ALUResultM = dut.ALUResultM;
    assign pif.WriteDataM = dut.WriteDataM;

    // Hazard Signals
    assign pif.StallF     = dut.StallF;
    assign pif.FlushD     = dut.FlushD;
    assign pif.ForwardAE  = dut.ForwardAE;
    assign pif.ForwardBE  = dut.ForwardBE;

    initial begin
        clk         = 0;
        pif.rst     = 0;    // active-low reset
        pif.load_en = 0;
        #1;
        for (int i = 0; i < 32; i++)  dut.u_regfile.register[i] = 0;
        for (int i = 0; i < 128; i++) dut.u_data_mem.datamem[i] = 0;
        for (int i = 0; i < 128; i++) dut.u_inst_mem.instr[i]   = 32'h13;
    end

    initial begin
        uvm_config_db#(virtual riscv_intf)::set(null, "*", "VIF", pif);
    end

    initial begin
        run_test("test_alu");
    end
	
    bind top_pipelined riscv_sva sva_inst (
        .clk          (clk),
        .rst          (rst),
        .StallF       (StallF),
        .StallD       (StallD),
        .FlushD       (FlushD),
        .FlushE       (FlushE),
        .PCSrcBranchE (PCSrcBranchE),
        .PCF          (PCF),
        .PCTargetE    (PCTargetE),
        .Rs1E         (Rs1E),
        .Rs2E         (Rs2E),
        .RdM          (RdM),
        .RdW          (RdW),
        .RegWriteM    (RegWriteM),
        .RegWriteW    (RegWriteW),
        .ForwardAE    (ForwardAE),
        .ForwardBE    (ForwardBE)
    );
endmodule
