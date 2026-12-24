class riscv_driver extends uvm_driver#(riscv_tx);
	`uvm_component_utils(riscv_driver)

	`NEW_COMP
	virtual riscv_intf vif;

	function void build_phase(uvm_phase phase);
		super.build_phase(phase);

		if(!uvm_config_db#(virtual riscv_intf)::get(this,"","VIF",vif)) begin
			`uvm_fatal("DRIVER","failed getting vif")
		end
	endfunction

	task run_phase(uvm_phase phase);
		vif.drv_cb.rst        <= 0;
		vif.drv_cb.load_en    <= 0;
		vif.drv_cb.load_addr  <= 0;
		vif.drv_cb.load_instr <= 0;
		@(vif.drv_cb);

		forever begin
			seq_item_port.get_next_item(req);
			drive_item(req);
			seq_item_port.item_done();
		end
	endtask

	task drive_item(riscv_tx tx);
		// load one instruction, cpu stays in reset
		vif.drv_cb.rst        <= 0;
		vif.drv_cb.load_en    <= 1;
		vif.drv_cb.load_addr  <= tx.pc / 4;
		vif.drv_cb.load_instr <= tx.encode();
		@(vif.drv_cb);

		// last instruction, now run the program
		if(tx.last) begin
			vif.drv_cb.load_en <= 0;
			vif.drv_cb.rst     <= 1;
			repeat(2*(tx.pc/4) + 20)
				@(vif.drv_cb);
		end
	endtask

endclass
