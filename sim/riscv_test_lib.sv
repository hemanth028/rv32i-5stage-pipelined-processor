class riscv_base_test extends uvm_test;
	`uvm_component_utils(riscv_base_test)

	`NEW_COMP
	riscv_env env;

	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		env=riscv_env::type_id::create("env",this);
		`uvm_info("base_test","build_phase of base_test",UVM_HIGH)
	endfunction

	function void end_of_elaboration_phase(uvm_phase phase);
		super.end_of_elaboration_phase(phase);
		uvm_top.print_topology();
	endfunction
endclass

class test_alu extends riscv_base_test;
	`uvm_component_utils(test_alu)
	`NEW_COMP
	task run_phase(uvm_phase phase);
		seq_alu seq;
		seq=seq_alu::type_id::create("seq");
		uvm_config_db#(int)::set(this,"*","count",100);
		phase.raise_objection(this);
		seq.start(env.agent.sqr);
		phase.drop_objection(this);
	endtask
endclass

class test_mem extends riscv_base_test;
	`uvm_component_utils(test_mem)
	`NEW_COMP
	task run_phase(uvm_phase phase);
		seq_mem seq;
		seq=seq_mem::type_id::create("seq");
		uvm_config_db#(int)::set(this,"*","count",100);
		phase.raise_objection(this);
		seq.start(env.agent.sqr);
		phase.drop_objection(this);
	endtask
endclass

class test_branch extends riscv_base_test;
	`uvm_component_utils(test_branch)
	`NEW_COMP
	task run_phase(uvm_phase phase);
		seq_branch seq;
		seq=seq_branch::type_id::create("seq");
		uvm_config_db#(int)::set(this,"*","count",60);
		phase.raise_objection(this);
		seq.start(env.agent.sqr);
		phase.drop_objection(this);
	endtask
endclass


class test_rand extends riscv_base_test;
	`uvm_component_utils(test_rand)
	`NEW_COMP
	task run_phase(uvm_phase phase);
		seq_rand seq;
		seq=seq_rand::type_id::create("seq");
		uvm_config_db#(int)::set(this,"*","count",123);
		phase.raise_objection(this);
		seq.start(env.agent.sqr);
		phase.drop_objection(this);
	endtask
endclass


class test_lb extends riscv_base_test;
	`uvm_component_utils(test_lb)
	`NEW_COMP
	task run_phase(uvm_phase phase);
		seq_lb seq;
		seq=seq_lb::type_id::create("seq");
		phase.raise_objection(this);
		seq.start(env.agent.sqr);
		phase.drop_objection(this);
	endtask
endclass


class test_sub extends riscv_base_test;
	`uvm_component_utils(test_sub)
	`NEW_COMP
	task run_phase(uvm_phase phase);
		seq_sub seq;
		seq=seq_sub::type_id::create("seq");
		phase.raise_objection(this);
		seq.start(env.agent.sqr);
		phase.drop_objection(this);
	endtask
endclass
