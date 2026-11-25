`timescale 1ns/1ps
module tb_ecc_secded_32;
    reg [31:0] data_in; reg [38:0] code_in;
    wire [38:0] code_out; wire [31:0] data_out;
    wire corr, uncorr; integer errors;
    ecc_secded_32 dut(.data_in(data_in), .code_in(code_in), .code_out(code_out), .data_out(data_out), .correctable_error(corr), .uncorrectable_error(uncorr));
    task check; input condition; input [127:0] name; begin if (!condition) begin $display("FAIL %0s", name); errors=errors+1; end else $display("PASS %0s", name); end endtask
    integer p, b0, b1;
    reg [31:0] pats [0:4];
    initial begin
        errors=0;
        pats[0] = 32'h0000_0000;
        pats[1] = 32'hFFFF_FFFF;
        pats[2] = 32'hAAAA_AAAA;
        pats[3] = 32'h5555_5555;
        pats[4] = 32'hA5C3_19E7;
        for (p = 0; p < 5; p = p + 1) begin
            data_in = pats[p]; #1; code_in = code_out; #1;
            check(data_out == data_in && !corr && !uncorr, "clean");
            for (b0 = 0; b0 < 39; b0 = b0 + 1) begin
                code_in = code_out ^ (39'd1 << b0); #1;
                check(data_out == data_in && corr && !uncorr, "single bit correction");
            end
            // Double-bit (even parity, nonzero syndrome)
            code_in = code_out ^ 39'h3; #1; check(uncorr && !corr, "double bit detection 0^1");
            code_in = code_out ^ (39'd1 << 1) ^ (39'd1 << 15); #1;
            check(uncorr && !corr, "double bit detection data");
            // 3-bit error: odd parity, syndrome <= 38 (1^2^4 = 7)
            code_in = code_out ^ (39'd1 << 1) ^ (39'd1 << 2) ^ (39'd1 << 4); #1;
            check(corr && !uncorr, "triple bit syndrome<=38");
            // 3-bit error: odd parity, syndrome > 38 (38^31^2 = 59)
            code_in = code_out ^ (39'd1 << 38) ^ (39'd1 << 31) ^ (39'd1 << 2); #1;
            check(corr && !uncorr, "triple bit syndrome>38");
        end
        if (errors==0) $display("REGRESSION_TEST_SUCCESS ecc_secded_32"); else $display("REGRESSION_TEST_FAILED ecc_secded_32 errors=%0d", errors); $finish;
    end
endmodule
