class riscv_env extends uvm_env;
	`uvm_component_utils(riscv_env)

	`NEW_COMP
	riscv_agent agent;
	riscv_sbd sbd;

	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		agent=riscv_agent::type_id::create("agent",this);
		sbd=riscv_sbd::type_id::create("sbd",this);
	endfunction

	function void connect_phase(uvm_phase phase);
		super.connect_phase(phase);
		agent.mon.ap.connect(sbd.ap_imp);
	endfunction
endclass
