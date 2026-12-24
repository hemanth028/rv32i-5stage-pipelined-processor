class riscv_agent extends uvm_agent;
	`uvm_component_utils(riscv_agent)

	`NEW_COMP
	riscv_sequencer sqr;
	riscv_driver drv;
	riscv_monitor mon;
	riscv_cov sub;

	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		sqr=riscv_sequencer::type_id::create("sqr",this);
		drv=riscv_driver::type_id::create("drv",this);
		mon=riscv_monitor::type_id::create("mon",this);
		sub=riscv_cov::type_id::create("sub",this);

		`uvm_info("AGENT","Build_phase of agent",UVM_HIGH)

	endfunction:build_phase

	function void connect_phase(uvm_phase phase);
		drv.seq_item_port.connect(sqr.seq_item_export);
	//	mon.ap_port.connect(cov.analysis_export);	
	endfunction
endclass
