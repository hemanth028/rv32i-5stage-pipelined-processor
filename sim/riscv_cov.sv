class riscv_cov extends uvm_component;
	`uvm_component_utils(riscv_cov)

	virtual riscv_intf vif;
	bit [31:0] ins;

	covergroup cg_instr;
		cp_op : coverpoint ins[6:0] {
			bins r_type = {7'b0110011};
			bins i_type = {7'b0010011};
			bins load   = {7'b0000011};
			bins store  = {7'b0100011};
			bins branch = {7'b1100011};
			bins lui    = {7'b0110111};
			bins auipc  = {7'b0010111};
			bins jal    = {7'b1101111};
			bins jalr   = {7'b1100111};
		}
		cp_load : coverpoint ins[14:12] iff (ins[6:0] == 7'b0000011) {
			bins b[] = {0,1,2,4,5};
		}
		cp_store : coverpoint ins[14:12] iff (ins[6:0] == 7'b0100011) {
			bins b[] = {0,1,2};
		}
		cp_branch : coverpoint ins[14:12] iff (ins[6:0] == 7'b1100011) {
			bins b[] = {0,1,4,5,6,7};
		}
		cp_alu : coverpoint ins[14:12] iff (ins[6:0] == 7'b0110011) {
			bins b[] = {[0:7]};
		}
	endgroup

	covergroup cg_hazard;
		cp_stall : coverpoint vif.mon_cb.StallF  { bins hit = {1}; }
		cp_flush : coverpoint vif.mon_cb.FlushD  { bins hit = {1}; }
		cp_fwd_a : coverpoint vif.mon_cb.ForwardAE { bins b[] = {0,1,2}; }
		cp_fwd_b : coverpoint vif.mon_cb.ForwardBE { bins b[] = {0,1,2}; }
	endgroup

	function new(string name, uvm_component parent);
		super.new(name, parent);
		cg_instr  = new();
		cg_hazard = new();
	endfunction

	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		if(!uvm_config_db#(virtual riscv_intf)::get(this,"","VIF",vif))
			`uvm_fatal("COV","failed getting vif")
	endfunction

	task run_phase(uvm_phase phase);
		forever begin
			@(vif.mon_cb);
			if(vif.mon_cb.load_en === 1'b1) begin
				ins = vif.mon_cb.load_instr;
				cg_instr.sample();
			end
			if(vif.mon_cb.rst === 1'b1)
				cg_hazard.sample();
		end
	endtask

	function void report_phase(uvm_phase phase);
		`uvm_info("COV", $sformatf("instr = %0.2f%%  hazard = %0.2f%%",cg_instr.get_coverage(), cg_hazard.get_coverage()), UVM_NONE)
	endfunction
endclass
