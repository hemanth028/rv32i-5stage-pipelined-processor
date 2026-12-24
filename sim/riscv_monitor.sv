class riscv_monitor extends uvm_monitor;
	`uvm_component_utils(riscv_monitor)

	`NEW_COMP
	virtual riscv_intf vif;
	uvm_analysis_port#(riscv_tx) ap;

	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		ap = new("ap",this);

		if(!uvm_config_db#(virtual riscv_intf)::get(this,"","VIF",vif)) begin
			`uvm_fatal("MONITOR","failed getting vif")
		end
	endfunction

	task run_phase(uvm_phase phase);
		riscv_tx tx;

		forever begin
			@(vif.mon_cb);

			if(vif.mon_cb.rst !== 1'b1)
				continue;

			// register write (x0 is ignored)
			if(vif.mon_cb.RegWriteW && vif.mon_cb.RdW != 0) begin
				tx = riscv_tx::type_id::create("tx");
				tx.RegWriteW = 1;
				tx.RdW       = vif.mon_cb.RdW;
				tx.ResultW   = vif.mon_cb.ResultW;
				ap.write(tx);
			end

			// memory write
			if(vif.mon_cb.MemWriteM) begin
				tx = riscv_tx::type_id::create("tx");
				tx.MemWriteM  = 1;
				tx.ALUResultM = vif.mon_cb.ALUResultM;
				tx.WriteDataM = vif.mon_cb.WriteDataM;
				ap.write(tx);
			end
		end
	endtask

endclass
