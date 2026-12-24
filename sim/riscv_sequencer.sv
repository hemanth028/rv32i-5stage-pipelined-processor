class riscv_sequencer extends uvm_sequencer#(riscv_tx);
	`uvm_component_utils(riscv_sequencer)

	`NEW_COMP

	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		`uvm_info("SQR","build_phase of sequencer",UVM_HIGH)
		
	endfunction
endclass
