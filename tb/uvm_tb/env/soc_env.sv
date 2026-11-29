`ifndef SOC_ENV_SV
`define SOC_ENV_SV
import uvm_pkg::*;
`include "uvm_macros.svh"
`include "../agents/axi_agent.sv"
`include "../agents/axi_master_agent.sv"
`include "../agents/apb_agent.sv"
`include "../agents/gpio_agent.sv"
`include "../agents/jtag_agent.sv"
`include "../agents/qspi_agent.sv"
`include "../ral/axi_ral_adapter.sv"
`include "../ral/soc_ral_block.sv"
`include "soc_scoreboard.sv"
`include "soc_peripheral_scoreboard.sv"
`include "soc_bus_coverage.sv"
class soc_env extends uvm_env;
    `uvm_component_utils(soc_env)
    axi_agent                 m_axi_agent; // Slave
    axi_master_agent          m_axi_master_agent; // Master
    apb_agent                 m_apb_agent;
    gpio_agent                m_gpio_agent;
    jtag_agent                m_jtag_agent;
    qspi_agent                m_qspi_agent;
    soc_scoreboard            sb;
    soc_peripheral_scoreboard periph_sb;
    soc_bus_coverage          cov;
    soc_ral_block             ral_model;
    axi_ral_adapter           ral_adapter;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        m_axi_agent = axi_agent::type_id::create("m_axi_agent", this);
        m_axi_master_agent = axi_master_agent::type_id::create("m_axi_master_agent", this);
        m_apb_agent  = apb_agent::type_id::create("m_apb_agent", this);
        m_gpio_agent = gpio_agent::type_id::create("m_gpio_agent", this);
        m_jtag_agent = jtag_agent::type_id::create("m_jtag_agent", this);
        m_qspi_agent = qspi_agent::type_id::create("m_qspi_agent", this);
        sb = soc_scoreboard::type_id::create("sb", this);
        periph_sb = soc_peripheral_scoreboard::type_id::create("periph_sb", this);
        cov = soc_bus_coverage::type_id::create("cov", this);
        ral_model = soc_ral_block::type_id::create("ral_model");
        ral_model.build();
        ral_adapter = axi_ral_adapter::type_id::create("ral_adapter");
    endfunction
    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        m_axi_agent.mon.ap.connect(sb.sram_export);
        m_axi_master_agent.mon.ap.connect(sb.ext_export);
        m_axi_agent.mon.ap.connect(cov.sram_export);
        m_axi_master_agent.mon.ap.connect(cov.ext_export);
        m_apb_agent.mon.ap.connect(periph_sb.apb_export);
        m_gpio_agent.mon.ap.connect(periph_sb.gpio_export);
        m_jtag_agent.mon.ap.connect(periph_sb.jtag_export);
        m_qspi_agent.mon.ap.connect(periph_sb.qspi_export);
        if (m_axi_master_agent.get_is_active() == UVM_ACTIVE) begin
            ral_model.default_map.set_sequencer(m_axi_master_agent.sqr, ral_adapter);
            ral_model.default_map.set_auto_predict(1);
        end
    endfunction
endclass
`endif
