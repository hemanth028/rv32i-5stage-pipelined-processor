typedef enum {
    ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU,
    ADDI, ANDI, ORI, XORI, SLTI, SLTIU, SLLI, SRLI, SRAI,
    LB, LH, LW, LBU, LHU,
    SB, SH, SW,
    BEQ, BNE, BLT, BGE, BLTU, BGEU,
    LUI, AUIPC, JAL, JALR
} instr_e;

class riscv_tx extends uvm_sequence_item;

    `NEW_OBJ
    rand instr_e               kind;
    rand bit [4:0]             rd;
    rand bit [4:0]             rs1;
    rand bit [4:0]             rs2;
    rand int                   imm;      // for lui/auipc this is the upper 20 bits
  rand  int unsigned               pc;        
    rand bit                   last;
    // writeback outputs, monitor fills these
         bit                   RegWriteW;
         bit [4:0]             RdW;
         bit [31:0]            ResultW;

    // mem stage outputs
         bit                   MemWriteM;
         bit [31:0]            ALUResultM;
         bit [31:0]            WriteDataM;

    // mostly x0-x7 so that we hit more hazards
    constraint c_reg {
        rd  dist {[0:7] :/ 90, [8:31] :/ 10};
        rs1 dist {[0:7] :/ 90, [8:31] :/ 10};
        rs2 dist {[0:7] :/ 90, [8:31] :/ 10};
    }

    constraint c_imm {
        if (kind inside {ADDI, ANDI, ORI, XORI, SLTI, SLTIU}) {
            imm inside {[-2048:2047]}; }
        if (kind inside {SLLI, SRLI, SRAI}) {
            imm inside {[0:31]}; }
        if (kind inside {LUI, AUIPC}) {
            imm inside {[0:'hFFFFF]}; }
        // only forward jumps, otherwise it can loop forever
        if (kind inside {BEQ, BNE, BLT, BGE, BLTU, BGEU, JAL}) {
            imm inside {4, 8, 12, 16}; }
    }

    // data mem is only 512 bytes, keep it aligned
    constraint c_mem {
        if (kind inside {LB, LH, LW, LBU, LHU, SB, SH, SW}){
            rs1 == 0;
            imm inside {[0:511]};}

        if (kind inside {LH, LHU, SH}) imm % 2 == 0;
        if (kind inside {LW, SW})      imm % 4 == 0;
    }

    constraint c_jalr {
        if (kind == JALR) {
            rs1 == 0;
            imm inside {pc + 4, pc + 8, pc + 12, pc + 16};
        }
    }

    // pick instruction first, else addi comes almost every time
    constraint c_order {
        solve kind before rd, rs1, rs2, imm;
    }

    // converts fields to 32 bit instruction for driver
    function bit [31:0] encode();
        bit [31:0] i = imm;
        bit [2:0]  f3;
        bit [6:0]  f7;

        case (kind)
            SLL, SLLI, LH, SH, BNE           : f3 = 3'b001;
            SLT, SLTI, LW, SW                : f3 = 3'b010;
            SLTU, SLTIU                      : f3 = 3'b011;
            XOR, XORI, LBU, BLT              : f3 = 3'b100;
            SRL, SRA, SRLI, SRAI, LHU, BGE   : f3 = 3'b101;
            OR, ORI, BLTU                    : f3 = 3'b110;
            AND, ANDI, BGEU                  : f3 = 3'b111;
            default                          : f3 = 3'b000;
        endcase

        f7 = (kind inside {SUB, SRA, SRAI}) ? 7'b0100000 : 7'b0000000;

        case (kind)
            ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU:
                return {f7, rs2, rs1, f3, rd, 7'b0110011};
            SLLI, SRLI, SRAI:
                return {f7, i[4:0], rs1, f3, rd, 7'b0010011};
            ADDI, ANDI, ORI, XORI, SLTI, SLTIU:
                return {i[11:0], rs1, f3, rd, 7'b0010011};
            LB, LH, LW, LBU, LHU:
                return {i[11:0], rs1, f3, rd, 7'b0000011};
            SB, SH, SW:
                return {i[11:5], rs2, rs1, f3, i[4:0], 7'b0100011};
            BEQ, BNE, BLT, BGE, BLTU, BGEU:
                return {i[12], i[10:5], rs2, rs1, f3, i[4:1], i[11], 7'b1100011};
            LUI:     return {i[19:0], rd, 7'b0110111};
            AUIPC:   return {i[19:0], rd, 7'b0010111};
            JAL:     return {i[20], i[10:1], i[11], i[19:12], rd, 7'b1101111};
            JALR:    return {i[11:0], rs1, 3'b000, rd, 7'b1100111};
            default: return 32'h00000013;   // nop
        endcase
    endfunction

      `uvm_object_utils_begin(riscv_tx)
        `uvm_field_enum(instr_e, kind,   UVM_ALL_ON)
        `uvm_field_int(rd,               UVM_ALL_ON)
        `uvm_field_int(rs1,              UVM_ALL_ON)
        `uvm_field_int(rs2,              UVM_ALL_ON)
        `uvm_field_int(imm,              UVM_ALL_ON | UVM_DEC)
        `uvm_field_int(pc,               UVM_ALL_ON)
        `uvm_field_int(last,             UVM_ALL_ON)

        `uvm_field_int(RegWriteW,        UVM_ALL_ON)
        `uvm_field_int(RdW,              UVM_ALL_ON)
        `uvm_field_int(ResultW,          UVM_ALL_ON)
        `uvm_field_int(MemWriteM,        UVM_ALL_ON)
        `uvm_field_int(ALUResultM,       UVM_ALL_ON)
        `uvm_field_int(WriteDataM,       UVM_ALL_ON)
    `uvm_object_utils_end

endclass
