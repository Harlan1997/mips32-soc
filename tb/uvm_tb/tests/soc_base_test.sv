`ifndef SOC_BASE_TEST_SV
`define SOC_BASE_TEST_SV
import uvm_pkg::*;
`include "uvm_macros.svh"
`include "../env/soc_env.sv"

class soc_base_test extends uvm_test;
    `uvm_component_utils(soc_base_test)
    soc_env env;
    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        uvm_config_db#(uvm_active_passive_enum)::set(this, "env.m_axi_agent", "is_active", UVM_PASSIVE);
        uvm_config_db#(uvm_active_passive_enum)::set(this, "env.m_axi_master_agent", "is_active", UVM_ACTIVE);
        uvm_config_db#(uvm_active_passive_enum)::set(this, "env.m_apb_agent",  "is_active", UVM_PASSIVE);
        uvm_config_db#(uvm_active_passive_enum)::set(this, "env.m_jtag_agent", "is_active", UVM_PASSIVE);
        uvm_config_db#(uvm_active_passive_enum)::set(this, "env.m_qspi_agent", "is_active", UVM_PASSIVE);
        if (!uvm_config_db#(uvm_active_passive_enum)::exists(this, "env.m_gpio_agent", "is_active"))
            uvm_config_db#(uvm_active_passive_enum)::set(this, "env.m_gpio_agent", "is_active", UVM_PASSIVE);
        env = soc_env::type_id::create("env", this);
    endfunction
    
    task run_phase(uvm_phase phase);
        phase.raise_objection(this);
        `uvm_info("TEST", "Running firmware and passive fabric observation test...", UVM_LOW)
        // Timeout watchdog
        fork
            begin
                #6000000000;
                `uvm_info("TEST", "Test completed (timeout).", UVM_LOW)
            end
        join_any
        phase.drop_objection(this);
    endtask
endclass
`endif
