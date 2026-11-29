`ifndef GPIO_AGENT_SV
`define GPIO_AGENT_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

interface gpio_if (input logic clk, input logic rst_n, inout wire [31:0] pins);
    logic [31:0] ext_drive_en;
    logic [31:0] ext_drive_val;

    genvar gi;
    generate
        for (gi = 0; gi < 32; gi = gi + 1) begin : g_gpio_drv
            assign pins[gi] = ext_drive_en[gi] ? ext_drive_val[gi] : 1'bz;
        end
    endgenerate

    initial begin
        ext_drive_en  = 32'h0;
        ext_drive_val = 32'h0;
    end
endinterface

class gpio_item extends uvm_sequence_item;
    rand logic [31:0] drive_en;
    rand logic [31:0] drive_val;
    logic [31:0]      observed_pins;

    `uvm_object_utils_begin(gpio_item)
        `uvm_field_int(drive_en,      UVM_ALL_ON)
        `uvm_field_int(drive_val,     UVM_ALL_ON)
        `uvm_field_int(observed_pins, UVM_ALL_ON)
    `uvm_object_utils_end

    function new(string name = "gpio_item");
        super.new(name);
    endfunction
endclass

class gpio_sequencer extends uvm_sequencer#(gpio_item);
    `uvm_component_utils(gpio_sequencer)
    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction
endclass

class gpio_driver extends uvm_driver#(gpio_item);
    `uvm_component_utils(gpio_driver)
    virtual gpio_if vif;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(virtual gpio_if)::get(this, "", "vif", vif)) begin
            `uvm_warning("GPIO_DRV", "No virtual gpio_if configured; GPIO driver idle")
        end
    endfunction

    task run_phase(uvm_phase phase);
        gpio_item req;
        if (vif == null) return;
        forever begin
            seq_item_port.get_next_item(req);
            @(posedge vif.clk);
            vif.ext_drive_en  <= req.drive_en;
            vif.ext_drive_val <= req.drive_val;
            repeat (3) @(posedge vif.clk); // Allow 2-FF input synchronizer to settle
            req.observed_pins = vif.pins;
            seq_item_port.item_done();
        end
    endtask
endclass

class gpio_monitor extends uvm_monitor;
    `uvm_component_utils(gpio_monitor)
    virtual gpio_if vif;
    uvm_analysis_port#(gpio_item) ap;
    int unsigned change_count;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        ap = new("ap", this);
        change_count = 0;
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(virtual gpio_if)::get(this, "", "vif", vif)) begin
            `uvm_warning("GPIO_MON", "No virtual gpio_if configured; GPIO monitor idle")
        end
    endfunction

    task run_phase(uvm_phase phase);
        logic [31:0] last_pins;
        if (vif == null) return;
        last_pins = 32'hz;
        forever begin
            @(posedge vif.clk);
            if (!vif.rst_n) begin
                last_pins = 32'hz;
            end else if (vif.pins !== last_pins) begin
                gpio_item it = gpio_item::type_id::create("gpio_it");
                it.drive_en      = vif.ext_drive_en;
                it.drive_val     = vif.ext_drive_val;
                it.observed_pins = vif.pins;
                last_pins        = vif.pins;
                ap.write(it);
                change_count++;
            end
        end
    endtask
endclass

class gpio_agent extends uvm_agent;
    `uvm_component_utils(gpio_agent)
    gpio_sequencer sqr;
    gpio_driver    drv;
    gpio_monitor   mon;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        mon = gpio_monitor::type_id::create("mon", this);
        if (get_is_active() == UVM_ACTIVE) begin
            sqr = gpio_sequencer::type_id::create("sqr", this);
            drv = gpio_driver::type_id::create("drv", this);
        end
    endfunction

    function void connect_phase(uvm_phase phase);
        super.connect_phase(phase);
        if (get_is_active() == UVM_ACTIVE) begin
            drv.seq_item_port.connect(sqr.seq_item_export);
        end
    endfunction
endclass

`endif
