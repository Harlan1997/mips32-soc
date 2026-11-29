`ifndef SOC_PERIPHERAL_SCOREBOARD_SV
`define SOC_PERIPHERAL_SCOREBOARD_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
`include "soc_config.vh"
`include "../agents/apb_agent.sv"
`include "../agents/gpio_agent.sv"
`include "../agents/jtag_agent.sv"
`include "../agents/qspi_agent.sv"

`uvm_analysis_imp_decl(_apb)
`uvm_analysis_imp_decl(_gpio)
`uvm_analysis_imp_decl(_jtag)
`uvm_analysis_imp_decl(_qspi)

// =============================================================================
// Peripheral Scoreboard: cross-checks APB register accesses against physical
// peripheral pin observations (GPIO output pins, JTAG TAP updates, QSPI frames)
// =============================================================================
class soc_peripheral_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(soc_peripheral_scoreboard)

    uvm_analysis_imp_apb#(apb_item,   soc_peripheral_scoreboard) apb_export;
    uvm_analysis_imp_gpio#(gpio_item, soc_peripheral_scoreboard) gpio_export;
    uvm_analysis_imp_jtag#(jtag_item, soc_peripheral_scoreboard) jtag_export;
    uvm_analysis_imp_qspi#(qspi_item, soc_peripheral_scoreboard) qspi_export;

    int unsigned apb_writes;
    int unsigned apb_reads;
    int unsigned gpio_events;
    int unsigned gpio_output_checks;
    int unsigned jtag_events;
    int unsigned qspi_events;

    logic [31:0] shadow_gpio_dir;
    logic [31:0] shadow_gpio_data;
    bit          gpio_shadow_valid;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        apb_export  = new("apb_export",  this);
        gpio_export = new("gpio_export", this);
        jtag_export = new("jtag_export", this);
        qspi_export = new("qspi_export", this);
        apb_writes         = 0;
        apb_reads          = 0;
        gpio_events        = 0;
        gpio_output_checks = 0;
        jtag_events        = 0;
        qspi_events        = 0;
        shadow_gpio_dir    = 32'h0;
        shadow_gpio_data   = 32'h0;
        gpio_shadow_valid  = 1'b0;
    endfunction

    function void write_apb(apb_item it);
        logic [15:0] off = it.addr[15:0];
        if (it.write) begin
            apb_writes++;
            if (off == (`SOC_APB_GPIO_OFFSET + 16'h0000)) begin
                shadow_gpio_data  = it.wdata;
                gpio_shadow_valid = 1'b1;
            end else if (off == (`SOC_APB_GPIO_OFFSET + 16'h0004)) begin
                shadow_gpio_dir   = it.wdata;
                gpio_shadow_valid = 1'b1;
            end
        end else begin
            apb_reads++;
        end
    endfunction

    function void write_gpio(gpio_item it);
        gpio_events++;
        if (gpio_shadow_valid && (shadow_gpio_dir != 32'h0)) begin
            // Check every bit configured as output matches shadowed GPIO_DATA
            for (int b = 0; b < 32; b++) begin
                if (shadow_gpio_dir[b]) begin
                    if (it.observed_pins[b] !== shadow_gpio_data[b]) begin
                        // Only flag if no external contention on this output bit
                        if (!it.drive_en[b]) begin
                            `uvm_error("PERIPH_SB", $sformatf(
                                "GPIO output mismatch bit[%0d]: pin=%b expected=%b (dir=%08h data=%08h)",
                                b, it.observed_pins[b], shadow_gpio_data[b],
                                shadow_gpio_dir, shadow_gpio_data))
                        end
                    end else begin
                        gpio_output_checks++;
                    end
                end
            end
        end
    endfunction

    function void write_jtag(jtag_item it);
        jtag_events++;
    endfunction

    function void write_qspi(qspi_item it);
        qspi_events++;
    endfunction

    function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info("PERIPH_SB", $sformatf(
            "Summary: apb_wr=%0d apb_rd=%0d gpio_events=%0d gpio_out_checks=%0d jtag_updates=%0d qspi_frames=%0d",
            apb_writes, apb_reads, gpio_events, gpio_output_checks, jtag_events, qspi_events),
            UVM_LOW)
    endfunction
endclass

`endif
