class riscv_base_seq extends uvm_sequence#(riscv_tx);
    `uvm_object_utils(riscv_base_seq)

    `NEW_OBJ

    int count;
	int n;
    riscv_tx tx, tx_t;

    task pre_body();
    endtask

    task post_body();
    endtask
	
	function void get_count();
        if (!uvm_config_db#(int)::get(get_sequencer(), "", "count", count)) count = 50;
        if (count > 123) count = 123;   // imem has 128 only
    endfunction

    // put non zero values in x1-x7 first
    task init_regs();
        for (int i = 1; i <= 7; i++) begin
            `uvm_do_with(req, {
                req.kind == ADDI;
                req.rd   == local::i;
                req.rs1  == 0;
                req.imm  != 0;
                req.pc   == local::n * 4;
                req.last == 0;
            })
            n++;
        end
    endtask

    // 5 nops at the end, last one starts the cpu
    task send_nops();
        repeat (5) begin
            `uvm_do_with(req, {
                req.kind == ADDI;
                req.rd   == 0;
                req.rs1  == 0;
                req.imm  == 0;
                req.pc   == local::n * 4;
                req.last == (local::n == local::count + 4);
            })
            n++;
        end
    endtask
endclass

class seq_alu extends riscv_base_seq;
    `uvm_object_utils(seq_alu)
    `NEW_OBJ

    task body();
        get_count();
        n = 0;
        init_regs();
        repeat (count - n) begin
            `uvm_do_with(req, {
                req.kind inside {ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU,
                                 ADDI, ANDI, ORI, XORI, SLTI, SLTIU, SLLI, SRLI, SRAI,
                                 LUI, AUIPC};
                req.pc   == local::n * 4;
                // load non zero values first
                (local::n < 7) -> (req.kind == ADDI && req.rd == local::n + 1 && req.rs1 == 0 && req.imm != 0);
                // reload a register often, else they become 0
                (local::n % 4 == 0) -> (req.kind == ADDI && req.rd inside {[1:3]} && req.rs1 == 0 && req.imm != 0);
                req.last == 0;
            })
            n++;
        end
        send_nops();
     endtask
endclass


class seq_mem extends riscv_base_seq;
    `uvm_object_utils(seq_mem)
    `NEW_OBJ

    task body();
        get_count();
        n = 0;
        init_regs();
        repeat (count - n) begin
            `uvm_do_with(req, {
                req.kind inside {ADDI, LB, LH, LW, LBU, LHU, SB, SH, SW};
                req.pc   == local::n * 4;
                req.last == 0;
            })
            n++;
        end
        send_nops();
    endtask
endclass


class seq_branch extends riscv_base_seq;
    `uvm_object_utils(seq_branch)
    `NEW_OBJ

    task body();
        get_count();
        n = 0;
        init_regs();
        repeat (count - n) begin
            `uvm_do_with(req, {
                req.kind inside {ADDI, BEQ, BNE, BLT, BGE, BLTU, BGEU, JAL, JALR};
                req.pc   == local::n * 4;
                req.last == 0;
            })
            n++;
        end
        send_nops();
    endtask
endclass


// all instructions, only x1-x3 so we get many hazards
class seq_rand extends riscv_base_seq;
    `uvm_object_utils(seq_rand)
    `NEW_OBJ

    task body();
        get_count();
        n = 0;
        init_regs();
        repeat (count - n) begin
            `uvm_do_with(req, {
                req.rd  inside {[1:3]};
                req.rs1 inside {[0:3]};
                req.rs2 inside {[1:3]};
                req.pc   == local::n * 4;
                // load non zero values first
                (local::n < 3) -> (req.kind == ADDI && req.rd == local::n + 1 && req.rs1 == 0 && req.imm != 0);
                // reload a register often, else they become 0
                (local::n % 4 == 0) -> (req.kind == ADDI && req.rd inside {[1:3]} && req.rs1 == 0 && req.imm != 0);
                req.last == 0;
            })
            n++;
        end
        send_nops();
    endtask
endclass


// store 0x80 and read it back with sign, for LB
class seq_lb extends riscv_base_seq;
    `uvm_object_utils(seq_lb)
    `NEW_OBJ

    task body();
        count = 3;
        n = 0;
        `uvm_do_with(req, { req.kind == ADDI; req.rd == 1; req.rs1 == 0; req.imm == 128; req.pc == 0; req.last == 0; })
        `uvm_do_with(req, { req.kind == SB; req.rs2 == 1; req.imm == 0; req.pc == 4; req.last == 0; })
        `uvm_do_with(req, { req.kind == LB; req.rd == 2; req.imm == 0; req.pc == 8; req.last == 0; })
        n = 3;
        send_nops();
    endtask
endclass


// 10 - 3 must give 7
class seq_sub extends riscv_base_seq;
    `uvm_object_utils(seq_sub)
    `NEW_OBJ

    task body();
        count = 3;
        `uvm_do_with(req, { req.kind == ADDI; req.rd == 1; req.rs1 == 0; req.imm == 10; req.pc == 0; req.last == 0; })
        `uvm_do_with(req, { req.kind == ADDI; req.rd == 2; req.rs1 == 0; req.imm == 3; req.pc == 4; req.last == 0; })
        `uvm_do_with(req, { req.kind == SUB; req.rd == 3; req.rs1 == 1; req.rs2 == 2; req.pc == 8; req.last == 0; })
        n = 3;
        send_nops();
    endtask
endclass
