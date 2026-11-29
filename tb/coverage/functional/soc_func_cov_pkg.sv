`ifndef SOC_FUNC_COV_PKG_SV
`define SOC_FUNC_COV_PKG_SV

package soc_func_cov_pkg;

    localparam int CLS_ALU_R    = 0;
    localparam int CLS_ALU_I    = 1;
    localparam int CLS_SHIFT    = 2;
    localparam int CLS_LOAD     = 3;
    localparam int CLS_STORE    = 4;
    localparam int CLS_UNALIGN  = 5;
    localparam int CLS_BRANCH   = 6;
    localparam int CLS_BR_LKLY  = 7;
    localparam int CLS_JUMP     = 8;
    localparam int CLS_MDU      = 9;
    localparam int CLS_CP0      = 10;
    localparam int CLS_LL_SC    = 11;
    localparam int CLS_CACHE    = 12;
    localparam int CLS_SPEC2_3  = 13;
    localparam int CLS_FPU      = 14;
    localparam int CLS_SYNC_SYS = 15;

    function automatic int classify_insn(input logic [31:0] insn);
        logic [5:0] op, fn;
        logic [4:0] rt;
        op = insn[31:26];
        fn = insn[5:0];
        rt = insn[20:16];
        case (op)
            6'b000000: begin
                case (fn)
                    6'h00, 6'h02, 6'h03, 6'h04, 6'h06, 6'h07: return CLS_SHIFT;
                    6'h08, 6'h09: return CLS_JUMP;
                    6'h0c, 6'h0d, 6'h0f: return CLS_SYNC_SYS;
                    6'h10, 6'h11, 6'h12, 6'h13,
                    6'h18, 6'h19, 6'h1a, 6'h1b: return CLS_MDU;
                    6'h30, 6'h31, 6'h32, 6'h33, 6'h34, 6'h36: return CLS_SYNC_SYS;
                    default: return CLS_ALU_R;
                endcase
            end
            6'b000001: begin
                if (rt == 5'd2 || rt == 5'd3 || rt == 5'd18 || rt == 5'd19) return CLS_BR_LKLY;
                if (rt >= 5'd8 && rt <= 5'd14) return CLS_SYNC_SYS;
                return CLS_BRANCH;
            end
            6'b000010, 6'b000011: return CLS_JUMP;
            6'b000100, 6'b000101, 6'b000110, 6'b000111: return CLS_BRANCH;
            6'b001000, 6'b001001, 6'b001010, 6'b001011,
            6'b001100, 6'b001101, 6'b001110, 6'b001111: return CLS_ALU_I;
            6'b010000: return CLS_CP0;
            6'b010001, 6'b010011, 6'b110001, 6'b110101, 6'b111001, 6'b111101: return CLS_FPU;
            6'b010100, 6'b010101, 6'b010110, 6'b010111: return CLS_BR_LKLY;
            6'b011100: begin
                if (fn == 6'h00 || fn == 6'h01 || fn == 6'h04 || fn == 6'h05) return CLS_MDU;
                return CLS_SPEC2_3;
            end
            6'b011111: return CLS_SPEC2_3;
            6'b100000, 6'b100001, 6'b100011, 6'b100100, 6'b100101: return CLS_LOAD;
            6'b100010, 6'b100110, 6'b101010, 6'b101110: return CLS_UNALIGN;
            6'b101000, 6'b101001, 6'b101011: return CLS_STORE;
            6'b101111: return CLS_CACHE;
            6'b110000, 6'b111000: return CLS_LL_SC;
            default: return CLS_ALU_I;
        endcase
    endfunction

    function automatic int fpu_val_cls(input logic is_d, input logic [31:0] w, input logic [63:0] dw);
        logic [10:0] exp_d;
        logic [51:0] frac_d;
        logic [7:0]  exp_s;
        logic [22:0] frac_s;
        if (is_d) begin
            exp_d  = dw[62:52];
            frac_d = dw[51:0];
            if (exp_d == 11'h7ff) return (frac_d == 52'd0) ? 3 : 4;
            if (exp_d == 11'd0)   return (frac_d == 52'd0) ? 0 : 1;
            return 2;
        end else begin
            exp_s  = w[30:23];
            frac_s = w[22:0];
            if (exp_s == 8'hff) return (frac_s == 23'd0) ? 3 : 4;
            if (exp_s == 8'd0)  return (frac_s == 23'd0) ? 0 : 1;
            return 2;
        end
    endfunction

    function automatic int fpu_op_cls(input logic [5:0] opc);
        case (opc)
            6'd0, 6'd1: return 0;
            6'd2:       return 1;
            6'd3:       return 2;
            6'd4:       return 3;
            6'd5, 6'd6, 6'd7: return 4;
            6'd8:       return 5;
            6'd9, 6'd10, 6'd11, 6'd12, 6'd13, 6'd14,
            6'd15, 6'd16, 6'd17, 6'd18, 6'd19, 6'd20, 6'd21, 6'd22,
            6'd29, 6'd30, 6'd31, 6'd32, 6'd33, 6'd34, 6'd35, 6'd36,
            6'd37, 6'd38, 6'd39, 6'd40: return 6;
            6'd23, 6'd24: return 7;
            6'd25, 6'd26, 6'd27, 6'd28: return 8;
            default:    return 0;
        endcase
    endfunction

    // =========================================================================
    // 1. CPU ISA / Pipeline / Exception / BPU / MDU Covergroups
    // =========================================================================
    class cov_cpu_holders;
        int c_cls;
        bit c_stall_id, c_g_stall, c_fwd_ex, c_fwd_mem, c_flush;
        logic [2:0] c_br_outcome;
        logic [4:0] c_exc_code;
        bit c_bd, c_exl, c_irq_taken, c_eret;
        logic [1:0] c_bpu_if, c_bpu_res;
        logic [3:0] c_mdu_op;
        int c_mdu_a, c_mdu_b;
        bit c_mdu_done;

        covergroup cpu_isa_class_cg;
            option.per_instance = 1;
            insn_cls_cp: coverpoint c_cls {
                bins alu_r    = {CLS_ALU_R};
                bins alu_i    = {CLS_ALU_I};
                bins shift    = {CLS_SHIFT};
                bins load     = {CLS_LOAD};
                bins store    = {CLS_STORE};
                bins unalign  = {CLS_UNALIGN};
                bins branch   = {CLS_BRANCH};
                bins br_lkly  = {CLS_BR_LKLY};
                bins jump     = {CLS_JUMP};
                bins mdu      = {CLS_MDU};
                bins cp0      = {CLS_CP0};
                bins ll_sc    = {CLS_LL_SC};
                bins cache_op = {CLS_CACHE};
                bins spec2_3  = {CLS_SPEC2_3};
                bins fpu_cp1  = {CLS_FPU};
                bins sync_sys = {CLS_SYNC_SYS};
            }
        endgroup

        covergroup cpu_pipeline_hazard_cg;
            option.per_instance = 1;
            stall_id_cp:     coverpoint c_stall_id { bins no_stall = {0}; bins stalled = {1}; }
            global_stall_cp: coverpoint c_g_stall  { bins free_run = {0}; bins stalled = {1}; }
            fwd_ex_cp:       coverpoint c_fwd_ex   { bins none = {0}; bins ex_fwd = {1}; }
            fwd_mem_cp:      coverpoint c_fwd_mem  { bins none = {0}; bins mem_fwd = {1}; }
            br_outcome_cp:   coverpoint c_br_outcome {
                bins non_ctrl   = {3'b000};
                bins not_taken  = {3'b100};
                bins taken      = {3'b110};
                bins lkly_annul = {3'b101};
            }
            flush_cp: coverpoint c_flush { bins normal = {0}; bins flush = {1}; }
            fwd_cross: cross fwd_ex_cp, fwd_mem_cp;
        endgroup

        covergroup cpu_exception_cross_cg;
            option.per_instance = 1;
            sync_exc_cp: coverpoint c_exc_code {
                bins tlb_mod = {5'h01};
                bins tlbl    = {5'h02};
                bins tlbs    = {5'h03};
                bins adel    = {5'h04};
                bins ades    = {5'h05};
                bins sys     = {5'h08};
                bins bp      = {5'h09};
                bins ri      = {5'h0a};
                bins cpu     = {5'h0b};
                bins ov      = {5'h0c};
                bins tr      = {5'h0d};
                bins fpe     = {5'h0f};
            }
            bd_cp:  coverpoint c_bd  { bins non_bd = {0}; bins in_bd = {1}; }
            exl_cp: coverpoint c_exl { bins exl0 = {0}; bins exl1 = {1}; }
            exc_bd_cross: cross sync_exc_cp, bd_cp {
                ignore_bins rare_bd = binsof(bd_cp.in_bd) &&
                    (binsof(sync_exc_cp.tlb_mod) || binsof(sync_exc_cp.tlbs) || binsof(sync_exc_cp.ades) ||
                     binsof(sync_exc_cp.cpu) || binsof(sync_exc_cp.tr) || binsof(sync_exc_cp.fpe));
            }
        endgroup

        covergroup cpu_irq_eret_cg;
            option.per_instance = 1;
            irq_taken_cp: coverpoint c_irq_taken { bins taken = {1}; }
            irq_bd_cp:    coverpoint c_bd        { bins non_bd = {0}; bins in_bd = {1}; }
            eret_cp:      coverpoint c_eret      { bins ret = {1}; }
        endgroup

        covergroup cpu_bpu_cg;
            option.per_instance = 1;
            if_pred_cp: coverpoint c_bpu_if {
                bins miss_nt   = {2'b00};
                bins hit_nt    = {2'b10};
                bins hit_taken = {2'b11};
            }
            resolve_cp: coverpoint c_bpu_res {
                bins nt_correct    = {2'b00};
                bins nt_mispredict = {2'b01};
                bins tk_correct    = {2'b10};
                bins tk_mispredict = {2'b11};
            }
        endgroup

        covergroup cpu_mdu_cg;
            option.per_instance = 1;
            mdu_op_cp: coverpoint c_mdu_op {
                bins mult  = {4'd0};
                bins multu = {4'd1};
                bins div   = {4'd2};
                bins divu  = {4'd3};
                bins mfhi  = {4'd4};
                bins mflo  = {4'd5};
                bins mthi  = {4'd6};
                bins mtlo  = {4'd7};
                bins madd  = {4'd8};
                bins maddu = {4'd9};
                bins msub  = {4'd10};
                bins msubu = {4'd11};
                bins mul   = {4'd12};
            }
            op_sign_a: coverpoint c_mdu_a { bins zero = {0}; bins neg = {1}; bins pos = {2}; }
            op_sign_b: coverpoint c_mdu_b { bins zero = {0}; bins neg = {1}; bins pos = {2}; }
            sign_cross: cross op_sign_a, op_sign_b;
        endgroup

        function new();
            cpu_isa_class_cg       = new();
            cpu_pipeline_hazard_cg = new();
            cpu_exception_cross_cg = new();
            cpu_irq_eret_cg        = new();
            cpu_bpu_cg             = new();
            cpu_mdu_cg             = new();
        endfunction
    endclass

    // =========================================================================
    // 2. MMU / TLB / PTW Covergroups
    // =========================================================================
    class cov_mmu_holders;
        logic [15:0] m_pagemask;
        bit          m_global, m_asid_nz, m_asid_lk_nz;
        logic [1:0]  m_vd, m_inv_scope, m_probe;
        logic [2:0]  m_dlk;
        logic [1:0]  m_ilk;
        logic [2:0]  m_seg, m_fault, m_cattr;
        logic [1:0]  m_acc, m_priv;
        logic [2:0]  m_ptw_st, m_ptw_acc, m_ptw_ad;
        logic [4:0]  m_ptw_out;

        covergroup mmu_tlb_maint_cg;
            option.per_instance = 1;
            pagemask_cp: coverpoint m_pagemask {
                bins pm_4k   = {16'h0000};
                bins pm_16k  = {16'h0003};
                bins pm_64k  = {16'h000f};
                bins pm_256k = {16'h003f};
                bins pm_1m   = {16'h00ff};
                bins pm_4m   = {16'h03ff};
                bins pm_16m  = {16'h0fff};
            }
            global_cp:  coverpoint m_global   { bins local_asid = {0}; bins global_map = {1}; }
            asid_wr_cp: coverpoint m_asid_nz  { bins asid_zero = {0}; bins asid_nonzero = {1}; }
            vd_wr_cp:   coverpoint m_vd       { bins invalid = {2'b00, 2'b01}; bins valid_clean = {2'b10}; bins valid_dirty = {2'b11}; }
            pagemask_global_cross: cross pagemask_cp, global_cp;
        endgroup

        covergroup mmu_tlb_inv_probe_cg;
            option.per_instance = 1;
            inv_scope_cp: coverpoint m_inv_scope { bins page = {2'd0}; bins asid = {2'd1}; bins dynamic = {2'd2}; }
            probe_cp:     coverpoint m_probe     { bins miss = {2'b00}; bins hit = {2'b10}; bins multi_hit = {2'b11}; }
        endgroup

        covergroup mmu_tlb_lookup_cg;
            option.per_instance = 1;
            d_lookup_cp: coverpoint m_dlk {
                bins miss        = {3'b000, 3'b001, 3'b010, 3'b011};
                bins hit_invalid = {3'b100, 3'b101};
                bins hit_clean   = {3'b110};
                bins hit_dirty   = {3'b111};
            }
            i_lookup_cp: coverpoint m_ilk {
                bins miss        = {2'b00, 2'b01};
                bins hit_invalid = {2'b10};
                bins hit_valid   = {2'b11};
            }
            d_asid_cp: coverpoint m_asid_lk_nz { bins asid_zero = {0}; bins asid_nonzero = {1}; }
            d_lookup_asid_cross: cross d_lookup_cp, d_asid_cp;
        endgroup

        covergroup mmu_translate_cg;
            option.per_instance = 1;
            seg_cp: coverpoint m_seg {
                bins useg  = {3'd0};
                bins kseg0 = {3'd1};
                bins kseg1 = {3'd2};
                bins sseg  = {3'd3};
                bins kseg3 = {3'd4};
            }
            access_cp: coverpoint m_acc {
                bins data_load  = {2'b00};
                bins data_store = {2'b01};
                bins ifetch     = {2'b10};
            }
            priv_cp: coverpoint m_priv {
                bins user       = {2'b00};
                bins supervisor = {2'b01};
                bins kernel     = {2'b10, 2'b11};
            }
            cattr_cp: coverpoint m_cattr { bins uncached = {3'd2}; bins cached = {3'd3}; }
        endgroup

        covergroup mmu_fault_cg;
            option.per_instance = 1;
            fault_cp: coverpoint m_fault {
                bins tlbl   = {3'd1};
                bins tlbs   = {3'd2};
                bins mod    = {3'd3};
                bins mcheck = {3'd6};
            }
        endgroup

        covergroup mmu_ptw_cg;
            option.per_instance = 1;
            state_cp: coverpoint m_ptw_st {
                bins idle   = {3'd0};
                bins l1     = {3'd1};
                bins l2     = {3'd2};
                bins resp   = {3'd3};
                bins update = {3'd4};
            }
            access_cp: coverpoint m_ptw_acc {
                bins k_exec  = {3'b000};
                bins k_read  = {3'b001};
                bins k_write = {3'b010};
                bins u_exec  = {3'b100};
                bins u_read  = {3'b101};
                bins u_write = {3'b110};
            }
            outcome_cp: coverpoint m_ptw_out {
                bins hit_ok       = {5'b10000};
                bins fault_miss   = {5'b01001};
                bins fault_perm   = {5'b01010};
                bins fault_bus    = {5'b01011};
                bins fault_format = {5'b01100};
            }
            ad_update_cp: coverpoint m_ptw_ad {
                bins wait_rdy = {3'b100};
                bins done_ok  = {3'b110};
                bins done_err = {3'b111};
            }
        endgroup

        function new();
            mmu_tlb_maint_cg     = new();
            mmu_tlb_inv_probe_cg = new();
            mmu_tlb_lookup_cg    = new();
            mmu_translate_cg     = new();
            mmu_fault_cg         = new();
            mmu_ptw_cg           = new();
        endfunction
    endclass

    // =========================================================================
    // 3. Cache Subsystem Covergroups
    // =========================================================================
    class cov_cache_holders;
        logic [2:0] ic_acc, nb_req, l2_rd, l2_wr;
        logic [1:0] ic_err, dc_rw, dc_miss, dc_snp, dc_err, nb_snp, l2_rresp;
        logic [4:0] ic_maint, dc_maint;
        logic [3:0] nb_mshr_occ, nb_wb_occ;
        bit nb_hum, nb_err, nb_maint_done;

        covergroup cache_icache_cg;
            option.per_instance = 1;
            access_cp: coverpoint ic_acc {
                bins cached_hit   = {3'b011};
                bins cached_miss  = {3'b001};
                bins uncached_acc = {3'b101, 3'b111};
            }
        endgroup

        covergroup cache_icache_err_maint_cg;
            option.per_instance = 1;
            err_cp: coverpoint ic_err {
                bins bus_err   = {2'b10, 2'b11};
                bins cache_err = {2'b01, 2'b11};
            }
            maint_cp: coverpoint ic_maint {
                bins idx_inv    = {5'b00000};
                bins idx_ld_tag = {5'b00100};
                bins idx_st_tag = {5'b01000};
                bins hit_inv    = {5'b10000};
            }
        endgroup

        covergroup cache_dcache_rw_cg;
            option.per_instance = 1;
            rw_cp: coverpoint dc_rw {
                bins rd_cached   = {2'b00};
                bins rd_uncached = {2'b01};
                bins wr_cached   = {2'b10};
                bins wr_uncached = {2'b11};
            }
        endgroup

        covergroup cache_dcache_miss_cg;
            option.per_instance = 1;
            miss_evict_cp: coverpoint dc_miss {
                bins hit        = {2'b10, 2'b11};
                bins miss_clean = {2'b00};
                bins miss_dirty = {2'b01};
            }
        endgroup

        covergroup cache_dcache_maint_snoop_cg;
            option.per_instance = 1;
            maint_cp: coverpoint dc_maint {
                bins idx_wb_inv = {5'b00001};
                bins idx_ld_tag = {5'b00101};
                bins idx_st_tag = {5'b01001};
                bins hit_inv    = {5'b10001};
                bins hit_wb_inv = {5'b10101};
                bins hit_wb     = {5'b11001};
            }
            snoop_cp: coverpoint dc_snp {
                bins snoop_miss = {2'b10};
                bins snoop_hit  = {2'b11};
            }
            err_cp: coverpoint dc_err {
                bins bus_or_cache_err = {2'b01, 2'b10, 2'b11};
            }
        endgroup

        covergroup cache_l1_nb_cg;
            option.per_instance = 1;
            mshr_occ_cp: coverpoint nb_mshr_occ {
                bins empty = {4'd0};
                bins one   = {4'd1};
                bins two   = {4'd2};
            }
            wb_occ_cp: coverpoint nb_wb_occ {
                bins empty  = {4'd0};
                bins active = {[4'd1:4'd4]};
            }
            req_kind_cp: coverpoint nb_req {
                bins rd_hit   = {3'b010};
                bins wr_hit   = {3'b110};
                bins rd_miss  = {3'b000};
                bins wr_miss  = {3'b100};
                bins rd_merge = {3'b001};
                bins wr_merge = {3'b101};
            }
            hit_under_miss_cp: coverpoint nb_hum        { bins hit_um = {1}; }
            rsp_err_cp:        coverpoint nb_err        { bins ok = {0}; bins err = {1}; }
            maint_cp:          coverpoint nb_maint_done { bins done = {1}; }
            snoop_cp: coverpoint nb_snp {
                bins miss_both = {2'b00};
                bins hit_line  = {2'b10};
                bins hit_mshr  = {2'b01, 2'b11};
            }
        endgroup

        covergroup cache_l2_cg;
            option.per_instance = 1;
            rd_path_cp: coverpoint l2_rd {
                bins rd_hit      = {3'b100};
                bins rd_miss     = {3'b010};
                bins rd_uncached = {3'b001};
            }
            wr_path_cp: coverpoint l2_wr {
                bins wr_ok  = {3'b100};
                bins wr_err = {3'b110, 3'b111};
            }
            rd_resp_cp: coverpoint l2_rresp {
                bins ok  = {2'b00};
                bins err = {2'b10, 2'b11};
            }
        endgroup

        function new();
            cache_icache_cg            = new();
            cache_icache_err_maint_cg  = new();
            cache_dcache_rw_cg         = new();
            cache_dcache_miss_cg       = new();
            cache_dcache_maint_snoop_cg= new();
            cache_l1_nb_cg             = new();
            cache_l2_cg                = new();
        endfunction
    endclass

    // =========================================================================
    // 4. FPU IEEE Covergroups
    // =========================================================================
    class cov_fpu_holders;
        int f_op, f_a, f_b;
        bit f_dbl, f_fs;
        logic [1:0] f_rm;
        logic [4:0] f_flags;
        logic [4:0] f_cmp;

        covergroup fpu_op_prec_rm_cg;
            option.per_instance = 1;
            op_cp: coverpoint f_op {
                bins add_sub = {0};
                bins mul     = {1};
                bins div     = {2};
                bins sqrt    = {3};
                bins abs_mov = {4};
                bins cmp     = {5};
                bins cvt     = {6};
                bins recip   = {7};
                bins fma     = {8};
            }
            prec_cp: coverpoint f_dbl { bins single = {0}; bins dbl = {1}; }
            rm_cp:   coverpoint f_rm  { bins rn = {2'b00}; bins rz = {2'b01}; bins rp = {2'b10}; bins rm = {2'b11}; }
            fs_cp:   coverpoint f_fs  { bins ieee_denorm = {0}; bins flush_zero = {1}; }
            op_prec_cross: cross op_cp, prec_cp;
            prec_rm_cross: cross prec_cp, rm_cp;
        endgroup

        covergroup fpu_special_flags_cg;
            option.per_instance = 1;
            a_val_cp: coverpoint f_a {
                bins zero = {0}; bins subnormal = {1}; bins normal = {2}; bins inf = {3}; bins nan = {4};
            }
            b_val_cp: coverpoint f_b {
                bins zero = {0}; bins subnormal = {1}; bins normal = {2}; bins inf = {3}; bins nan = {4};
            }
            flag_inexact_cp: coverpoint f_flags[0] { bins set = {1}; bins clr = {0}; }
            flag_under_cp:   coverpoint f_flags[1] { bins set = {1}; bins clr = {0}; }
            flag_over_cp:    coverpoint f_flags[2] { bins set = {1}; bins clr = {0}; }
            flag_div0_cp:    coverpoint f_flags[3] { bins set = {1}; bins clr = {0}; }
            flag_inv_cp:     coverpoint f_flags[4] { bins set = {1}; bins clr = {0}; }
        endgroup

        function new();
            fpu_op_prec_rm_cg    = new();
            fpu_special_flags_cg = new();
        endfunction
    endclass

    // =========================================================================
    // 5. Fabric & Peripherals Covergroups
    // =========================================================================
    class cov_periph_holders;
        int xb_mar, xb_maw;
        logic [1:0] xb_bp, xb_dec, ddr_ecc, q_resp, q_retry, dm_br, dm_rr;
        bit ddr_wrb, ddr_rdb, q_len, wdt_rst;
        logic [2:0] ddr_st, dm_int, u_ev;
        logic [3:0] vic_p;

        covergroup fabric_xbar_cg;
            option.per_instance = 1;
            multi_ar_cp:     coverpoint xb_mar { bins single_m = {1}; bins multi_m = {[2:5]}; }
            multi_aw_cp:     coverpoint xb_maw { bins single_m = {1}; bins multi_m = {[2:5]}; }
            backpressure_cp: coverpoint xb_bp  { bins none = {2'b00}; bins ar_bp = {2'b10}; bins aw_bp = {2'b01}; bins both = {2'b11}; }
            decerr_cp:       coverpoint xb_dec { bins rd_decerr = {2'b10}; bins wr_decerr = {2'b01}; }
        endgroup

        covergroup periph_ddr4_cg;
            option.per_instance = 1;
            wr_burst_cp: coverpoint ddr_wrb { bins single = {1}; bins burst = {0}; }
            rd_burst_cp: coverpoint ddr_rdb { bins single = {1}; bins burst = {0}; }
            ecc_cp:      coverpoint ddr_ecc { bins clean = {2'b00}; bins corr = {2'b10}; bins uncor = {2'b01}; }
            state_cp:    coverpoint ddr_st  { bins init = {3'b000}; bins ready = {3'b100}; bins refresh = {3'b110}; bins fatal = {3'b001, 3'b101}; }
        endgroup

        covergroup periph_qspi_cg;
            option.per_instance = 1;
            ar_len_cp: coverpoint q_len   { bins single = {1}; bins burst = {0}; }
            resp_cp:   coverpoint q_resp  { bins ok = {2'b00}; bins err = {2'b10, 2'b11}; }
            retry_cp:  coverpoint q_retry { bins retrying = {2'b10, 2'b11}; bins term_err = {2'b01, 2'b11}; }
        endgroup

        covergroup periph_dma_cg;
            option.per_instance = 1;
            bresp_cp:  coverpoint dm_br  { bins ok = {2'b00}; bins err = {2'b10, 2'b11}; }
            rresp_cp:  coverpoint dm_rr  { bins ok = {2'b00}; bins err = {2'b10, 2'b11}; }
            ch_int_cp: coverpoint dm_int { bins ch0 = {3'b100}; bins ch1 = {3'b010}; bins ch2 = {3'b001}; }
        endgroup

        covergroup periph_vic_wdt_uart_cg;
            option.per_instance = 1;
            vic_prio_cp: coverpoint vic_p {
                bins prio_low  = {[4'd0:4'd3]};
                bins prio_mid  = {[4'd4:4'd11]};
                bins prio_high = {[4'd12:4'd15]};
            }
            uart_irq_cp: coverpoint u_ev {
                bins tx_irq_c0 = {3'b010};
                bins tx_irq_c1 = {3'b011};
                bins rx_irq    = {3'b100, 3'b101, 3'b110, 3'b111};
            }
            wdt_cp: coverpoint wdt_rst { bins normal = {0}; bins trip = {1}; }
        endgroup

        function new();
            fabric_xbar_cg         = new();
            periph_ddr4_cg         = new();
            periph_qspi_cg         = new();
            periph_dma_cg          = new();
            periph_vic_wdt_uart_cg = new();
        endfunction
    endclass

    // Per-subsystem singleton getters so unrelated tests do not allocate
    // unexercised covergroups (keeps INST SCORE accurate alongside SCORE).
    class cov_hub;
        static cov_cpu_holders    cpu_inst;
        static cov_mmu_holders    mmu_inst;
        static cov_cache_holders  cache_inst;
        static cov_fpu_holders    fpu_inst;
        static cov_periph_holders periph_inst;

        static function cov_cpu_holders get_cpu();
            if (cpu_inst == null) cpu_inst = new();
            return cpu_inst;
        endfunction
        static function cov_mmu_holders get_mmu();
            if (mmu_inst == null) mmu_inst = new();
            return mmu_inst;
        endfunction
        static function cov_cache_holders get_cache();
            if (cache_inst == null) cache_inst = new();
            return cache_inst;
        endfunction
        static function cov_fpu_holders get_fpu();
            if (fpu_inst == null) fpu_inst = new();
            return fpu_inst;
        endfunction
        static function cov_periph_holders get_periph();
            if (periph_inst == null) periph_inst = new();
            return periph_inst;
        endfunction
    endclass

endpackage

`endif
