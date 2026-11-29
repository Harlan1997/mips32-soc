`ifndef APB_AGENT_SV
`define APB_AGENT_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

interface apb_if (input logic pclk, input logic presetn);
    logic [31:0] paddr;
    logic        psel;
    logic        penable;
    logic        pwrite;
    logic [31:0] pwdata;
    logic [31:0] prdata;
    logic        pready;
    logic        pslverr;
endinterface

class apb_item extends uvm_sequence_item;
    logic [31:0] addr;
    logic        write;
    logic [31:0] wdata;
    logic [31:0] rdata;
    logic        slverr;

    `uvm_object_utils_begin(apb_item)
        `uvm_field_int(addr,   UVM_ALL_ON)
        `uvm_field_int(write,  UVM_ALL_ON)
        `uvm_field_int(wdata,  UVM_ALL_ON)
        `uvm_field_int(rdata,  UVM_ALL_ON)
        `uvm_field_int(slverr, UVM_ALL_ON)
    `uvm_object_utils_end

    function new(string name = "apb_item");
        super.new(name);
    endfunction
endclass

class apb_monitor extends uvm_monitor;
    `uvm_component_utils(apb_monitor)
    virtual apb_if vif;
    uvm_analysis_port#(apb_item) ap;
    int unsigned tx_count;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        ap = new("ap", this);
        tx_count = 0;
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif)) begin
            `uvm_warning("APB_MON", "No virtual apb_if configured; APB monitor idle")
        end
    endfunction

    task run_phase(uvm_phase phase);
        logic        prev_setup;
        logic [31:0] prev_paddr;
        logic        prev_pwrite;
        logic [31:0] prev_pwdata;
        if (vif == null) return;
        prev_setup  = 1'b0;
        prev_paddr  = 32'h0;
        prev_pwrite = 1'b0;
        prev_pwdata = 32'h0;
        forever begin
            @(posedge vif.pclk);
            if (!vif.presetn) begin
                prev_setup = 1'b0;
            end else begin
                // Protocol check: PENABLE must not assert without PSEL
                if (vif.penable && !vif.psel) begin
                    `uvm_error("APB_PROTO", "PENABLE asserted while PSEL is low")
                end
                // Protocol check: PADDR/PWRITE/PWDATA stable from SETUP/WAIT to ACCESS
                if (prev_setup && vif.psel && vif.penable) begin
                    if (vif.paddr !== prev_paddr || vif.pwrite !== prev_pwrite) begin
                        `uvm_error("APB_PROTO", $sformatf("PADDR/PWRITE changed during APB access: addr %08h->%08h wr %b->%b",
                                   prev_paddr, vif.paddr, prev_pwrite, vif.pwrite))
                    end
                    if (vif.pwrite && (vif.pwdata !== prev_pwdata)) begin
                        `uvm_error("APB_PROTO", $sformatf("PWDATA changed during APB write: %08h->%08h",
                                   prev_pwdata, vif.pwdata))
                    end
                end

                if (vif.psel && vif.penable && vif.pready) begin
                    apb_item it = apb_item::type_id::create("apb_it");
                    it.addr   = vif.paddr;
                    it.write  = vif.pwrite;
                    it.wdata  = vif.pwdata;
                    it.rdata  = vif.prdata;
                    it.slverr = vif.pslverr;
                    ap.write(it);
                    tx_count++;
                    prev_setup = 1'b0;
                end else if (vif.psel) begin
                    prev_setup  = 1'b1;
                    prev_paddr  = vif.paddr;
                    prev_pwrite = vif.pwrite;
                    prev_pwdata = vif.pwdata;
                end else begin
                    prev_setup = 1'b0;
                end
            end
        end
    endtask
endclass

class apb_agent extends uvm_agent;
    `uvm_component_utils(apb_agent)
    apb_monitor mon;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        mon = apb_monitor::type_id::create("mon", this);
    endfunction
endclass

`endif
