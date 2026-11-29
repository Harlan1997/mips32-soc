`ifndef AXI_RAL_ADAPTER_SV
`define AXI_RAL_ADAPTER_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
`include "soc_config.vh"
`include "../agents/axi_transaction.sv"

// =============================================================================
// UVM RAL Adapter: translates uvm_reg_bus_op <-> axi_transaction
// =============================================================================
class axi_ral_adapter extends uvm_reg_adapter;
    `uvm_object_utils(axi_ral_adapter)

    function new(string name = "axi_ral_adapter");
        super.new(name);
        supports_byte_enable = 1'b1;
        provides_responses   = 1'b0;
    endfunction

    virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
        axi_transaction tr;
        tr = axi_transaction::type_id::create("ral_axi_tr");
        tr.trans_type = (rw.kind == UVM_WRITE) ? AXI_WRITE : AXI_READ;
        tr.id         = 4'h1;
        tr.addr       = rw.addr[31:0];
        tr.len        = 8'h00;   // Single-beat 32-bit register access
        tr.size       = 3'b010;  // 4 bytes
        tr.burst      = 2'b01;   // INCR
        tr.data       = new[1];
        tr.strb       = new[1];
        tr.resp       = new[1];
        tr.data[0]    = rw.data[31:0];
        tr.strb[0]    = (rw.byte_en[3:0] == 4'h0) ? 4'hF : rw.byte_en[3:0];
        tr.resp[0]    = `SOC_AXI_RESP_OKAY;
        return tr;
    endfunction

    virtual function void bus2reg(uvm_sequence_item bus_item, ref uvm_reg_bus_op rw);
        axi_transaction tr;
        if (!$cast(tr, bus_item)) begin
            `uvm_fatal("RAL_ADAPTER", "bus_item is not of type axi_transaction")
            return;
        end
        rw.kind   = (tr.trans_type == AXI_WRITE) ? UVM_WRITE : UVM_READ;
        rw.addr   = tr.addr;
        rw.data   = (tr.data.size() > 0) ? tr.data[0] : 32'h0;
        rw.status = ((tr.resp.size() > 0) && (tr.resp[0] == `SOC_AXI_RESP_OKAY))
                    ? UVM_IS_OK : UVM_NOT_OK;
    endfunction
endclass

`endif
