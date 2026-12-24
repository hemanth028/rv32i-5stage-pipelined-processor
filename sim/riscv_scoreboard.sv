class riscv_sbd extends uvm_scoreboard;
    `uvm_component_utils(riscv_sbd)
    `NEW_COMP

    virtual riscv_intf vif;
    uvm_analysis_imp #(riscv_tx, riscv_sbd) ap_imp;

    // loaded program and model state
    bit [31:0] imem[128];
    bit [31:0] x[32];
    bit [31:0] dmem[128];
    int num = 0;
    bit old_rst = 0;

    // Expected register writes
    bit [4:0]  rd_q[$];
    bit [31:0] res_q[$];

    // Expected memory writes
    bit [31:0] addr_q[$];
    bit [31:0] data_q[$];
    bit [31:0] mask_q[$];

    int checks = 0;
    int errors = 0;

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        ap_imp = new("ap_imp", this);

        if (!uvm_config_db#(virtual riscv_intf)::get(this, "", "VIF", vif))
            `uvm_fatal("SBD", "Failed to get VIF")
    endfunction


    // Record a successful comparison
    function void good();
        checks++;
        riscv_common::match++;
    endfunction


    // Record a failed comparison
    function void bad(string msg);
        errors++;
        riscv_common::mismatch++;
        `uvm_error("SBD", msg)
    endfunction


    task run_phase(uvm_phase phase);
        forever begin
            @(vif.mon_cb);

           if (vif.mon_cb.load_en === 1'b1) begin
            imem[vif.mon_cb.load_addr] = vif.mon_cb.load_instr;
            num = vif.mon_cb.load_addr + 1;
           end

            // cpu just came out of reset
            if (vif.mon_cb.rst === 1'b1 && !old_rst)
                run_model();
            old_rst = (vif.mon_cb.rst === 1'b1);
        end
    endtask


    // Run the program and store expected writes
    function void run_model();
        int pc, next;
        bit [31:0] ins, a, b, r, ea, w;
        bit [31:0] imm_i, imm_s, imm_b, imm_j, imm_u;
        bit [6:0] op;
        bit [2:0] f3;
        bit [4:0] rd;
        bit wr, take;

        pc = 0;
        while (pc/4 < num) begin
            ins = imem[pc/4];
            op  = ins[6:0];
            rd  = ins[11:7];
            f3  = ins[14:12];
            a   = x[ins[19:15]];
            b   = x[ins[24:20]];

            imm_i = {{20{ins[31]}}, ins[31:20]};
            imm_s = {{20{ins[31]}}, ins[31:25], ins[11:7]};
            imm_b = {{20{ins[31]}}, ins[7], ins[30:25], ins[11:8], 1'b0};
            imm_j = {{12{ins[31]}}, ins[19:12], ins[20], ins[30:21], 1'b0};
            imm_u = {ins[31:12], 12'b0};

            next = pc + 4;
            wr   = 1;
            case (op)
                7'b0110011, 7'b0010011: begin   // R and I type
                    if (op == 7'b0010011) b = imm_i;
                    case (f3)
                        0: if (op == 7'b0110011 && ins[30]) r = a - b;
                           else r = a + b;
                        1: r = a << b[4:0];
                        2: r = ($signed(a) < $signed(b));
                        3: r = (a < b);
                        4: r = a ^ b;
                        5: if (ins[30]) r = $signed(a) >>> b[4:0];
                           else r = a >> b[4:0];
                        6: r = a | b;
                        7: r = a & b;
                    endcase
                end

                7'b0000011: begin               // load
                    ea = a + imm_i;
                    w  = dmem[ea[8:2]] >> (8*ea[1:0]);
                    case (f3)
                        0: r = {{24{w[7]}}, w[7:0]};
                        1: r = {{16{w[15]}}, w[15:0]};
                        4: r = w[7:0];
                        5: r = w[15:0];
                        default: r = w;
                    endcase
                end

                7'b0100011: begin               // store
                    wr = 0;
                    ea = a + imm_s;
                    addr_q.push_back(ea);
                    data_q.push_back(b);
                    case (f3)
                        0: begin
                            mask_q.push_back(32'hFF);
                            dmem[ea[8:2]][8*ea[1:0] +: 8] = b[7:0];
                        end
                        1: begin
                            mask_q.push_back(32'hFFFF);
                            dmem[ea[8:2]][16*ea[1] +: 16] = b[15:0];
                        end
                        default: begin
                            mask_q.push_back(32'hFFFFFFFF);
                            dmem[ea[8:2]] = b;
                        end
                    endcase
                end

                7'b1100011: begin               // branch
                    wr = 0;
                    case (f3)
                        0: take = (a == b);
                        1: take = (a != b);
                        4: take = ($signed(a) <  $signed(b));
                        5: take = ($signed(a) >= $signed(b));
                        6: take = (a <  b);
                        7: take = (a >= b);
                        default: take = 0;
                    endcase
                    if (take) next = pc + imm_b;
                end

                7'b0110111: r = imm_u;          // lui
                7'b0010111: r = pc + imm_u;     // auipc

                7'b1101111: begin               // jal
                    r = pc + 4;
                    next = pc + imm_j;
                end

                7'b1100111: begin               // jalr
                    r = pc + 4;
                    next = (a + imm_i) & 32'hFFFFFFFE;
                end

                default: wr = 0;
            endcase

            if (wr && rd != 0) begin
                x[rd] = r;
                rd_q.push_back(rd);
                res_q.push_back(r);
            end

            pc = next;
        end
    endfunction


    // monitor sends every register and memory write here
    function void write(riscv_tx tx);
        bit [31:0] mask;

        if (tx.RegWriteW) begin
            if (rd_q.size() == 0)
                bad("Unexpected register write");
            else begin
                if (tx.RdW !== rd_q.pop_front())       bad("RD mismatch");
                else                                   good();
                if (tx.ResultW !== res_q.pop_front())  bad("Result mismatch");
                else                                   good();
            end
        end

        if (tx.MemWriteM) begin
            if (addr_q.size() == 0)
                bad("Unexpected memory write");
            else begin
                mask = mask_q.pop_front();
                if (tx.ALUResultM !== addr_q.pop_front())
                    bad("Store address mismatch");
                else
                    good();
                if ((tx.WriteDataM & mask) !== (data_q.pop_front() & mask))
                    bad("Store data mismatch");
                else
                    good();
            end
        end
    endfunction


    // Check pending writes at the end
    function void check_phase(uvm_phase phase);
        super.check_phase(phase);

        if (rd_q.size() != 0)
            bad("Register writes are pending");

        if (addr_q.size() != 0)
            bad("Memory writes are pending");
    endfunction


    function void report_phase(uvm_phase phase);
        super.report_phase(phase);

        `uvm_info("SBD",
            $sformatf("Total checks = %0d, Errors = %0d",
            checks, errors), UVM_NONE)
    endfunction

endclass
