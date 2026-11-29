`ifndef SOC_RAL_HW_RESET_TEST_SV
`define SOC_RAL_HW_RESET_TEST_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
`include "soc_base_test.sv"

// =============================================================================
// UVM RAL Hardware Reset Verification Test (Gap #8)
// Runs standard UVM uvm_reg_hw_reset_seq across all modeled APB peripherals
// and verifies key non-zero reset constants via RAL frontdoor reads.
// =============================================================================
class soc_ral_hw_reset_test extends soc_base_test;
    `uvm_component_utils(soc_ral_hw_reset_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        uvm_reg_hw_reset_seq rst_seq;
        uvm_status_e         status;
        uvm_reg_data_t       rdata;

        phase.raise_objection(this);
        `uvm_info("RAL_RST", "Starting UVM RAL hardware reset sequence...", UVM_LOW)

        // Wait for initial SoC reset release
        #200;

        rst_seq = uvm_reg_hw_reset_seq::type_id::create("rst_seq");
        rst_seq.model = env.ral_model;
        rst_seq.start(null);

        // Explicit spot checks of non-zero architectural reset values
        env.ral_model.qspi.version.read(status, rdata);
        if (status != UVM_IS_OK || rdata !== 32'h5153_5001)
            `uvm_error("RAL_RST", $sformatf("QSPI.VERSION reset mismatch: got 0x%08h exp 0x51535001", rdata))

        env.ral_model.wdt.load.read(status, rdata);
        if (status != UVM_IS_OK || rdata !== 32'hFFFF_FFFF)
            `uvm_error("RAL_RST", $sformatf("WDT.LOAD reset mismatch: got 0x%08h exp 0xFFFFFFFF", rdata))

        env.ral_model.boot_status.reset_cause.read(status, rdata);
        if (status != UVM_IS_OK || rdata[1:0] !== 2'b01)
            `uvm_error("RAL_RST", $sformatf("BOOT_STATUS.RESET_CAUSE reset mismatch: got 0x%08h exp 0x1", rdata))

        env.ral_model.vic.vec_id.read(status, rdata);
        if (status != UVM_IS_OK || rdata[7:0] !== 8'hFF)
            `uvm_error("RAL_RST", $sformatf("VIC.VEC_ID reset mismatch: got 0x%08h exp 0xFF", rdata))

        if (env.periph_sb.apb_reads == 0)
            `uvm_error("RAL_RST", "APB monitor observed 0 reads during RAL reset test")

        `uvm_info("RAL_RST", $sformatf("RAL HW Reset PASS (apb_reads=%0d)", env.periph_sb.apb_reads), UVM_LOW)
        phase.drop_objection(this);
    endtask
endclass

`endif
