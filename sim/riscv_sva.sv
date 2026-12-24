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

    // Check whether the pipeline is handled correctly during a load-use hazard
    load_stall_check : assert property (
        StallF |-> (StallD && FlushE)
    );

    // PC should remain unchanged when the fetch stage is stalled
    pc_hold_check : assert property (
        StallF |=> $stable(PCF)
    );

    // Stall should normally last for only one cycle
    stall_duration_check : assert property (
        StallF |=> !StallF
    );

    // When a branch is taken, the wrong instructions must be flushed
    branch_flush_check : assert property (
        PCSrcBranchE |-> (FlushD && FlushE)
    );

    // After taking a branch, PC should point to the target address
    branch_target_check : assert property (
        PCSrcBranchE |=> PCF == $past(PCTargetE)
    );

    // Forward operand A from the memory stage when there is a dependency
    forward_a_from_mem : assert property (
        RegWriteM && (RdM != 0) && (RdM == Rs1E)
        |-> ForwardAE == 2'b10
    );

    // Forward operand B from the memory stage when there is a dependency
    forward_b_from_mem : assert property (
        RegWriteM && (RdM != 0) && (RdM == Rs2E)
        |-> ForwardBE == 2'b10
    );

    // Forward operand A from the write-back stage if memory stage has no priority
    forward_a_from_wb : assert property (
        RegWriteW && (RdW != 0) && (RdW == Rs1E) &&
        !(RegWriteM && (RdM == Rs1E))
        |-> ForwardAE == 2'b01
    );

    // Forward operand B from the write-back stage if memory stage has no priority
    forward_b_from_wb : assert property (
        RegWriteW && (RdW != 0) && (RdW == Rs2E) &&
        !(RegWriteM && (RdM == Rs2E))
        |-> ForwardBE == 2'b01
    );

    // PC must always be aligned to a 4-byte instruction boundary
    pc_alignment_check : assert property (
        PCF[1:0] == 2'b00
    );

endmodule
