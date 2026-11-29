`ifndef SOC_RAL_BLOCK_SV
`define SOC_RAL_BLOCK_SV

import uvm_pkg::*;
`include "uvm_macros.svh"
`include "soc_config.vh"

// =============================================================================
// MIPS32 SoC UVM Register Abstraction Layer (RAL)
// Covers APB peripherals mapped under 0x4000_0000:
//   - Timer      (0x4000_1000)
//   - GPIO       (0x4000_2000)
//   - DMA        (0x4000_3000)
//   - VIC / PIC  (0x4000_4000)
//   - QSPI Stat  (0x4000_5000)
//   - Watchdog   (0x4000_7000)
//   - Boot Stat  (0x4000_8000)
// =============================================================================

// Generic single-field 32-bit register helper
class soc_ral_reg32 extends uvm_reg;
    `uvm_object_utils(soc_ral_reg32)
    rand uvm_reg_field val;

    int unsigned field_width;
    string       field_access;
    bit          field_volatile;
    uvm_reg_data_t field_reset;
    bit          field_has_reset;

    function new(string name = "soc_ral_reg32");
        super.new(name, 32, UVM_NO_COVERAGE);
        field_width     = 32;
        field_access    = "RW";
        field_volatile  = 1'b0;
        field_reset     = 32'h0;
        field_has_reset = 1'b1;
    endfunction

    function void configure_field(
        int unsigned   width     = 32,
        string         access    = "RW",
        uvm_reg_data_t reset_val = 32'h0,
        bit            is_vol    = 1'b0,
        bit            has_rst   = 1'b1
    );
        field_width     = width;
        field_access    = access;
        field_reset     = reset_val;
        field_volatile  = is_vol;
        field_has_reset = has_rst;
    endfunction

    virtual function void build();
        val = uvm_reg_field::type_id::create("val");
        val.configure(
            .parent(this),
            .size(field_width),
            .lsb_pos(0),
            .access(field_access),
            .volatile(field_volatile),
            .reset(field_reset),
            .has_reset(field_has_reset),
            .is_rand(1),
            .individually_accessible(1)
        );
    endfunction
endclass

// -----------------------------------------------------------------------------
// Timer Sub-Block (0x4000_1000)
// -----------------------------------------------------------------------------
class soc_timer_ral_block extends uvm_reg_block;
    `uvm_object_utils(soc_timer_ral_block)
    rand soc_ral_reg32 ctrl;
    rand soc_ral_reg32 load;
    rand soc_ral_reg32 val;
    rand soc_ral_reg32 irq_status;

    function new(string name = "soc_timer_ral_block");
        super.new(name, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        default_map = create_map("timer_map", 0, 4, UVM_LITTLE_ENDIAN);

        ctrl = soc_ral_reg32::type_id::create("ctrl");
        ctrl.configure_field(32, "RW", 32'h0, 1'b0, 1'b1);
        ctrl.configure(this, null, "");
        ctrl.build();
        // Bit 0 enables countdown and triggers interrupts; skip bit-bash on ctrl
        uvm_resource_db#(bit)::set({"REG::", ctrl.get_full_name()}, "NO_REG_BIT_BASH_TEST", 1, this);
        default_map.add_reg(ctrl, 32'h000, "RW");

        load = soc_ral_reg32::type_id::create("load");
        load.configure_field(32, "RW", 32'h0, 1'b0, 1'b1);
        load.configure(this, null, "");
        load.build();
        default_map.add_reg(load, 32'h004, "RW");

        val = soc_ral_reg32::type_id::create("val");
        val.configure_field(32, "RW", 32'h0, 1'b1, 1'b1);
        val.configure(this, null, "");
        val.build();
        default_map.add_reg(val, 32'h008, "RW");

        irq_status = soc_ral_reg32::type_id::create("irq_status");
        irq_status.configure_field(1, "W1C", 32'h0, 1'b1, 1'b1);
        irq_status.configure(this, null, "");
        irq_status.build();
        default_map.add_reg(irq_status, 32'h00C, "RW");
    endfunction
endclass

// -----------------------------------------------------------------------------
// GPIO Sub-Block (0x4000_2000)
// -----------------------------------------------------------------------------
class soc_gpio_ral_block extends uvm_reg_block;
    `uvm_object_utils(soc_gpio_ral_block)
    rand soc_ral_reg32 data;
    rand soc_ral_reg32 dir;

    function new(string name = "soc_gpio_ral_block");
        super.new(name, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        default_map = create_map("gpio_map", 0, 4, UVM_LITTLE_ENDIAN);

        data = soc_ral_reg32::type_id::create("data");
        data.configure_field(32, "RW", 32'h0, 1'b1, 1'b1);
        data.configure(this, null, "");
        data.build();
        // When dir==0, data reads external pins rather than written output reg
        uvm_resource_db#(bit)::set({"REG::", data.get_full_name()}, "NO_REG_BIT_BASH_TEST", 1, this);
        uvm_resource_db#(bit)::set({"REG::", data.get_full_name()}, "NO_REG_HW_RESET_TEST", 1, this);
        default_map.add_reg(data, 32'h000, "RW");

        dir = soc_ral_reg32::type_id::create("dir");
        dir.configure_field(32, "RW", 32'h0, 1'b0, 1'b1);
        dir.configure(this, null, "");
        dir.build();
        default_map.add_reg(dir, 32'h004, "RW");
    endfunction
endclass

// -----------------------------------------------------------------------------
// DMA Sub-Block (0x4000_3000)
// -----------------------------------------------------------------------------
class soc_dma_ral_block extends uvm_reg_block;
    `uvm_object_utils(soc_dma_ral_block)
    rand soc_ral_reg32 ch1_src;
    rand soc_ral_reg32 ch1_dst;
    rand soc_ral_reg32 ch1_len;
    rand soc_ral_reg32 ch1_desc_head;
    rand soc_ral_reg32 ch1_status;
    rand soc_ral_reg32 global_ctrl;
    rand soc_ral_reg32 irq_status;

    function new(string name = "soc_dma_ral_block");
        super.new(name, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        default_map = create_map("dma_map", 0, 4, UVM_LITTLE_ENDIAN);

        ch1_src = soc_ral_reg32::type_id::create("ch1_src");
        ch1_src.configure_field(32, "RW", 32'h0, 1'b0, 1'b1);
        ch1_src.configure(this, null, "");
        ch1_src.build();
        default_map.add_reg(ch1_src, 32'h084, "RW");

        ch1_dst = soc_ral_reg32::type_id::create("ch1_dst");
        ch1_dst.configure_field(32, "RW", 32'h0, 1'b0, 1'b1);
        ch1_dst.configure(this, null, "");
        ch1_dst.build();
        default_map.add_reg(ch1_dst, 32'h088, "RW");

        ch1_len = soc_ral_reg32::type_id::create("ch1_len");
        ch1_len.configure_field(32, "RW", 32'h0, 1'b0, 1'b1);
        ch1_len.configure(this, null, "");
        ch1_len.build();
        default_map.add_reg(ch1_len, 32'h08C, "RW");

        ch1_desc_head = soc_ral_reg32::type_id::create("ch1_desc_head");
        ch1_desc_head.configure_field(32, "RW", 32'h0, 1'b0, 1'b1);
        ch1_desc_head.configure(this, null, "");
        ch1_desc_head.build();
        default_map.add_reg(ch1_desc_head, 32'h090, "RW");

        ch1_status = soc_ral_reg32::type_id::create("ch1_status");
        ch1_status.configure_field(6, "RO", 32'h0, 1'b1, 1'b1);
        ch1_status.configure(this, null, "");
        ch1_status.build();
        default_map.add_reg(ch1_status, 32'h094, "RO");

        global_ctrl = soc_ral_reg32::type_id::create("global_ctrl");
        global_ctrl.configure_field(1, "RW", 32'h1, 1'b0, 1'b1);
        global_ctrl.configure(this, null, "");
        global_ctrl.build();
        default_map.add_reg(global_ctrl, 32'h100, "RW");

        irq_status = soc_ral_reg32::type_id::create("irq_status");
        irq_status.configure_field(4, "RO", 32'h0, 1'b1, 1'b1);
        irq_status.configure(this, null, "");
        irq_status.build();
        default_map.add_reg(irq_status, 32'h104, "RO");
    endfunction
endclass

// -----------------------------------------------------------------------------
// VIC / PIC Sub-Block (0x4000_4000)
// -----------------------------------------------------------------------------
class soc_vic_ral_block extends uvm_reg_block;
    `uvm_object_utils(soc_vic_ral_block)
    rand soc_ral_reg32 intr_raw;
    rand soc_ral_reg32 intr_enable;
    rand soc_ral_reg32 intr_masked;
    rand soc_ral_reg32 irq_type;
    rand soc_ral_reg32 polarity;
    rand soc_ral_reg32 prio[4];
    rand soc_ral_reg32 vec_id;
    rand soc_ral_reg32 vec_iprio;
    rand soc_ral_reg32 active;
    rand soc_ral_reg32 running_prio;

    function new(string name = "soc_vic_ral_block");
        super.new(name, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        default_map = create_map("vic_map", 0, 4, UVM_LITTLE_ENDIAN);

        intr_raw = soc_ral_reg32::type_id::create("intr_raw");
        intr_raw.configure_field(32, "RO", 32'h0, 1'b1, 1'b1);
        intr_raw.configure(this, null, "");
        intr_raw.build();
        uvm_resource_db#(bit)::set({"REG::", intr_raw.get_full_name()}, "NO_REG_HW_RESET_TEST", 1, this);
        default_map.add_reg(intr_raw, 32'h000, "RO");

        intr_enable = soc_ral_reg32::type_id::create("intr_enable");
        intr_enable.configure_field(32, "RW", 32'h0, 1'b0, 1'b1);
        intr_enable.configure(this, null, "");
        intr_enable.build();
        // Bit-bashing intr_enable can unmask live peripheral IRQs; test explicitly in access-policy seq
        uvm_resource_db#(bit)::set({"REG::", intr_enable.get_full_name()}, "NO_REG_BIT_BASH_TEST", 1, this);
        default_map.add_reg(intr_enable, 32'h004, "RW");

        intr_masked = soc_ral_reg32::type_id::create("intr_masked");
        intr_masked.configure_field(32, "RO", 32'h0, 1'b1, 1'b1);
        intr_masked.configure(this, null, "");
        intr_masked.build();
        default_map.add_reg(intr_masked, 32'h008, "RO");

        irq_type = soc_ral_reg32::type_id::create("irq_type");
        irq_type.configure_field(32, "RW", 32'h0, 1'b0, 1'b1);
        irq_type.configure(this, null, "");
        irq_type.build();
        default_map.add_reg(irq_type, 32'h014, "RW");

        polarity = soc_ral_reg32::type_id::create("polarity");
        polarity.configure_field(32, "RW", 32'h0, 1'b0, 1'b1);
        polarity.configure(this, null, "");
        polarity.build();
        default_map.add_reg(polarity, 32'h018, "RW");

        for (int i = 0; i < 4; i++) begin
            prio[i] = soc_ral_reg32::type_id::create($sformatf("prio_%0d", i));
            prio[i].configure_field(4, "RW", 32'h0, 1'b0, 1'b1);
            prio[i].configure(this, null, "");
            prio[i].build();
            default_map.add_reg(prio[i], 32'h100 + (i * 4), "RW");
        end

        vec_id = soc_ral_reg32::type_id::create("vec_id");
        vec_id.configure_field(8, "RO", 32'hFF, 1'b1, 1'b1);
        vec_id.configure(this, null, "");
        vec_id.build();
        default_map.add_reg(vec_id, 32'h200, "RO");

        vec_iprio = soc_ral_reg32::type_id::create("vec_iprio");
        vec_iprio.configure_field(4, "RO", 32'h0, 1'b1, 1'b1);
        vec_iprio.configure(this, null, "");
        vec_iprio.build();
        default_map.add_reg(vec_iprio, 32'h204, "RO");

        active = soc_ral_reg32::type_id::create("active");
        active.configure_field(32, "RO", 32'h0, 1'b1, 1'b1);
        active.configure(this, null, "");
        active.build();
        default_map.add_reg(active, 32'h20C, "RO");

        running_prio = soc_ral_reg32::type_id::create("running_prio");
        running_prio.configure_field(4, "RO", 32'h0, 1'b1, 1'b1);
        running_prio.configure(this, null, "");
        running_prio.build();
        default_map.add_reg(running_prio, 32'h210, "RO");
    endfunction
endclass

// -----------------------------------------------------------------------------
// QSPI Status Sub-Block (0x4000_5000)
// -----------------------------------------------------------------------------
class soc_qspi_ral_block extends uvm_reg_block;
    `uvm_object_utils(soc_qspi_ral_block)
    rand soc_ral_reg32 version;
    rand soc_ral_reg32 status;
    rand soc_ral_reg32 last_error;
    rand soc_ral_reg32 control;

    function new(string name = "soc_qspi_ral_block");
        super.new(name, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        default_map = create_map("qspi_map", 0, 4, UVM_LITTLE_ENDIAN);

        version = soc_ral_reg32::type_id::create("version");
        version.configure_field(32, "RO", 32'h5153_5001, 1'b0, 1'b1);
        version.configure(this, null, "");
        version.build();
        default_map.add_reg(version, 32'h000, "RO");

        status = soc_ral_reg32::type_id::create("status");
        status.configure_field(2, "RO", 32'h0, 1'b1, 1'b1);
        status.configure(this, null, "");
        status.build();
        uvm_resource_db#(bit)::set({"REG::", status.get_full_name()}, "NO_REG_HW_RESET_TEST", 1, this);
        default_map.add_reg(status, 32'h004, "RO");

        last_error = soc_ral_reg32::type_id::create("last_error");
        last_error.configure_field(32, "RO", 32'h0, 1'b1, 1'b1);
        last_error.configure(this, null, "");
        last_error.build();
        default_map.add_reg(last_error, 32'h008, "RO");

        control = soc_ral_reg32::type_id::create("control");
        control.configure_field(1, "WO", 32'h0, 1'b0, 1'b1);
        control.configure(this, null, "");
        control.build();
        default_map.add_reg(control, 32'h00C, "WO");
    endfunction
endclass

// -----------------------------------------------------------------------------
// Watchdog Sub-Block (0x4000_7000)
// -----------------------------------------------------------------------------
class soc_wdt_ral_block extends uvm_reg_block;
    `uvm_object_utils(soc_wdt_ral_block)
    rand soc_ral_reg32 ctrl;
    rand soc_ral_reg32 load;
    rand soc_ral_reg32 val;
    rand soc_ral_reg32 status;

    function new(string name = "soc_wdt_ral_block");
        super.new(name, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        default_map = create_map("wdt_map", 0, 4, UVM_LITTLE_ENDIAN);

        ctrl = soc_ral_reg32::type_id::create("ctrl");
        ctrl.configure_field(2, "RW", 32'h0, 1'b0, 1'b1);
        ctrl.configure(this, null, "");
        ctrl.build();
        // Bit 0 arms watchdog reset; bit 1 permanently locks WDT until reset
        uvm_resource_db#(bit)::set({"REG::", ctrl.get_full_name()}, "NO_REG_BIT_BASH_TEST", 1, this);
        default_map.add_reg(ctrl, 32'h000, "RW");

        load = soc_ral_reg32::type_id::create("load");
        load.configure_field(32, "RW", 32'hFFFF_FFFF, 1'b0, 1'b1);
        load.configure(this, null, "");
        load.build();
        default_map.add_reg(load, 32'h004, "RW");

        val = soc_ral_reg32::type_id::create("val");
        val.configure_field(32, "RO", 32'h0, 1'b1, 1'b1);
        val.configure(this, null, "");
        val.build();
        default_map.add_reg(val, 32'h008, "RO");

        status = soc_ral_reg32::type_id::create("status");
        status.configure_field(1, "W1C", 32'h0, 1'b1, 1'b1);
        status.configure(this, null, "");
        status.build();
        default_map.add_reg(status, 32'h010, "RW");
    endfunction
endclass

// -----------------------------------------------------------------------------
// Boot Status Sub-Block (0x4000_8000)
// -----------------------------------------------------------------------------
class soc_boot_status_ral_block extends uvm_reg_block;
    `uvm_object_utils(soc_boot_status_ral_block)
    rand soc_ral_reg32 boot_stage;
    rand soc_ral_reg32 failure;
    rand soc_ral_reg32 reset_cause;

    function new(string name = "soc_boot_status_ral_block");
        super.new(name, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        default_map = create_map("boot_status_map", 0, 4, UVM_LITTLE_ENDIAN);

        boot_stage = soc_ral_reg32::type_id::create("boot_stage");
        boot_stage.configure_field(8, "RW", 32'h0, 1'b0, 1'b1);
        boot_stage.configure(this, null, "");
        boot_stage.build();
        default_map.add_reg(boot_stage, 32'h000, "RW");

        failure = soc_ral_reg32::type_id::create("failure");
        failure.configure_field(32, "RW", 32'h0, 1'b0, 1'b1);
        failure.configure(this, null, "");
        failure.build();
        default_map.add_reg(failure, 32'h004, "RW");

        reset_cause = soc_ral_reg32::type_id::create("reset_cause");
        reset_cause.configure_field(2, "W1C", 32'h1, 1'b1, 1'b1);
        reset_cause.configure(this, null, "");
        reset_cause.build();
        default_map.add_reg(reset_cause, 32'h008, "RW");
    endfunction
endclass

// -----------------------------------------------------------------------------
// Top-Level SoC RAL Block (APB Base = 0x4000_0000)
// -----------------------------------------------------------------------------
class soc_ral_block extends uvm_reg_block;
    `uvm_object_utils(soc_ral_block)

    rand soc_timer_ral_block       timer;
    rand soc_gpio_ral_block        gpio;
    rand soc_dma_ral_block         dma;
    rand soc_vic_ral_block         vic;
    rand soc_qspi_ral_block        qspi;
    rand soc_wdt_ral_block         wdt;
    rand soc_boot_status_ral_block boot_status;

    function new(string name = "soc_ral_block");
        super.new(name, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
        default_map = create_map("apb_map", `SOC_APB_BASE, 4, UVM_LITTLE_ENDIAN);

        timer = soc_timer_ral_block::type_id::create("timer");
        timer.configure(this);
        timer.build();
        default_map.add_submap(timer.default_map, `SOC_APB_TIMER_OFFSET);

        gpio = soc_gpio_ral_block::type_id::create("gpio");
        gpio.configure(this);
        gpio.build();
        default_map.add_submap(gpio.default_map, `SOC_APB_GPIO_OFFSET);

        dma = soc_dma_ral_block::type_id::create("dma");
        dma.configure(this);
        dma.build();
        default_map.add_submap(dma.default_map, `SOC_APB_DMA_OFFSET);

        vic = soc_vic_ral_block::type_id::create("vic");
        vic.configure(this);
        vic.build();
        default_map.add_submap(vic.default_map, `SOC_APB_PIC_OFFSET);

        qspi = soc_qspi_ral_block::type_id::create("qspi");
        qspi.configure(this);
        qspi.build();
        default_map.add_submap(qspi.default_map, `SOC_APB_QSPI_OFFSET);

        wdt = soc_wdt_ral_block::type_id::create("wdt");
        wdt.configure(this);
        wdt.build();
        default_map.add_submap(wdt.default_map, `SOC_APB_WDT_OFFSET);

        boot_status = soc_boot_status_ral_block::type_id::create("boot_status");
        boot_status.configure(this);
        boot_status.build();
        default_map.add_submap(boot_status.default_map, `SOC_APB_BOOT_STATUS_OFFSET);

        lock_model();
    endfunction
endclass

`endif
