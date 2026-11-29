`ifndef SOC_RAL_BIT_BASH_TEST_SV
`define SOC_RAL_BIT_BASH_TEST_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
`include "soc_base_test.sv"

// =============================================================================
// UVM RAL Bit-Bash, Access-Policy & Peripheral Agent Integration Test (Gap #8)
// 1. Runs standard UVM uvm_reg_bit_bash_seq across all RW APB registers.
// 2. Verifies RO / WO / W1C access policies via RAL frontdoor.
// 3. Exercises active GPIO UVM agent + APB monitor + peripheral scoreboard.
// =============================================================================
class gpio_drive_seq extends uvm_sequence#(gpio_item);
    `uvm_object_utils(gpio_drive_seq)
    logic [31:0] drive_en;
    logic [31:0] drive_val;

    function new(string name = "gpio_drive_seq");
        super.new(name);
    endfunction

    task body();
        gpio_item req = gpio_item::type_id::create("gpio_req");
        start_item(req);
        req.drive_en  = drive_en;
        req.drive_val = drive_val;
        finish_item(req);
    endtask
endclass

class soc_ral_bit_bash_test extends soc_base_test;
    `uvm_component_utils(soc_ral_bit_bash_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        uvm_config_db#(uvm_active_passive_enum)::set(this, "env.m_gpio_agent", "is_active", UVM_ACTIVE);
        super.build_phase(phase);
    endfunction

    task run_phase(uvm_phase phase);
        uvm_reg_bit_bash_seq bash_seq;
        gpio_drive_seq       gseq;
        uvm_status_e         status;
        uvm_reg_data_t       rdata;

        phase.raise_objection(this);
        `uvm_info("RAL_BASH", "Starting UVM RAL bit-bash, access-policy & GPIO agent test...", UVM_LOW)

        #200;

        // 1. Access Policy: W1C (BOOT_STATUS.RESET_CAUSE bit 0 = POR; verify before bit-bash clears it)
        env.ral_model.boot_status.reset_cause.read(status, rdata);
        if (rdata[0] !== 1'b1)
            `uvm_error("RAL_POLICY", $sformatf("W1C RESET_CAUSE[0] expected 1 after POR, got 0x%08h", rdata))
        // Writing 0 must NOT clear bit 0
        env.ral_model.boot_status.reset_cause.write(status, 32'h0);
        env.ral_model.boot_status.reset_cause.read(status, rdata);
        if (rdata[0] !== 1'b1)
            `uvm_error("RAL_POLICY", $sformatf("W1C RESET_CAUSE[0] cleared by write-0: got 0x%08h", rdata))
        // Writing 1 MUST clear bit 0
        env.ral_model.boot_status.reset_cause.write(status, 32'h1);
        env.ral_model.boot_status.reset_cause.read(status, rdata);
        if (rdata[0] !== 1'b0)
            `uvm_error("RAL_POLICY", $sformatf("W1C RESET_CAUSE[0] not cleared by write-1: got 0x%08h", rdata))

        // 2. Built-in UVM RAL Bit-Bash across all RW registers
        bash_seq = uvm_reg_bit_bash_seq::type_id::create("bash_seq");
        bash_seq.model = env.ral_model;
        bash_seq.start(null);

        // 3. Access Policy: RO registers must ignore writes
        env.ral_model.qspi.version.write(status, 32'hDEAD_BEEF);
        env.ral_model.qspi.version.read(status, rdata);
        if (rdata !== 32'h5153_5001)
            `uvm_error("RAL_POLICY", $sformatf("RO QSPI.VERSION modified by write: got 0x%08h", rdata))

        env.ral_model.wdt.val.write(status, 32'hCAFE_BABE);
        env.ral_model.wdt.val.read(status, rdata);
        if (rdata !== 32'h0000_0000)
            `uvm_error("RAL_POLICY", $sformatf("RO WDT.VAL modified by write: got 0x%08h", rdata))

        // 4. Access Policy: WO (QSPI.CONTROL reads 0)
        env.ral_model.qspi.control.write(status, 32'h1);
        env.ral_model.qspi.control.read(status, rdata);
        if (rdata !== 32'h0)
            `uvm_error("RAL_POLICY", $sformatf("WO QSPI.CONTROL returned non-zero: 0x%08h", rdata))

        // 5. GPIO RAL <-> GPIO Active Agent <-> Peripheral Scoreboard cross-check
        //    Configure [15:0] as outputs driven by RTL, [31:16] as inputs driven by GPIO agent
        env.ral_model.gpio.data.write(status, 32'h0000_A55A);
        env.ral_model.gpio.dir.write(status,  32'h0000_FFFF);

        gseq = gpio_drive_seq::type_id::create("gseq");
        gseq.drive_en  = 32'hFFFF_0000;
        gseq.drive_val = 32'h5AA5_0000;
        gseq.start(env.m_gpio_agent.sqr);

        env.ral_model.gpio.data.read(status, rdata);
        if (rdata !== 32'h5AA5_A55A)
            `uvm_error("RAL_GPIO", $sformatf("GPIO RAL/Agent loopback mismatch: got 0x%08h exp 0x5AA5A55A", rdata))

        // Release external GPIO drive and restore direction
        gseq = gpio_drive_seq::type_id::create("gseq_rel");
        gseq.drive_en  = 32'h0000_0000;
        gseq.drive_val = 32'h0000_0000;
        gseq.start(env.m_gpio_agent.sqr);
        env.ral_model.gpio.dir.write(status, 32'h0000_0000);

        if (env.periph_sb.gpio_output_checks == 0)
            `uvm_error("RAL_GPIO", "Peripheral scoreboard recorded 0 GPIO output pin checks")

        `uvm_info("RAL_BASH", $sformatf("RAL Bit-Bash + Access Policy + GPIO Agent PASS (apb_wr=%0d apb_rd=%0d gpio_chk=%0d)",
                  env.periph_sb.apb_writes, env.periph_sb.apb_reads, env.periph_sb.gpio_output_checks), UVM_LOW)
        phase.drop_objection(this);
    endtask
endclass

`endif
