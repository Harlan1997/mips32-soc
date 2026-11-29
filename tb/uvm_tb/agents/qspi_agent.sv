`ifndef QSPI_AGENT_SV
`define QSPI_AGENT_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

interface qspi_if (input logic clk, input logic rst_n);
    logic sclk;
    logic cs_n;
    logic mosi;
    logic miso;
endinterface

class qspi_item extends uvm_sequence_item;
    int unsigned bit_count;
    logic [7:0]  cmd_byte;
    logic [31:0] first_miso_word;

    `uvm_object_utils_begin(qspi_item)
        `uvm_field_int(bit_count,       UVM_ALL_ON)
        `uvm_field_int(cmd_byte,        UVM_ALL_ON)
        `uvm_field_int(first_miso_word, UVM_ALL_ON)
    `uvm_object_utils_end

    function new(string name = "qspi_item");
        super.new(name);
    endfunction
endclass

class qspi_monitor extends uvm_monitor;
    `uvm_component_utils(qspi_monitor)
    virtual qspi_if vif;
    uvm_analysis_port#(qspi_item) ap;
    int unsigned frame_count;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        ap = new("ap", this);
        frame_count = 0;
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(virtual qspi_if)::get(this, "", "vif", vif)) begin
            `uvm_warning("QSPI_MON", "No virtual qspi_if configured; QSPI monitor idle")
        end
    endfunction

    task run_phase(uvm_phase phase);
        logic        prev_cs_n;
        logic        prev_sclk;
        int unsigned bits;
        logic [7:0]  cmd;
        logic [31:0] miso_w;
        if (vif == null) return;
        prev_cs_n = 1'b1;
        prev_sclk = 1'b0;
        bits      = 0;
        cmd       = 8'h0;
        miso_w    = 32'h0;
        forever begin
            @(posedge vif.clk);
            if (!vif.rst_n) begin
                prev_cs_n = 1'b1; prev_sclk = 1'b0; bits = 0;
            end else begin
                if (!vif.cs_n) begin
                    if (prev_cs_n) begin
                        bits = 0; cmd = 8'h0; miso_w = 32'h0;
                    end
                    if (!prev_sclk && vif.sclk) begin
                        if (bits < 8)  cmd    = {cmd[6:0], vif.mosi};
                        if (bits < 32) miso_w = {miso_w[30:0], vif.miso};
                        bits++;
                    end
                end else if (!prev_cs_n && bits > 0) begin
                    qspi_item it = qspi_item::type_id::create("qspi_it");
                    it.bit_count       = bits;
                    it.cmd_byte        = cmd;
                    it.first_miso_word = miso_w;
                    ap.write(it);
                    frame_count++;
                    bits = 0;
                end
                prev_cs_n = vif.cs_n;
                prev_sclk = vif.sclk;
            end
        end
    endtask
endclass

class qspi_agent extends uvm_agent;
    `uvm_component_utils(qspi_agent)
    qspi_monitor mon;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        mon = qspi_monitor::type_id::create("mon", this);
    endfunction
endclass

`endif
