`timescale 1ns/1ps
module tb_axi2apb_bridge;
  reg clk=0; always #5 clk=~clk; reg rst_n=0;
  reg [3:0] awid=4'h3; reg [31:0] awaddr=32'h40009014; reg [7:0] awlen=0; reg [2:0] awsize=2; reg [1:0] awburst=1,awlock=0; reg [3:0] awcache=0; reg [2:0] awprot=0; reg awvalid=0;
  reg [31:0] wdata=32'h1; reg [3:0] wstrb=4'hf; reg wlast=1; reg wvalid=0; reg bready=0;
  reg [3:0] arid=0; reg [31:0] araddr=0; reg [7:0] arlen=0; reg [2:0] arsize=2; reg [1:0] arburst=1,arlock=0; reg [3:0] arcache=0; reg [2:0] arprot=0; reg arvalid=0; reg rready=0;
  wire s_awready,s_wready,s_bvalid,s_arready,s_rvalid,s_rlast; wire [3:0] s_bid,s_rid; wire [1:0] s_bresp,s_rresp; wire [31:0] s_rdata; reg pready=0; reg [31:0] prdata=0; reg pslverr=0; wire [31:0] paddr,pwdata; wire psel,penable,pwrite; wire [3:0] pstrb;
  wire [3:0] s_awid=awid; wire [31:0] s_awaddr=awaddr; wire [7:0] s_awlen=awlen; wire [2:0] s_awsize=awsize; wire [1:0] s_awburst=awburst,s_awlock=awlock; wire [3:0] s_awcache=awcache; wire [2:0] s_awprot=awprot; wire s_awvalid=awvalid;
  wire [31:0] s_wdata=wdata; wire [3:0] s_wstrb=wstrb; wire s_wlast=wlast,s_wvalid=wvalid,s_bready=bready;
  wire [3:0] s_arid=arid; wire [31:0] s_araddr=araddr; wire [7:0] s_arlen=arlen; wire [2:0] s_arsize=arsize; wire [1:0] s_arburst=arburst,s_arlock=arlock; wire [3:0] s_arcache=arcache; wire [2:0] s_arprot=arprot; wire s_arvalid=arvalid,s_rready=rready;
  integer errors=0, setup_count=0, enable_count=0;
  integer wait_cycles=0, apb_cnt=0;
  reg inject_err=0, phase2=0;
  axi2apb_bridge dut(.*);
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      pready <= 1'b0; prdata <= 32'd0; pslverr <= 1'b0; apb_cnt <= 0;
    end else begin
      if (psel && !penable) begin
        setup_count = setup_count + 1;
        apb_cnt <= 0;
        pready <= 1'b0;
        pslverr <= 1'b0;
        if (!phase2 && (!pwrite || paddr !== awaddr || pwdata !== wdata)) errors = errors + 1;
      end else if (psel && penable) begin
        if (apb_cnt >= wait_cycles) begin
          enable_count = enable_count + 1;
          pready <= 1'b1;
          pslverr <= inject_err;
          if (!pwrite) prdata <= paddr ^ 32'h5A5A_A5A5;
        end else begin
          pready <= 1'b0;
          apb_cnt <= apb_cnt + 1;
        end
        if (!phase2 && (!pwrite || paddr !== awaddr || pwdata !== wdata)) errors = errors + 1;
      end else begin
        pready <= 1'b0; pslverr <= 1'b0; apb_cnt <= 0;
      end
    end
  end

  task automatic do_write(input [3:0] id, input [31:0] addr, input [31:0] data, input [3:0] strb,
                          input aw_first, input simul, input integer waits, input err, input integer bdelay);
    integer g;
    begin
      wait_cycles = waits; inject_err = err;
      @(negedge clk);
      awid = id; awaddr = addr; wdata = data; wstrb = strb; wlast = 1'b1;
      bready = (bdelay == 0);
      if (simul) begin
        awvalid = 1'b1; wvalid = 1'b1;
        while (!s_awready || !s_wready) @(posedge clk);
        @(negedge clk); awvalid = 1'b0; wvalid = 1'b0;
      end else if (aw_first) begin
        awvalid = 1'b1;
        @(posedge clk); while (!s_awready) @(posedge clk);
        @(negedge clk); awvalid = 1'b0;
        repeat(2) @(posedge clk);
        @(negedge clk); wvalid = 1'b1;
        @(posedge clk); while (!s_wready) @(posedge clk);
        @(negedge clk); wvalid = 1'b0;
      end else begin
        wvalid = 1'b1;
        @(posedge clk); while (!s_wready) @(posedge clk);
        @(negedge clk); wvalid = 1'b0;
        repeat(2) @(posedge clk);
        @(negedge clk); awvalid = 1'b1;
        @(posedge clk); while (!s_awready) @(posedge clk);
        @(negedge clk); awvalid = 1'b0;
      end
      g = 0; while (!s_bvalid && g < 100) begin @(posedge clk); g = g + 1; end
      if (!s_bvalid || s_bid !== id || s_bresp !== (err ? 2'b10 : 2'b00)) errors = errors + 1;
      if (bdelay > 0) begin
        repeat(bdelay) @(posedge clk);
        @(negedge clk); bready = 1'b1; @(posedge clk);
      end
      @(negedge clk); bready = 1'b1;
    end
  endtask

  task automatic do_read(input [3:0] id, input [31:0] addr, input [7:0] len, input [1:0] burst,
                         input integer waits, input err, input integer rdelay);
    integer beat, g;
    begin
      wait_cycles = waits; inject_err = err;
      @(negedge clk);
      arid = id; araddr = addr; arlen = len; arburst = burst; rready = (rdelay == 0);
      arvalid = 1'b1;
      @(posedge clk); while (!s_arready) @(posedge clk);
      @(negedge clk); arvalid = 1'b0;
      for (beat = 0; beat <= len; beat = beat + 1) begin
        g = 0; while (!s_rvalid && g < 100) begin @(posedge clk); g = g + 1; end
        if (!s_rvalid || s_rid !== id) errors = errors + 1;
        if (s_rlast !== (beat == len)) errors = errors + 1;
        if (s_rresp !== (err ? 2'b10 : 2'b00)) errors = errors + 1;
        if (rdelay > 0 && !s_rready) begin
          repeat(rdelay) @(posedge clk);
          @(negedge clk); rready = 1'b1; @(posedge clk);
          @(negedge clk); if (beat < len) rready = 1'b0;
        end else @(posedge clk);
      end
      @(negedge clk); rready = 1'b1;
    end
  endtask

  initial begin
    repeat(2) @(posedge clk); rst_n=1;
    // Phase 1: preserve exact write timing contract
    @(negedge clk); awvalid=1; wvalid=1; bready=1;
    @(posedge clk); while(!s_awready || !s_wready) @(posedge clk);
    @(negedge clk); awvalid=0; wvalid=0;
    repeat(5) @(posedge clk);
    if(setup_count!=1 || enable_count<1 || s_bresp!==0) errors=errors+1;

    // Phase 2: exhaustive AW/W orderings, bursts, wait states, errors, backpressure, resets
    phase2 = 1'b1;
    do_write(4'h5, 32'hAAAA_AAA0, 32'hFFFF_FFFF, 4'hF, 1'b1, 1'b0, 3, 1'b0, 2);
    do_write(4'hA, 32'h5555_5554, 32'h0000_0000, 4'h5, 1'b0, 1'b0, 2, 1'b1, 2);
    do_write(4'hF, 32'hFFFF_FFFC, 32'hAAAA_5555, 4'hA, 1'b1, 1'b1, 1, 1'b0, 0);
    do_read(4'h0, 32'h0000_0000, 8'd0, 2'b01, 2, 1'b0, 2);
    do_read(4'h5, 32'hAAAA_AA00, 8'd3, 2'b01, 1, 1'b0, 1);
    do_read(4'hA, 32'h5555_5500, 8'd3, 2'b00, 0, 1'b1, 0);
    do_read(4'hF, 32'hFFFF_FFE0, 8'd2, 2'b10, 1, 1'b0, 0);

    // Concurrent AW + AR to test priority and state hold under stall
    wait_cycles = 2;
    @(negedge clk);
    awvalid=1; wvalid=1; arvalid=1; awaddr=32'h4000_0010; wdata=32'h1234_5678; araddr=32'h4000_0020; arlen=0;
    bready=1; rready=1;
    @(posedge clk); while(!s_awready || !s_wready) @(posedge clk);
    @(negedge clk); awvalid=0; wvalid=0;
    while(!s_arready) @(posedge clk);
    @(negedge clk); arvalid=0;
    repeat(10) @(posedge clk);

    // Mid-state reset sweeps
    wait_cycles = 5;
    @(negedge clk); awvalid=1; wvalid=0; awaddr=32'h4000_0100; @(posedge clk); @(posedge clk);
    @(negedge clk); rst_n=0; @(posedge clk); @(negedge clk); rst_n=1; awvalid=0;
    @(negedge clk); awvalid=1; wvalid=1; @(posedge clk); @(posedge clk); @(posedge clk);
    @(negedge clk); rst_n=0; @(posedge clk); @(negedge clk); rst_n=1; awvalid=0; wvalid=0;
    @(negedge clk); arvalid=1; arlen=3; @(posedge clk); @(posedge clk);
    @(negedge clk); rst_n=0; @(posedge clk); @(negedge clk); rst_n=1; arvalid=0;
    do_write(4'h1, 32'h4000_0200, 32'hCAFE_BABE, 4'hF, 1'b1, 1'b1, 0, 1'b0, 0);

    // Extra backpressure: keep wvalid=1 while s_wready=0 (W accepted first, waiting on AW), awvalid=1 while busy
    wait_cycles = 1;
    @(negedge clk); wvalid = 1'b1; wdata = 32'h1234_5678; wstrb = 4'hF; wlast = 1'b1; bready = 1'b1;
    @(posedge clk); // W latched; keep wvalid=1 for extra cycles while !s_wready
    repeat(2) @(posedge clk);
    @(negedge clk); wvalid = 1'b0; awvalid = 1'b1; awaddr = 32'h4000_0300;
    @(posedge clk); while (!s_awready) @(posedge clk);
    @(negedge clk); awvalid = 1'b0;
    while (!s_bvalid) @(posedge clk); @(posedge clk);

    if(errors==0) $display("REGRESSION_TEST_SUCCESS axi2apb_write_timing"); else $display("REGRESSION_TEST_FAILED axi2apb_write_timing errors=%0d setup=%0d enable=%0d",errors,setup_count,enable_count);
    $finish;
  end
endmodule
