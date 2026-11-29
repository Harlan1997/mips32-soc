`ifndef JTAG_AGENT_SV
`define JTAG_AGENT_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

interface jtag_if (input logic tck, input logic rst_n);
    logic tms;
    logic tdi;
    logic tdo;
endinterface

class jtag_item extends uvm_sequence_item;
    bit           is_ir;
    int unsigned  shift_bits;
    logic [63:0]  tdi_data;
    logic [63:0]  tdo_data;

    `uvm_object_utils_begin(jtag_item)
        `uvm_field_int(is_ir,      UVM_ALL_ON)
        `uvm_field_int(shift_bits, UVM_ALL_ON)
        `uvm_field_int(tdi_data,   UVM_ALL_ON)
        `uvm_field_int(tdo_data,   UVM_ALL_ON)
    `uvm_object_utils_end

    function new(string name = "jtag_item");
        super.new(name);
    endfunction
endclass

class jtag_monitor extends uvm_monitor;
    `uvm_component_utils(jtag_monitor)
    virtual jtag_if vif;
    uvm_analysis_port#(jtag_item) ap;
    int unsigned ir_updates;
    int unsigned dr_updates;

    typedef enum logic [3:0] {
        TLR=0, RTI=1, SEL_DR=2, CAP_DR=3, SH_DR=4, EX1_DR=5, PAUSE_DR=6, EX2_DR=7, UPD_DR=8,
        SEL_IR=9, CAP_IR=10, SH_IR=11, EX1_IR=12, PAUSE_IR=13, EX2_IR=14, UPD_IR=15
    } tap_state_e;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        ap = new("ap", this);
        ir_updates = 0;
        dr_updates = 0;
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(virtual jtag_if)::get(this, "", "vif", vif)) begin
            `uvm_warning("JTAG_MON", "No virtual jtag_if configured; JTAG monitor idle")
        end
    endfunction

    task run_phase(uvm_phase phase);
        tap_state_e st = TLR;
        logic [63:0] tdi_sh = 64'h0;
        logic [63:0] tdo_sh = 64'h0;
        int unsigned cnt = 0;
        if (vif == null) return;
        forever begin
            @(posedge vif.tck);
            if (!vif.rst_n) begin
                st = TLR; cnt = 0; tdi_sh = 64'h0; tdo_sh = 64'h0;
            end else begin
                if (st == SH_DR || st == SH_IR) begin
                    if (cnt < 64) begin
                        tdi_sh[cnt] = vif.tdi;
                        tdo_sh[cnt] = vif.tdo;
                    end
                    cnt++;
                end else if (st == CAP_DR || st == CAP_IR) begin
                    cnt = 0; tdi_sh = 64'h0; tdo_sh = 64'h0;
                end else if (st == UPD_DR || st == UPD_IR) begin
                    jtag_item it = jtag_item::type_id::create("jtag_it");
                    it.is_ir      = (st == UPD_IR);
                    it.shift_bits = cnt;
                    it.tdi_data   = tdi_sh;
                    it.tdo_data   = tdo_sh;
                    ap.write(it);
                    if (st == UPD_IR) ir_updates++;
                    else              dr_updates++;
                end

                case (st)
                    TLR:      st = vif.tms ? TLR    : RTI;
                    RTI:      st = vif.tms ? SEL_DR : RTI;
                    SEL_DR:   st = vif.tms ? SEL_IR : CAP_DR;
                    CAP_DR:   st = vif.tms ? EX1_DR : SH_DR;
                    SH_DR:    st = vif.tms ? EX1_DR : SH_DR;
                    EX1_DR:   st = vif.tms ? UPD_DR : PAUSE_DR;
                    PAUSE_DR: st = vif.tms ? EX2_DR : PAUSE_DR;
                    EX2_DR:   st = vif.tms ? UPD_DR : SH_DR;
                    UPD_DR:   st = vif.tms ? SEL_DR : RTI;
                    SEL_IR:   st = vif.tms ? TLR    : CAP_IR;
                    CAP_IR:   st = vif.tms ? EX1_IR : SH_IR;
                    SH_IR:    st = vif.tms ? EX1_IR : SH_IR;
                    EX1_IR:   st = vif.tms ? UPD_IR : PAUSE_IR;
                    PAUSE_IR: st = vif.tms ? EX2_IR : PAUSE_IR;
                    EX2_IR:   st = vif.tms ? UPD_IR : SH_IR;
                    UPD_IR:   st = vif.tms ? SEL_DR : RTI;
                endcase
            end
        end
    endtask
endclass

class jtag_agent extends uvm_agent;
    `uvm_component_utils(jtag_agent)
    jtag_monitor mon;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        mon = jtag_monitor::type_id::create("mon", this);
    endfunction
endclass

`endif
