module riscv_sva(
    input clk, rst,
    input StallF, StallD, FlushD, FlushE,
    input PCSrcBranchE,
    input [31:0] PCF, PCTargetE,
    input [4:0] Rs1E, Rs2E, RdM, RdW,
    input RegWriteM, RegWriteW,
    input [1:0] ForwardAE, ForwardBE
);

    default clocking cb @(posedge clk); endclocking
    default disable iff (!rst);

    // load use stall
    a_stall_flush : assert property (StallF |-> StallD && FlushE);
    a_stall_hold  : assert property (StallF |=> $stable(PCF));
    a_stall_once  : assert property (StallF |=> !StallF);

    // branch or jump taken
    a_br_flush  : assert property (PCSrcBranchE |-> FlushD && FlushE);
    a_br_target : assert property (PCSrcBranchE |=> PCF == $past(PCTargetE));

    // forwarding from mem stage
    a_fwd_a_mem : assert property (RegWriteM && RdM != 0 && RdM == Rs1E |-> ForwardAE == 2'b10);
    a_fwd_b_mem : assert property (RegWriteM && RdM != 0 && RdM == Rs2E |-> ForwardBE == 2'b10);

    // forwarding from wb stage, mem has priority
    a_fwd_a_wb : assert property (RegWriteW && RdW != 0 && RdW == Rs1E &&
                    !(RegWriteM && RdM == Rs1E) |-> ForwardAE == 2'b01);
    a_fwd_b_wb : assert property (RegWriteW && RdW != 0 && RdW == Rs2E &&
                    !(RegWriteM && RdM == Rs2E) |-> ForwardBE == 2'b01);

    // pc is always word aligned
    a_pc_align : assert property (PCF[1:0] == 2'b00);

endmodule
