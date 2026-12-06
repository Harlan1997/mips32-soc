// =============================================================================
// File Name: ddr4_dfi_jedec_checker.sv
// Description:
//   DFI 4.0 + JEDEC DDR4 command legality and timing checker (WP3 / WP6).
//   Verifies:
//     1. No DDR4 commands issued before dfi_init_complete
//     2. DFI ctrlupd_req and phyupd_ack mutual exclusion & no cmd during phyupd
//     3. Bank state legality (no RD/WR to closed bank, no ACT to open bank,
//        no REF while any bank is open)
//     4. JEDEC timing minimums:
//        - tRCD (ACT->RD/WR), tRP (PRE->ACT/REF), tRAS (ACT->PRE),
//        - tRC (ACT->ACT same bank), tWR (WR->PRE), tRTP (RD->PRE),
//        - tWTR_S/L (WR->RD), tRRD_S/L (ACT->ACT), tFAW (4-ACT window),
//        - tRFC (REF->next cmd), and optional tREFI refresh non-starvation
// =============================================================================

module ddr4_dfi_jedec_checker #(
    parameter integer T_RCD      = 2,
    parameter integer T_RP       = 2,
    parameter integer T_RAS      = 4,
    parameter integer T_RC       = 6,   // T_RAS + T_RP
    parameter integer T_RFC      = 4,
    parameter integer T_WR       = 2,
    parameter integer T_RTP      = 1,
    parameter integer T_RRD_S    = 1,
    parameter integer T_RRD_L    = 2,
    parameter integer T_WTR_S    = 1,
    parameter integer T_WTR_L    = 2,
    parameter integer T_FAW      = 4,
    parameter integer T_REFI_MAX = 0    // >0 enables refresh starvation check
) (
    input wire        clk,
    input wire        rst_n,
    input wire [16:0] dfi_address,
    input wire [1:0]  dfi_bank,
    input wire        dfi_bg,
    input wire        dfi_act_n,
    input wire        dfi_ras_n,
    input wire        dfi_cas_n,
    input wire        dfi_we_n,
    input wire        dfi_cs_n,
    input wire        dfi_wrdata_en,
    input wire        dfi_rddata_en,
    input wire        dfi_init_start,
    input wire        dfi_init_complete,
    input wire        dfi_ctrlupd_req,
    input wire        dfi_phyupd_req,
    input wire        dfi_phyupd_ack,
    output integer    violation_count,
    output integer    cmd_act_count,
    output integer    cmd_rd_count,
    output integer    cmd_wr_count,
    output integer    cmd_pre_count,
    output integer    cmd_ref_count
);

    wire [2:0] bank_idx = {dfi_bg, dfi_bank};
    wire cmd_valid = !dfi_cs_n;
    wire is_act = cmd_valid && !dfi_act_n;
    wire is_rd  = cmd_valid &&  dfi_act_n &&  dfi_ras_n && !dfi_cas_n &&  dfi_we_n;
    wire is_wr  = cmd_valid &&  dfi_act_n &&  dfi_ras_n && !dfi_cas_n && !dfi_we_n;
    wire is_pre = cmd_valid &&  dfi_act_n && !dfi_ras_n &&  dfi_cas_n && !dfi_we_n;
    wire is_ref = cmd_valid &&  dfi_act_n && !dfi_ras_n && !dfi_cas_n &&  dfi_we_n;

    reg        bank_open [0:7];
    integer    cyc;
    integer    last_act_cyc [0:7];
    integer    last_pre_cyc [0:7];
    integer    last_wr_cyc  [0:7];
    integer    last_rd_cyc  [0:7];
    integer    last_bg_act_cyc [0:1];
    integer    last_any_act_cyc;
    integer    last_bg_wr_cyc  [0:1];
    integer    last_any_wr_cyc;
    integer    faw_hist [0:3];
    integer    last_ref_cyc;
    integer    cyc_since_ref;
    reg        init_seen_complete;
    integer    b;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cyc                <= 0;
            last_ref_cyc       <= -1000;
            cyc_since_ref      <= 0;
            last_any_act_cyc   <= -1000;
            last_any_wr_cyc    <= -1000;
            init_seen_complete <= 1'b0;
            violation_count    <= 0;
            cmd_act_count      <= 0;
            cmd_rd_count       <= 0;
            cmd_wr_count       <= 0;
            cmd_pre_count      <= 0;
            cmd_ref_count      <= 0;
            for (b = 0; b < 8; b = b + 1) begin
                bank_open[b]    <= 1'b0;
                last_act_cyc[b] <= -1000;
                last_pre_cyc[b] <= -1000;
                last_wr_cyc[b]  <= -1000;
                last_rd_cyc[b]  <= -1000;
            end
            for (b = 0; b < 2; b = b + 1) begin
                last_bg_act_cyc[b] <= -1000;
                last_bg_wr_cyc[b]  <= -1000;
            end
            for (b = 0; b < 4; b = b + 1) begin
                faw_hist[b] <= -1000;
            end
        end else begin
            cyc <= cyc + 1;
            if (dfi_init_complete)
                init_seen_complete <= 1'b1;

            // Optional refresh non-starvation check once init completes
            if (init_seen_complete) begin
                if (is_ref) begin
                    cyc_since_ref <= 0;
                end else begin
                    cyc_since_ref <= cyc_since_ref + 1;
                    if ((T_REFI_MAX > 0) && (cyc_since_ref > T_REFI_MAX)) begin
                        $display("DFI_JEDEC_ERROR cyc=%0d: refresh starvation (%0d > T_REFI_MAX=%0d)",
                                 cyc, cyc_since_ref, T_REFI_MAX);
                        violation_count <= violation_count + 1;
                        cyc_since_ref   <= 0;
                    end
                end
            end

            // DFI rule 1: No DDR4 commands before dfi_init_complete
            if (cmd_valid && !init_seen_complete) begin
                $display("DFI_JEDEC_ERROR cyc=%0d: DDR4 command issued before dfi_init_complete", cyc);
                violation_count <= violation_count + 1;
            end

            // DFI rule 2: ctrlupd_req and phyupd_ack mutually exclusive
            if (dfi_ctrlupd_req && dfi_phyupd_ack) begin
                $display("DFI_JEDEC_ERROR cyc=%0d: dfi_ctrlupd_req and dfi_phyupd_ack asserted simultaneously", cyc);
                violation_count <= violation_count + 1;
            end

            // DFI rule 3: No commands while phyupd_ack is asserted
            if (cmd_valid && dfi_phyupd_ack) begin
                $display("DFI_JEDEC_ERROR cyc=%0d: DDR4 command issued during dfi_phyupd_ack", cyc);
                violation_count <= violation_count + 1;
            end

            // JEDEC tRFC check on any command after REF
            if (cmd_valid && ((cyc - last_ref_cyc) < T_RFC)) begin
                $display("DFI_JEDEC_ERROR cyc=%0d: tRFC violated (%0d < %0d)", cyc, cyc - last_ref_cyc, T_RFC);
                violation_count <= violation_count + 1;
            end

            if (is_act) begin
                cmd_act_count <= cmd_act_count + 1;
                if (bank_open[bank_idx]) begin
                    $display("DFI_JEDEC_ERROR cyc=%0d: ACT to already-open bank %0d", cyc, bank_idx);
                    violation_count <= violation_count + 1;
                end
                if ((cyc - last_pre_cyc[bank_idx]) < T_RP) begin
                    $display("DFI_JEDEC_ERROR cyc=%0d: tRP violated on bank %0d (%0d < %0d)",
                             cyc, bank_idx, cyc - last_pre_cyc[bank_idx], T_RP);
                    violation_count <= violation_count + 1;
                end
                if ((cyc - last_act_cyc[bank_idx]) < T_RC) begin
                    $display("DFI_JEDEC_ERROR cyc=%0d: tRC violated on bank %0d (%0d < %0d)",
                             cyc, bank_idx, cyc - last_act_cyc[bank_idx], T_RC);
                    violation_count <= violation_count + 1;
                end
                if ((cyc - last_any_act_cyc) < T_RRD_S) begin
                    $display("DFI_JEDEC_ERROR cyc=%0d: tRRD_S violated (%0d < %0d)",
                             cyc, cyc - last_any_act_cyc, T_RRD_S);
                    violation_count <= violation_count + 1;
                end
                if ((cyc - last_bg_act_cyc[dfi_bg]) < T_RRD_L) begin
                    $display("DFI_JEDEC_ERROR cyc=%0d: tRRD_L violated on bg=%0d (%0d < %0d)",
                             cyc, dfi_bg, cyc - last_bg_act_cyc[dfi_bg], T_RRD_L);
                    violation_count <= violation_count + 1;
                end
                if ((cyc - faw_hist[3]) < T_FAW) begin
                    $display("DFI_JEDEC_ERROR cyc=%0d: tFAW violated (%0d < %0d)",
                             cyc, cyc - faw_hist[3], T_FAW);
                    violation_count <= violation_count + 1;
                end
                bank_open[bank_idx]      <= 1'b1;
                last_act_cyc[bank_idx]   <= cyc;
                last_any_act_cyc         <= cyc;
                last_bg_act_cyc[dfi_bg]  <= cyc;
                faw_hist[3]              <= faw_hist[2];
                faw_hist[2]              <= faw_hist[1];
                faw_hist[1]              <= faw_hist[0];
                faw_hist[0]              <= cyc;
            end else if (is_rd) begin
                cmd_rd_count <= cmd_rd_count + 1;
                if (!bank_open[bank_idx]) begin
                    $display("DFI_JEDEC_ERROR cyc=%0d: READ to closed bank %0d", cyc, bank_idx);
                    violation_count <= violation_count + 1;
                end
                if ((cyc - last_act_cyc[bank_idx]) < T_RCD) begin
                    $display("DFI_JEDEC_ERROR cyc=%0d: tRCD violated on READ bank %0d (%0d < %0d)",
                             cyc, bank_idx, cyc - last_act_cyc[bank_idx], T_RCD);
                    violation_count <= violation_count + 1;
                end
                if ((cyc - last_any_wr_cyc) < T_WTR_S) begin
                    $display("DFI_JEDEC_ERROR cyc=%0d: tWTR_S violated (%0d < %0d)",
                             cyc, cyc - last_any_wr_cyc, T_WTR_S);
                    violation_count <= violation_count + 1;
                end
                if ((cyc - last_bg_wr_cyc[dfi_bg]) < T_WTR_L) begin
                    $display("DFI_JEDEC_ERROR cyc=%0d: tWTR_L violated on bg=%0d (%0d < %0d)",
                             cyc, dfi_bg, cyc - last_bg_wr_cyc[dfi_bg], T_WTR_L);
                    violation_count <= violation_count + 1;
                end
                if (!dfi_rddata_en) begin
                    $display("DFI_JEDEC_ERROR cyc=%0d: READ issued without dfi_rddata_en", cyc);
                    violation_count <= violation_count + 1;
                end
                last_rd_cyc[bank_idx] <= cyc;
            end else if (is_wr) begin
                cmd_wr_count <= cmd_wr_count + 1;
                if (!bank_open[bank_idx]) begin
                    $display("DFI_JEDEC_ERROR cyc=%0d: WRITE to closed bank %0d", cyc, bank_idx);
                    violation_count <= violation_count + 1;
                end
                if ((cyc - last_act_cyc[bank_idx]) < T_RCD) begin
                    $display("DFI_JEDEC_ERROR cyc=%0d: tRCD violated on WRITE bank %0d (%0d < %0d)",
                             cyc, bank_idx, cyc - last_act_cyc[bank_idx], T_RCD);
                    violation_count <= violation_count + 1;
                end
                if (!dfi_wrdata_en) begin
                    $display("DFI_JEDEC_ERROR cyc=%0d: WRITE issued without dfi_wrdata_en", cyc);
                    violation_count <= violation_count + 1;
                end
                last_wr_cyc[bank_idx]   <= cyc;
                last_any_wr_cyc         <= cyc;
                last_bg_wr_cyc[dfi_bg]  <= cyc;
            end else if (is_pre) begin
                cmd_pre_count <= cmd_pre_count + 1;
                if (dfi_address[10]) begin
                    // JEDEC PREA (Precharge All Banks): check tRAS/tWR/tRTP on every open bank
                    for (b = 0; b < 8; b = b + 1) begin
                        if (bank_open[b]) begin
                            if ((cyc - last_act_cyc[b]) < T_RAS) begin
                                $display("DFI_JEDEC_ERROR cyc=%0d: tRAS violated on PREA bank %0d (%0d < %0d)",
                                         cyc, b, cyc - last_act_cyc[b], T_RAS);
                                violation_count <= violation_count + 1;
                            end
                            if ((cyc - last_wr_cyc[b]) < T_WR) begin
                                $display("DFI_JEDEC_ERROR cyc=%0d: tWR violated on PREA bank %0d (%0d < %0d)",
                                         cyc, b, cyc - last_wr_cyc[b], T_WR);
                                violation_count <= violation_count + 1;
                            end
                            if ((cyc - last_rd_cyc[b]) < T_RTP) begin
                                $display("DFI_JEDEC_ERROR cyc=%0d: tRTP violated on PREA bank %0d (%0d < %0d)",
                                         cyc, b, cyc - last_rd_cyc[b], T_RTP);
                                violation_count <= violation_count + 1;
                            end
                        end
                        bank_open[b]    <= 1'b0;
                        last_pre_cyc[b] <= cyc;
                    end
                end else begin
                    if (bank_open[bank_idx]) begin
                        if ((cyc - last_act_cyc[bank_idx]) < T_RAS) begin
                            $display("DFI_JEDEC_ERROR cyc=%0d: tRAS violated on PRE bank %0d (%0d < %0d)",
                                     cyc, bank_idx, cyc - last_act_cyc[bank_idx], T_RAS);
                            violation_count <= violation_count + 1;
                        end
                        if ((cyc - last_wr_cyc[bank_idx]) < T_WR) begin
                            $display("DFI_JEDEC_ERROR cyc=%0d: tWR violated on PRE bank %0d (%0d < %0d)",
                                     cyc, bank_idx, cyc - last_wr_cyc[bank_idx], T_WR);
                            violation_count <= violation_count + 1;
                        end
                        if ((cyc - last_rd_cyc[bank_idx]) < T_RTP) begin
                            $display("DFI_JEDEC_ERROR cyc=%0d: tRTP violated on PRE bank %0d (%0d < %0d)",
                                     cyc, bank_idx, cyc - last_rd_cyc[bank_idx], T_RTP);
                            violation_count <= violation_count + 1;
                        end
                    end
                    bank_open[bank_idx]    <= 1'b0;
                    last_pre_cyc[bank_idx] <= cyc;
                end
            end else if (is_ref) begin
                cmd_ref_count <= cmd_ref_count + 1;
                for (b = 0; b < 8; b = b + 1) begin
                    if (bank_open[b]) begin
                        $display("DFI_JEDEC_ERROR cyc=%0d: REF issued while bank %0d is still open", cyc, b);
                        violation_count <= violation_count + 1;
                    end
                    if ((cyc - last_pre_cyc[b]) < T_RP) begin
                        $display("DFI_JEDEC_ERROR cyc=%0d: tRP violated before REF on bank %0d (%0d < %0d)",
                                 cyc, b, cyc - last_pre_cyc[b], T_RP);
                        violation_count <= violation_count + 1;
                    end
                end
                last_ref_cyc <= cyc;
            end
        end
    end

endmodule
