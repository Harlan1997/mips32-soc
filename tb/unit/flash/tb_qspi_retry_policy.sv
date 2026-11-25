`timescale 1ns/1ps
module tb_qspi_retry_policy;
 reg clk=0,rst_n=0,start=0,error_valid=0; reg [15:0] error_class=0,error_code=0;
 wire retry_request,terminal_error,busy; wire [1:0] retry_count;
 qspi_retry_policy dut(.clk(clk),.rst_n(rst_n),.start(start),.error_valid(error_valid),.error_class(error_class),.error_code(error_code),.retry_request(retry_request),.terminal_error(terminal_error),.busy(busy),.retry_count(retry_count));
 always #5 clk=~clk;
 task fail; input [127:0] m; begin $display("ERROR: %0s",m);$display("REGRESSION_TEST_FAILED qspi_retry_policy");$finish;end endtask
 initial begin
  repeat(2)@(posedge clk);rst_n=1;
  @(negedge clk);start=1;@(posedge clk);@(negedge clk);start=0;error_class=1;error_code=1;error_valid=1;@(posedge clk);#1;if(!retry_request||retry_count!=1) fail("timeout retry");error_valid=0;
  @(negedge clk);error_valid=1;@(posedge clk);#1;if(!terminal_error||busy)fail("retry exhaustion");error_valid=0;
  @(negedge clk);start=1;@(posedge clk);@(negedge clk);start=0;error_class=3;error_code=2;error_valid=1;@(posedge clk);#1;if(!terminal_error||retry_request)fail("CRC incorrectly retried");
  error_valid=0;
  // Cover class 4 code 1 retryable branch, code != 1 under class 1 & 4, and full 16-bit toggle patterns
  @(negedge clk);start=1;@(posedge clk);@(negedge clk);start=0;error_class=16'h0004;error_code=16'h0001;error_valid=1;@(posedge clk);#1;if(!retry_request||retry_count!=1) fail("class4 retry");
  error_valid=0;@(negedge clk);start=1;@(posedge clk);@(negedge clk);start=0;error_class=16'h0001;error_code=16'h0002;error_valid=1;@(posedge clk);#1;if(!terminal_error||retry_request) fail("class1 bad code");
  error_valid=0;@(negedge clk);start=1;@(posedge clk);@(negedge clk);start=0;error_class=16'h0004;error_code=16'h0002;error_valid=1;@(posedge clk);#1;if(!terminal_error||retry_request) fail("class4 bad code");
  error_valid=0;
  @(negedge clk);error_valid=1;@(posedge clk);#1;error_valid=0;
  @(negedge clk);error_class=16'hFFFF;error_code=16'hFFFF;@(posedge clk);
  @(negedge clk);error_class=16'hAAAA;error_code=16'h5555;@(posedge clk);
  @(negedge clk);error_class=16'h5555;error_code=16'hAAAA;@(posedge clk);
  @(negedge clk);error_class=16'h0000;error_code=16'h0000;@(posedge clk);
  $display("REGRESSION_TEST_SUCCESS qspi_retry_policy");$finish;
 end
endmodule
