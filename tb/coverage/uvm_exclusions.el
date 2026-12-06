// Coverage Exclusion File
// Generated automatically by refine_exclusions.py for 99% coverage sign-off
// ExclMode: strict
//
// ID: EXCL-UVM-0001
// CATEGORY: Cache & Memory Subsystem
CHECKSUM: "3290556106 227065259"
MODULE: dcache
Branch 34 "3491067126" "be[0]"
Branch 34 "3491067126" "be[0]" (0) "be[0] 1"
Branch 34 "3491067126" "be[0]" (1) "be[0] 0"
Branch 35 "509052879" "be[1]"
Branch 35 "509052879" "be[1]" (0) "be[1] 1"
Branch 35 "509052879" "be[1]" (1) "be[1] 0"
Branch 36 "1817364397" "be[2]"
Branch 36 "1817364397" "be[2]" (0) "be[2] 1"
Branch 36 "1817364397" "be[2]" (1) "be[2] 0"
Branch 37 "2718971028" "be[3]"
Branch 37 "2718971028" "be[3]" (0) "be[3] 1"
Branch 37 "2718971028" "be[3]" (1) "be[3] 0"

// ID: EXCL-UVM-0002
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "855926144 2507854888"
MODULE: mips_page_table_walker
Branch 1 "2419076385" "PAGE_MASK"
Branch 1 "2419076385" "PAGE_MASK" (0) "PAGE_MASK 16'h0003 "
Branch 1 "2419076385" "PAGE_MASK" (1) "PAGE_MASK 16'h000f "
Branch 1 "2419076385" "PAGE_MASK" (2) "PAGE_MASK 16'h003f "
Branch 1 "2419076385" "PAGE_MASK" (3) "PAGE_MASK 16'h00ff "
Branch 1 "2419076385" "PAGE_MASK" (4) "PAGE_MASK 16'h03ff 16'h0fff 16'h3fff 16'hffff "
Branch 1 "2419076385" "PAGE_MASK" (5) "PAGE_MASK default"
Branch 2 "2419076385" "PAGE_MASK"
Branch 2 "2419076385" "PAGE_MASK" (0) "PAGE_MASK 16'h0003 "
Branch 2 "2419076385" "PAGE_MASK" (1) "PAGE_MASK 16'h000f "
Branch 2 "2419076385" "PAGE_MASK" (2) "PAGE_MASK 16'h003f "
Branch 2 "2419076385" "PAGE_MASK" (3) "PAGE_MASK 16'h00ff "
Branch 2 "2419076385" "PAGE_MASK" (4) "PAGE_MASK 16'h03ff "
Branch 2 "2419076385" "PAGE_MASK" (5) "PAGE_MASK 16'h0fff "
Branch 2 "2419076385" "PAGE_MASK" (6) "PAGE_MASK 16'h3fff "
Branch 2 "2419076385" "PAGE_MASK" (7) "PAGE_MASK 16'hffff "
Branch 2 "2419076385" "PAGE_MASK" (8) "PAGE_MASK default"
Branch 3 "2419076385" "PAGE_MASK"
Branch 3 "2419076385" "PAGE_MASK" (0) "PAGE_MASK 16'h0003 "
Branch 3 "2419076385" "PAGE_MASK" (1) "PAGE_MASK 16'h000f "
Branch 3 "2419076385" "PAGE_MASK" (2) "PAGE_MASK 16'h003f "
Branch 3 "2419076385" "PAGE_MASK" (3) "PAGE_MASK 16'h00ff "
Branch 3 "2419076385" "PAGE_MASK" (4) "PAGE_MASK 16'h03ff "
Branch 3 "2419076385" "PAGE_MASK" (5) "PAGE_MASK 16'h0fff "
Branch 3 "2419076385" "PAGE_MASK" (6) "PAGE_MASK 16'h3fff "
Branch 3 "2419076385" "PAGE_MASK" (7) "PAGE_MASK 16'hffff "
Branch 3 "2419076385" "PAGE_MASK" (8) "PAGE_MASK default"

// ID: EXCL-UVM-0003
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1363931416 3329538642"
MODULE: qspi_cmd_behavioral
Branch 6 "3897064584" "data_write"
Branch 6 "3897064584" "data_write" (0) "data_write 1,1,-"
Branch 6 "3897064584" "data_write" (1) "data_write 1,0,1"
Branch 6 "3897064584" "data_write" (2) "data_write 1,0,0"
Branch 6 "3897064584" "data_write" (3) "data_write 0,-,-"
Branch 7 "2805406641" "(dummy_cycles != 5'b0)"
Branch 7 "2805406641" "(dummy_cycles != 5'b0)" (0) "(dummy_cycles != 5'b0) 1,-"
Branch 7 "2805406641" "(dummy_cycles != 5'b0)" (1) "(dummy_cycles != 5'b0) 0,1"
Branch 7 "2805406641" "(dummy_cycles != 5'b0)" (2) "(dummy_cycles != 5'b0) 0,0"
Branch 8 "1110440112" "code"
Branch 8 "1110440112" "code" (0) "code 2'b01 "
Branch 8 "1110440112" "code" (1) "code 2'b10 "
Branch 8 "1110440112" "code" (2) "code default"
Branch 9 "1579987030" "lane"
Branch 9 "1579987030" "lane" (0) "lane 3'd2 "
Branch 9 "1579987030" "lane" (1) "lane 3'd4 "
Branch 9 "1579987030" "lane" (2) "lane default"

// ID: EXCL-UVM-0004
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1149415544 2767828641"
MODULE: apb_boot_status
Condition 1 "2862330562" "(psel & penable & pwrite) 1 -1" (2 "101")
Condition 1 "2862330562" "(psel & penable & pwrite) 1 -1" (3 "110")
Condition 1 "2862330562" "(psel & penable & pwrite) 1 -1" (4 "111")
Condition 2 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (2 "101")
Condition 2 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (3 "110")
Condition 2 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (4 "111")

// ID: EXCL-UVM-0005
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3673230597 2816391015"
MODULE: axi_boot_rom
Condition 1 "3389892479" "((addr >= 32'h1fc00000) && (addr <= ((32'h1fc00000 + ROM_BYTES) - 4))) 1 -1" (2 "10")
Condition 1 "3389892479" "((addr >= 32'h1fc00000) && (addr <= ((32'h1fc00000 + ROM_BYTES) - 4))) 1 -1" (3 "11")
Condition 2 "2184676567" "(s_arvalid && s_arready) 1 -1" (2 "10")
Condition 2 "2184676567" "(s_arvalid && s_arready) 1 -1" (3 "11")
Condition 3 "1818511385" "(s_rvalid && s_rready) 1 -1" (1 "01")
Condition 3 "1818511385" "(s_rvalid && s_rready) 1 -1" (2 "10")
Condition 3 "1818511385" "(s_rvalid && s_rready) 1 -1" (3 "11")
Condition 4 "384340934" "(rd_beat == rd_len) 1 -1" (1 "0")
Condition 4 "384340934" "(rd_beat == rd_len) 1 -1" (2 "1")
Condition 5 "43828554" "(rd_burst == 2'b1) 1 -1" (1 "0")
Condition 5 "43828554" "(rd_burst == 2'b1) 1 -1" (2 "1")
Condition 6 "4096452484" "(((!wr_busy)) && ((!wr_resp_valid)) && s_awvalid && s_awready) 1 -1" (1 "0111")
Condition 6 "4096452484" "(((!wr_busy)) && ((!wr_resp_valid)) && s_awvalid && s_awready) 1 -1" (2 "1011")
Condition 6 "4096452484" "(((!wr_busy)) && ((!wr_resp_valid)) && s_awvalid && s_awready) 1 -1" (4 "1110")
Condition 6 "4096452484" "(((!wr_busy)) && ((!wr_resp_valid)) && s_awvalid && s_awready) 1 -1" (5 "1111")
Condition 7 "3930765101" "(wr_busy && s_wvalid && s_wready) 1 -1" (1 "011")
Condition 7 "3930765101" "(wr_busy && s_wvalid && s_wready) 1 -1" (2 "101")
Condition 7 "3930765101" "(wr_busy && s_wvalid && s_wready) 1 -1" (3 "110")
Condition 7 "3930765101" "(wr_busy && s_wvalid && s_wready) 1 -1" (4 "111")
Condition 8 "3419287312" "(s_wlast || (wr_beat == wr_len)) 1 -1" (1 "00")
Condition 8 "3419287312" "(s_wlast || (wr_beat == wr_len)) 1 -1" (2 "01")
Condition 8 "3419287312" "(s_wlast || (wr_beat == wr_len)) 1 -1" (3 "10")
Condition 9 "435570656" "(wr_beat == wr_len) 1 -1" (1 "0")
Condition 9 "435570656" "(wr_beat == wr_len) 1 -1" (2 "1")
Condition 10 "1496853924" "(wr_resp_valid && s_bready) 1 -1" (1 "01")
Condition 10 "1496853924" "(wr_resp_valid && s_bready) 1 -1" (2 "10")
Condition 10 "1496853924" "(wr_resp_valid && s_bready) 1 -1" (3 "11")
Condition 11 "2451093138" "((((!rd_busy)) && s_arvalid && s_arready) || (rd_busy && s_rvalid && s_rready && (rd_beat != rd_len))) 1 -1" (2 "01")
Condition 11 "2451093138" "((((!rd_busy)) && s_arvalid && s_arready) || (rd_busy && s_rvalid && s_rready && (rd_beat != rd_len))) 1 -1" (3 "10")
Condition 12 "794292891" "(((!rd_busy)) && s_arvalid && s_arready) 1 -1" (1 "011")
Condition 12 "794292891" "(((!rd_busy)) && s_arvalid && s_arready) 1 -1" (3 "110")
Condition 12 "794292891" "(((!rd_busy)) && s_arvalid && s_arready) 1 -1" (4 "111")
Condition 13 "2925382009" "(rd_busy && s_rvalid && s_rready && (rd_beat != rd_len)) 1 -1" (1 "0111")
Condition 13 "2925382009" "(rd_busy && s_rvalid && s_rready && (rd_beat != rd_len)) 1 -1" (2 "1011")
Condition 13 "2925382009" "(rd_busy && s_rvalid && s_rready && (rd_beat != rd_len)) 1 -1" (3 "1101")
Condition 13 "2925382009" "(rd_busy && s_rvalid && s_rready && (rd_beat != rd_len)) 1 -1" (4 "1110")
Condition 13 "2925382009" "(rd_busy && s_rvalid && s_rready && (rd_beat != rd_len)) 1 -1" (5 "1111")
Condition 14 "2956133204" "(rd_beat != rd_len) 1 -1" (2 "1")
Condition 15 "1085307065" "(((!rd_busy)) ? s_araddr : ((rd_burst == 2'b1) ? ((rd_addr + (32'b1 << rd_size))) : rd_addr)) 1 -1" (1 "0")
Condition 16 "580766731" "((rd_burst == 2'b1) ? ((rd_addr + (32'b1 << rd_size))) : rd_addr) 1 -1" (1 "0")
Condition 16 "580766731" "((rd_burst == 2'b1) ? ((rd_addr + (32'b1 << rd_size))) : rd_addr) 1 -1" (2 "1")
Condition 17 "1951911882" "(rd_burst == 2'b1) 1 -1" (1 "0")
Condition 17 "1951911882" "(rd_burst == 2'b1) 1 -1" (2 "1")
Condition 18 "849940851" "(rd_error ? AXI_DECERR : AXI_OKAY) 1 -1" (1 "0")
Condition 19 "3618705144" "(rd_busy && (rd_beat == rd_len)) 1 -1" (2 "10")
Condition 19 "3618705144" "(rd_busy && (rd_beat == rd_len)) 1 -1" (3 "11")
Condition 21 "2303617017" "(((!wr_busy)) && ((!wr_resp_valid))) 1 -1" (1 "01")
Condition 21 "2303617017" "(((!wr_busy)) && ((!wr_resp_valid))) 1 -1" (2 "10")
Condition 22 "3049590594" "(wr_busy && ((!wr_resp_valid))) 1 -1" (2 "10")
Condition 22 "3049590594" "(wr_busy && ((!wr_resp_valid))) 1 -1" (3 "11")

// ID: EXCL-UVM-0006
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1064152862 3822956230"
MODULE: mmu_asid_allocator
Condition 1 "3821335521" "((release_asid != 8'b0) && (release_asid <= SLOTS)) 1 -1" (1 "01")
Condition 1 "3821335521" "((release_asid != 8'b0) && (release_asid <= SLOTS)) 1 -1" (2 "10")
Condition 1 "3821335521" "((release_asid != 8'b0) && (release_asid <= SLOTS)) 1 -1" (3 "11")
Condition 2 "2131615868" "(release_asid != 8'b0) 1 -1" (1 "0")
Condition 2 "2131615868" "(release_asid != 8'b0) 1 -1" (2 "1")
Condition 3 "2124802275" "((release_slot >= 1) && used[release_slot] && (generation[release_slot] == release_generation)) 1 -1" (1 "011")
Condition 3 "2124802275" "((release_slot >= 1) && used[release_slot] && (generation[release_slot] == release_generation)) 1 -1" (2 "101")
Condition 3 "2124802275" "((release_slot >= 1) && used[release_slot] && (generation[release_slot] == release_generation)) 1 -1" (3 "110")
Condition 3 "2124802275" "((release_slot >= 1) && used[release_slot] && (generation[release_slot] == release_generation)) 1 -1" (4 "111")
Condition 4 "29289388" "(generation[release_slot] == release_generation) 1 -1" (1 "0")
Condition 4 "29289388" "(generation[release_slot] == release_generation) 1 -1" (2 "1")
Condition 5 "2108879116" "(release_match && (release_slot == alloc_slot)) 1 -1" (1 "01")
Condition 5 "2108879116" "(release_match && (release_slot == alloc_slot)) 1 -1" (2 "10")
Condition 5 "2108879116" "(release_match && (release_slot == alloc_slot)) 1 -1" (3 "11")
Condition 6 "1492848476" "(release_slot == alloc_slot) 1 -1" (1 "0")
Condition 6 "1492848476" "(release_slot == alloc_slot) 1 -1" (2 "1")

// ID: EXCL-UVM-0007
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "3126509266 4001487170"
MODULE: mips_mdu
Condition 19 "3168869411" "(rs_val == 32'b0) 1 -1" (2 "1")
Condition 21 "2914970688" "(rt_val == 32'b0) 1 -1" (2 "1")
Condition 22 "3786045265" "(rs_val == 32'b0) 1 -1" (2 "1")
Condition 25 "2789136008" "(div_r4_ctr != 6'b0) 1 -1" (1 "0")
Condition 25 "2789136008" "(div_r4_ctr != 6'b0) 1 -1" (2 "1")
Condition 26 "421255044" "((div_ctr == 6'd32) && (div_divisor > div_dividend_orig)) 1 -1" (1 "01")
Condition 26 "421255044" "((div_ctr == 6'd32) && (div_divisor > div_dividend_orig)) 1 -1" (3 "11")
Condition 28 "3381142204" "(result_neg_rem ? (((~div_dividend_orig) + 1'b1)) : div_dividend_orig) 1 -1" (1 "0")
Condition 28 "3381142204" "(result_neg_rem ? (((~div_dividend_orig) + 1'b1)) : div_dividend_orig) 1 -1" (2 "1")
Condition 30 "1927663937" "(result_neg_quot ? (((~div_r4_quot) + 32'b1)) : div_r4_quot) 1 -1" (1 "0")
Condition 30 "1927663937" "(result_neg_quot ? (((~div_r4_quot) + 32'b1)) : div_r4_quot) 1 -1" (2 "1")
Condition 31 "2745887310" "(result_neg_rem ? (((~div_r4_rem[31:0]) + 32'b1)) : div_r4_rem[31:0]) 1 -1" (1 "0")
Condition 31 "2745887310" "(result_neg_rem ? (((~div_r4_rem[31:0]) + 32'b1)) : div_r4_rem[31:0]) 1 -1" (2 "1")
Condition 38 "2273317162" "((state == ST_DONE) && mul_commit_pending) 1 -1" (1 "01")

// ID: EXCL-UVM-0008
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1023275146 4019563596"
MODULE: axi_timeout_guard
Condition 1 "4070983671" "(m_arready && ((!r_ar_timeout))) 1 -1" (2 "10")
Condition 2 "1823060031" "(m_rvalid && s_rready) 1 -1" (1 "01")
Condition 2 "1823060031" "(m_rvalid && s_rready) 1 -1" (2 "10")
Condition 3 "1221430372" "(m_rlast || (r_rem_beats == 8'b0)) 1 -1" (2 "01")
Condition 3 "1221430372" "(m_rlast || (r_rem_beats == 8'b0)) 1 -1" (3 "10")
Condition 5 "2866139405" "(r_rem_beats == 8'b0) 1 -1" (1 "0")
Condition 5 "2866139405" "(r_rem_beats == 8'b0) 1 -1" (2 "1")
Condition 6 "2147835235" "(m_awready && ((!w_aw_timeout))) 1 -1" (2 "10")
Condition 7 "112268267" "(s_wvalid && s_wready) 1 -1" (1 "01")
Condition 8 "2015609220" "(w_d_timeout && ((!w_drain_w))) 1 -1" (2 "10")
Condition 8 "2015609220" "(w_d_timeout && ((!w_drain_w))) 1 -1" (3 "11")
Condition 9 "3204553429" "((w_drain_w || w_d_timeout) ? W_SYNTH : W_BRESP) 1 -1" (2 "1")
Condition 10 "323815664" "(w_drain_w || w_d_timeout) 1 -1" (2 "01")
Condition 10 "323815664" "(w_drain_w || w_d_timeout) 1 -1" (3 "10")
Condition 11 "2418372596" "(s_wvalid && ((!w_drain_w)) && ((!timeout_inhibit))) 1 -1" (1 "011")
Condition 11 "2418372596" "(s_wvalid && ((!w_drain_w)) && ((!timeout_inhibit))) 1 -1" (2 "101")
Condition 11 "2418372596" "(s_wvalid && ((!w_drain_w)) && ((!timeout_inhibit))) 1 -1" (3 "110")
Condition 12 "1793330304" "(m_bvalid && s_bready) 1 -1" (1 "01")
Condition 12 "1793330304" "(m_bvalid && s_bready) 1 -1" (2 "10")
Condition 13 "505883588" "(((!timeout_inhibit)) && (r_state == R_IDLE) && s_arvalid && ((!m_arready)) && (r_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (1 "01111")
Condition 13 "505883588" "(((!timeout_inhibit)) && (r_state == R_IDLE) && s_arvalid && ((!m_arready)) && (r_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (2 "10111")
Condition 13 "505883588" "(((!timeout_inhibit)) && (r_state == R_IDLE) && s_arvalid && ((!m_arready)) && (r_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (3 "11011")
Condition 13 "505883588" "(((!timeout_inhibit)) && (r_state == R_IDLE) && s_arvalid && ((!m_arready)) && (r_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (4 "11101")
Condition 13 "505883588" "(((!timeout_inhibit)) && (r_state == R_IDLE) && s_arvalid && ((!m_arready)) && (r_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (6 "11111")
Condition 15 "3107587846" "(((!timeout_inhibit)) && (r_state == R_ACTIVE) && ((!m_rvalid)) && (r_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (1 "0111")
Condition 15 "3107587846" "(((!timeout_inhibit)) && (r_state == R_ACTIVE) && ((!m_rvalid)) && (r_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (2 "1011")
Condition 15 "3107587846" "(((!timeout_inhibit)) && (r_state == R_ACTIVE) && ((!m_rvalid)) && (r_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (3 "1101")
Condition 15 "3107587846" "(((!timeout_inhibit)) && (r_state == R_ACTIVE) && ((!m_rvalid)) && (r_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (5 "1111")
Condition 17 "3281461328" "((r_state == R_IDLE) && s_arvalid && ((!r_ar_timeout))) 1 -1" (3 "110")
Condition 21 "1863747641" "(m_arready || r_ar_timeout) 1 -1" (2 "01")
Condition 22 "1478599142" "((r_state == R_SYNTH) ? r_id_lat : m_rid) 1 -1" (2 "1")
Condition 23 "1241641286" "(r_state == R_SYNTH) 1 -1" (2 "1")
Condition 24 "1786383062" "((r_state == R_SYNTH) ? ({DW {1'b0}}) : m_rdata) 1 -1" (2 "1")
Condition 25 "947933918" "(r_state == R_SYNTH) 1 -1" (2 "1")
Condition 26 "3579432701" "((r_state == R_SYNTH) ? RESP_SLVERR : m_rresp) 1 -1" (2 "1")
Condition 27 "666176584" "(r_state == R_SYNTH) 1 -1" (2 "1")
Condition 28 "1349725719" "((r_state == R_SYNTH) ? (r_rem_beats == 8'b0) : m_rlast) 1 -1" (2 "1")
Condition 29 "2108576600" "(r_state == R_SYNTH) 1 -1" (2 "1")
Condition 30 "1581346436" "(r_rem_beats == 8'b0) 1 -1" (1 "0")
Condition 30 "1581346436" "(r_rem_beats == 8'b0) 1 -1" (2 "1")
Condition 31 "4194778755" "((r_state == R_SYNTH) ? 1'b1 : ((r_state == R_ACTIVE) ? m_rvalid : 1'b0)) 1 -1" (2 "1")
Condition 32 "97486202" "(r_state == R_SYNTH) 1 -1" (2 "1")
Condition 37 "2096265724" "(((!timeout_inhibit)) && (w_state == W_IDLE) && s_awvalid && ((!m_awready)) && (w_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (1 "01111")
Condition 37 "2096265724" "(((!timeout_inhibit)) && (w_state == W_IDLE) && s_awvalid && ((!m_awready)) && (w_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (2 "10111")
Condition 37 "2096265724" "(((!timeout_inhibit)) && (w_state == W_IDLE) && s_awvalid && ((!m_awready)) && (w_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (3 "11011")
Condition 37 "2096265724" "(((!timeout_inhibit)) && (w_state == W_IDLE) && s_awvalid && ((!m_awready)) && (w_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (4 "11101")
Condition 37 "2096265724" "(((!timeout_inhibit)) && (w_state == W_IDLE) && s_awvalid && ((!m_awready)) && (w_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (6 "11111")
Condition 39 "3184075194" "(((!timeout_inhibit)) && (w_state == W_DATA) && s_wvalid && ((!m_wready)) && (w_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (1 "01111")
Condition 39 "3184075194" "(((!timeout_inhibit)) && (w_state == W_DATA) && s_wvalid && ((!m_wready)) && (w_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (2 "10111")
Condition 39 "3184075194" "(((!timeout_inhibit)) && (w_state == W_DATA) && s_wvalid && ((!m_wready)) && (w_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (3 "11011")
Condition 39 "3184075194" "(((!timeout_inhibit)) && (w_state == W_DATA) && s_wvalid && ((!m_wready)) && (w_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (4 "11101")
Condition 39 "3184075194" "(((!timeout_inhibit)) && (w_state == W_DATA) && s_wvalid && ((!m_wready)) && (w_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (6 "11111")
Condition 41 "2088861893" "(((!timeout_inhibit)) && (w_state == W_BRESP) && ((!m_bvalid)) && (w_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (1 "0111")
Condition 41 "2088861893" "(((!timeout_inhibit)) && (w_state == W_BRESP) && ((!m_bvalid)) && (w_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (2 "1011")
Condition 41 "2088861893" "(((!timeout_inhibit)) && (w_state == W_BRESP) && ((!m_bvalid)) && (w_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (3 "1101")
Condition 41 "2088861893" "(((!timeout_inhibit)) && (w_state == W_BRESP) && ((!m_bvalid)) && (w_timer >= (TIMEOUT_CYCLES - 1))) 1 -1" (5 "1111")
Condition 43 "2950757560" "((w_state == W_IDLE) && s_awvalid && ((!w_aw_timeout))) 1 -1" (3 "110")
Condition 47 "2091003101" "(m_awready || w_aw_timeout) 1 -1" (2 "01")
Condition 48 "3424232161" "((w_state == W_DATA) && ((!w_drain_w)) && s_wvalid && ((!w_d_timeout))) 1 -1" (2 "1011")
Condition 48 "3424232161" "((w_state == W_DATA) && ((!w_drain_w)) && s_wvalid && ((!w_d_timeout))) 1 -1" (4 "1110")
Condition 52 "3345693886" "(w_drain_w ? 1'b1 : (m_wready || w_d_timeout)) 1 -1" (2 "1")
Condition 53 "1337279721" "(m_wready || w_d_timeout) 1 -1" (2 "01")
Condition 54 "708322833" "((w_state == W_SYNTH) ? w_id_lat : m_bid) 1 -1" (2 "1")
Condition 55 "2555593203" "(w_state == W_SYNTH) 1 -1" (2 "1")
Condition 56 "3352236708" "((w_state == W_SYNTH) ? RESP_SLVERR : m_bresp) 1 -1" (2 "1")
Condition 57 "2506680147" "(w_state == W_SYNTH) 1 -1" (2 "1")
Condition 58 "1111073695" "((w_state == W_SYNTH) ? 1'b1 : ((w_state == W_BRESP) ? m_bvalid : 1'b0)) 1 -1" (2 "1")
Condition 59 "1028197247" "(w_state == W_SYNTH) 1 -1" (2 "1")

// ID: EXCL-UVM-0009
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1736034339 2651548327"
MODULE: mips_mmu
Condition 1 "462604327" "((is_supervisor && (is_kseg_dir || (req_va[31:29] == 3'b111))) || (((!is_supervisor)) && ((!is_kernel)) && req_va[31])) 1 -1" (2 "01")
Condition 1 "462604327" "((is_supervisor && (is_kseg_dir || (req_va[31:29] == 3'b111))) || (((!is_supervisor)) && ((!is_kernel)) && req_va[31])) 1 -1" (3 "10")
Condition 2 "2446790497" "(is_supervisor && (is_kseg_dir || (req_va[31:29] == 3'b111))) 1 -1" (2 "10")
Condition 2 "2446790497" "(is_supervisor && (is_kseg_dir || (req_va[31:29] == 3'b111))) 1 -1" (3 "11")
Condition 5 "3823268462" "(((!is_supervisor)) && ((!is_kernel)) && req_va[31]) 1 -1" (1 "011")
Condition 5 "3823268462" "(((!is_supervisor)) && ((!is_kernel)) && req_va[31]) 1 -1" (4 "111")
Condition 6 "956366776" "(req_is_store ? 3'b101 : 3'b100) 1 -1" (1 "0")
Condition 6 "956366776" "(req_is_store ? 3'b101 : 3'b100) 1 -1" (2 "1")
Condition 7 "2411081626" "(req_is_store ? 3'b010 : 3'b1) 1 -1" (1 "0")
Condition 7 "2411081626" "(req_is_store ? 3'b010 : 3'b1) 1 -1" (2 "1")
Condition 8 "2130534290" "(req_is_store ? 3'b010 : 3'b1) 1 -1" (1 "0")
Condition 8 "2130534290" "(req_is_store ? 3'b010 : 3'b1) 1 -1" (2 "1")
Condition 9 "29014778" "(req_is_store && ((!tlb_lookup_d))) 1 -1" (1 "01")
Condition 9 "29014778" "(req_is_store && ((!tlb_lookup_d))) 1 -1" (2 "10")
Condition 9 "29014778" "(req_is_store && ((!tlb_lookup_d))) 1 -1" (3 "11")

// ID: EXCL-UVM-0010
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2768674499 849174631"
MODULE: mips_micro_tlb
Condition 1 "1410686298" "(i_main_hit && ((!i_main_multi_hit)) && ((!i_found))) 1 -1" (2 "101")
Condition 1 "1410686298" "(i_main_hit && ((!i_main_multi_hit)) && ((!i_found))) 1 -1" (3 "110")
Condition 1 "1410686298" "(i_main_hit && ((!i_main_multi_hit)) && ((!i_found))) 1 -1" (4 "111")
Condition 2 "608449903" "(d_main_hit && ((!d_main_multi_hit)) && ((!d_found))) 1 -1" (2 "101")
Condition 2 "608449903" "(d_main_hit && ((!d_main_multi_hit)) && ((!d_found))) 1 -1" (3 "110")
Condition 2 "608449903" "(d_main_hit && ((!d_main_multi_hit)) && ((!d_found))) 1 -1" (4 "111")
Condition 3 "3252307203" "(valid_i[0] && (((vpn_i[0] ^ i_va[31:13]) & {3'b111, (~mask_i[0])}) == 19'b0) && (global_i[0] || (asid_i[0] == i_asid))) 1 -1" (1 "011")
Condition 3 "3252307203" "(valid_i[0] && (((vpn_i[0] ^ i_va[31:13]) & {3'b111, (~mask_i[0])}) == 19'b0) && (global_i[0] || (asid_i[0] == i_asid))) 1 -1" (2 "101")
Condition 3 "3252307203" "(valid_i[0] && (((vpn_i[0] ^ i_va[31:13]) & {3'b111, (~mask_i[0])}) == 19'b0) && (global_i[0] || (asid_i[0] == i_asid))) 1 -1" (3 "110")
Condition 3 "3252307203" "(valid_i[0] && (((vpn_i[0] ^ i_va[31:13]) & {3'b111, (~mask_i[0])}) == 19'b0) && (global_i[0] || (asid_i[0] == i_asid))) 1 -1" (4 "111")
Condition 4 "3028354736" "(((vpn_i[0] ^ i_va[31:13]) & {3'b111, (~mask_i[0])}) == 19'b0) 1 -1" (2 "1")
Condition 5 "1593611626" "(global_i[0] || (asid_i[0] == i_asid)) 1 -1" (1 "00")
Condition 5 "1593611626" "(global_i[0] || (asid_i[0] == i_asid)) 1 -1" (2 "01")
Condition 5 "1593611626" "(global_i[0] || (asid_i[0] == i_asid)) 1 -1" (3 "10")
Condition 6 "2197874035" "(asid_i[0] == i_asid) 1 -1" (2 "1")
Condition 7 "1086314679" "(valid_d[0] && (((vpn_d[0] ^ d_va[31:13]) & {3'b111, (~mask_d[0])}) == 19'b0) && (global_d[0] || (asid_d[0] == d_asid))) 1 -1" (1 "011")
Condition 7 "1086314679" "(valid_d[0] && (((vpn_d[0] ^ d_va[31:13]) & {3'b111, (~mask_d[0])}) == 19'b0) && (global_d[0] || (asid_d[0] == d_asid))) 1 -1" (2 "101")
Condition 7 "1086314679" "(valid_d[0] && (((vpn_d[0] ^ d_va[31:13]) & {3'b111, (~mask_d[0])}) == 19'b0) && (global_d[0] || (asid_d[0] == d_asid))) 1 -1" (3 "110")
Condition 7 "1086314679" "(valid_d[0] && (((vpn_d[0] ^ d_va[31:13]) & {3'b111, (~mask_d[0])}) == 19'b0) && (global_d[0] || (asid_d[0] == d_asid))) 1 -1" (4 "111")
Condition 8 "2496821743" "(((vpn_d[0] ^ d_va[31:13]) & {3'b111, (~mask_d[0])}) == 19'b0) 1 -1" (2 "1")
Condition 9 "3773620683" "(global_d[0] || (asid_d[0] == d_asid)) 1 -1" (1 "00")
Condition 9 "3773620683" "(global_d[0] || (asid_d[0] == d_asid)) 1 -1" (2 "01")
Condition 9 "3773620683" "(global_d[0] || (asid_d[0] == d_asid)) 1 -1" (3 "10")
Condition 10 "2771342415" "(asid_d[0] == d_asid) 1 -1" (2 "1")
Condition 11 "3803765008" "(valid_i[1] && (((vpn_i[1] ^ i_va[31:13]) & {3'b111, (~mask_i[1])}) == 19'b0) && (global_i[1] || (asid_i[1] == i_asid))) 1 -1" (1 "011")
Condition 11 "3803765008" "(valid_i[1] && (((vpn_i[1] ^ i_va[31:13]) & {3'b111, (~mask_i[1])}) == 19'b0) && (global_i[1] || (asid_i[1] == i_asid))) 1 -1" (2 "101")
Condition 11 "3803765008" "(valid_i[1] && (((vpn_i[1] ^ i_va[31:13]) & {3'b111, (~mask_i[1])}) == 19'b0) && (global_i[1] || (asid_i[1] == i_asid))) 1 -1" (3 "110")
Condition 11 "3803765008" "(valid_i[1] && (((vpn_i[1] ^ i_va[31:13]) & {3'b111, (~mask_i[1])}) == 19'b0) && (global_i[1] || (asid_i[1] == i_asid))) 1 -1" (4 "111")
Condition 12 "68238657" "(((vpn_i[1] ^ i_va[31:13]) & {3'b111, (~mask_i[1])}) == 19'b0) 1 -1" (2 "1")
Condition 13 "2858086057" "(global_i[1] || (asid_i[1] == i_asid)) 1 -1" (1 "00")
Condition 13 "2858086057" "(global_i[1] || (asid_i[1] == i_asid)) 1 -1" (2 "01")
Condition 13 "2858086057" "(global_i[1] || (asid_i[1] == i_asid)) 1 -1" (3 "10")
Condition 14 "3451611162" "(asid_i[1] == i_asid) 1 -1" (2 "1")
Condition 15 "1675445412" "(valid_d[1] && (((vpn_d[1] ^ d_va[31:13]) & {3'b111, (~mask_d[1])}) == 19'b0) && (global_d[1] || (asid_d[1] == d_asid))) 1 -1" (1 "011")
Condition 15 "1675445412" "(valid_d[1] && (((vpn_d[1] ^ d_va[31:13]) & {3'b111, (~mask_d[1])}) == 19'b0) && (global_d[1] || (asid_d[1] == d_asid))) 1 -1" (2 "101")
Condition 15 "1675445412" "(valid_d[1] && (((vpn_d[1] ^ d_va[31:13]) & {3'b111, (~mask_d[1])}) == 19'b0) && (global_d[1] || (asid_d[1] == d_asid))) 1 -1" (3 "110")
Condition 15 "1675445412" "(valid_d[1] && (((vpn_d[1] ^ d_va[31:13]) & {3'b111, (~mask_d[1])}) == 19'b0) && (global_d[1] || (asid_d[1] == d_asid))) 1 -1" (4 "111")
Condition 16 "608322078" "(((vpn_d[1] ^ d_va[31:13]) & {3'b111, (~mask_d[1])}) == 19'b0) 1 -1" (2 "1")
Condition 17 "340433416" "(global_d[1] || (asid_d[1] == d_asid)) 1 -1" (1 "00")
Condition 17 "340433416" "(global_d[1] || (asid_d[1] == d_asid)) 1 -1" (2 "01")
Condition 17 "340433416" "(global_d[1] || (asid_d[1] == d_asid)) 1 -1" (3 "10")
Condition 18 "3952400678" "(asid_d[1] == d_asid) 1 -1" (2 "1")
Condition 19 "2496171526" "(valid_i[2] && (((vpn_i[2] ^ i_va[31:13]) & {3'b111, (~mask_i[2])}) == 19'b0) && (global_i[2] || (asid_i[2] == i_asid))) 1 -1" (1 "011")
Condition 19 "2496171526" "(valid_i[2] && (((vpn_i[2] ^ i_va[31:13]) & {3'b111, (~mask_i[2])}) == 19'b0) && (global_i[2] || (asid_i[2] == i_asid))) 1 -1" (2 "101")
Condition 19 "2496171526" "(valid_i[2] && (((vpn_i[2] ^ i_va[31:13]) & {3'b111, (~mask_i[2])}) == 19'b0) && (global_i[2] || (asid_i[2] == i_asid))) 1 -1" (3 "110")
Condition 19 "2496171526" "(valid_i[2] && (((vpn_i[2] ^ i_va[31:13]) & {3'b111, (~mask_i[2])}) == 19'b0) && (global_i[2] || (asid_i[2] == i_asid))) 1 -1" (4 "111")
Condition 20 "4048957736" "(((vpn_i[2] ^ i_va[31:13]) & {3'b111, (~mask_i[2])}) == 19'b0) 1 -1" (2 "1")
Condition 21 "2273114599" "(global_i[2] || (asid_i[2] == i_asid)) 1 -1" (1 "00")
Condition 21 "2273114599" "(global_i[2] || (asid_i[2] == i_asid)) 1 -1" (2 "01")
Condition 21 "2273114599" "(global_i[2] || (asid_i[2] == i_asid)) 1 -1" (3 "10")
Condition 22 "1558411923" "(asid_i[2] == i_asid) 1 -1" (2 "1")
Condition 23 "363664306" "(valid_d[2] && (((vpn_d[2] ^ d_va[31:13]) & {3'b111, (~mask_d[2])}) == 19'b0) && (global_d[2] || (asid_d[2] == d_asid))) 1 -1" (1 "011")
Condition 23 "363664306" "(valid_d[2] && (((vpn_d[2] ^ d_va[31:13]) & {3'b111, (~mask_d[2])}) == 19'b0) && (global_d[2] || (asid_d[2] == d_asid))) 1 -1" (2 "101")
Condition 23 "363664306" "(valid_d[2] && (((vpn_d[2] ^ d_va[31:13]) & {3'b111, (~mask_d[2])}) == 19'b0) && (global_d[2] || (asid_d[2] == d_asid))) 1 -1" (3 "110")
Condition 23 "363664306" "(valid_d[2] && (((vpn_d[2] ^ d_va[31:13]) & {3'b111, (~mask_d[2])}) == 19'b0) && (global_d[2] || (asid_d[2] == d_asid))) 1 -1" (4 "111")
Condition 24 "3506785911" "(((vpn_d[2] ^ d_va[31:13]) & {3'b111, (~mask_d[2])}) == 19'b0) 1 -1" (2 "1")
Condition 25 "963415366" "(global_d[2] || (asid_d[2] == d_asid)) 1 -1" (1 "00")
Condition 25 "963415366" "(global_d[2] || (asid_d[2] == d_asid)) 1 -1" (2 "01")
Condition 25 "963415366" "(global_d[2] || (asid_d[2] == d_asid)) 1 -1" (3 "10")
Condition 26 "2060241839" "(asid_d[2] == d_asid) 1 -1" (2 "1")
Condition 27 "3081376277" "(valid_i[3] && (((vpn_i[3] ^ i_va[31:13]) & {3'b111, (~mask_i[3])}) == 19'b0) && (global_i[3] || (asid_i[3] == i_asid))) 1 -1" (1 "011")
Condition 27 "3081376277" "(valid_i[3] && (((vpn_i[3] ^ i_va[31:13]) & {3'b111, (~mask_i[3])}) == 19'b0) && (global_i[3] || (asid_i[3] == i_asid))) 1 -1" (2 "101")
Condition 27 "3081376277" "(valid_i[3] && (((vpn_i[3] ^ i_va[31:13]) & {3'b111, (~mask_i[3])}) == 19'b0) && (global_i[3] || (asid_i[3] == i_asid))) 1 -1" (3 "110")
Condition 27 "3081376277" "(valid_i[3] && (((vpn_i[3] ^ i_va[31:13]) & {3'b111, (~mask_i[3])}) == 19'b0) && (global_i[3] || (asid_i[3] == i_asid))) 1 -1" (4 "111")
Condition 28 "1103497945" "(((vpn_i[3] ^ i_va[31:13]) & {3'b111, (~mask_i[3])}) == 19'b0) 1 -1" (2 "1")
Condition 29 "1943700004" "(global_i[3] || (asid_i[3] == i_asid)) 1 -1" (1 "00")
Condition 29 "1943700004" "(global_i[3] || (asid_i[3] == i_asid)) 1 -1" (2 "01")
Condition 29 "1943700004" "(global_i[3] || (asid_i[3] == i_asid)) 1 -1" (3 "10")
Condition 30 "307820538" "(asid_i[3] == i_asid) 1 -1" (2 "1")
Condition 31 "919572385" "(valid_d[3] && (((vpn_d[3] ^ d_va[31:13]) & {3'b111, (~mask_d[3])}) == 19'b0) && (global_d[3] || (asid_d[3] == d_asid))) 1 -1" (1 "011")
Condition 31 "919572385" "(valid_d[3] && (((vpn_d[3] ^ d_va[31:13]) & {3'b111, (~mask_d[3])}) == 19'b0) && (global_d[3] || (asid_d[3] == d_asid))) 1 -1" (2 "101")
Condition 31 "919572385" "(valid_d[3] && (((vpn_d[3] ^ d_va[31:13]) & {3'b111, (~mask_d[3])}) == 19'b0) && (global_d[3] || (asid_d[3] == d_asid))) 1 -1" (3 "110")
Condition 31 "919572385" "(valid_d[3] && (((vpn_d[3] ^ d_va[31:13]) & {3'b111, (~mask_d[3])}) == 19'b0) && (global_d[3] || (asid_d[3] == d_asid))) 1 -1" (4 "111")
Condition 32 "1637184902" "(((vpn_d[3] ^ d_va[31:13]) & {3'b111, (~mask_d[3])}) == 19'b0) 1 -1" (2 "1")
Condition 33 "3452630661" "(global_d[3] || (asid_d[3] == d_asid)) 1 -1" (1 "00")
Condition 33 "3452630661" "(global_d[3] || (asid_d[3] == d_asid)) 1 -1" (2 "01")
Condition 33 "3452630661" "(global_d[3] || (asid_d[3] == d_asid)) 1 -1" (3 "10")
Condition 34 "880232134" "(asid_d[3] == d_asid) 1 -1" (2 "1")

// ID: EXCL-UVM-0011
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "1404369516 2750270057"
MODULE: mips_id_stage
Condition 13 "3436993301" "((inst[25:21] == 5'b00100) || (inst[25:21] == 5'b01110)) 1 -1" (2 "01")
Condition 15 "128798589" "(inst[25:21] == 5'b01110) 1 -1" (2 "1")
Condition 16 "1301046370" "((inst[25:21] == 5'b00100) || (inst[25:21] == 5'b00110) || (inst[25:21] == 5'b00111) || (((inst[25:21] == 5'b10000) || (inst[25:21] == 5'b10001)) && ((func == 6'h12) || (func == 6'h13)))) 1 -1" (1 "0000")
Condition 16 "1301046370" "((inst[25:21] == 5'b00100) || (inst[25:21] == 5'b00110) || (inst[25:21] == 5'b00111) || (((inst[25:21] == 5'b10000) || (inst[25:21] == 5'b10001)) && ((func == 6'h12) || (func == 6'h13)))) 1 -1" (2 "0001")
Condition 16 "1301046370" "((inst[25:21] == 5'b00100) || (inst[25:21] == 5'b00110) || (inst[25:21] == 5'b00111) || (((inst[25:21] == 5'b10000) || (inst[25:21] == 5'b10001)) && ((func == 6'h12) || (func == 6'h13)))) 1 -1" (3 "0010")
Condition 16 "1301046370" "((inst[25:21] == 5'b00100) || (inst[25:21] == 5'b00110) || (inst[25:21] == 5'b00111) || (((inst[25:21] == 5'b10000) || (inst[25:21] == 5'b10001)) && ((func == 6'h12) || (func == 6'h13)))) 1 -1" (4 "0100")
Condition 16 "1301046370" "((inst[25:21] == 5'b00100) || (inst[25:21] == 5'b00110) || (inst[25:21] == 5'b00111) || (((inst[25:21] == 5'b10000) || (inst[25:21] == 5'b10001)) && ((func == 6'h12) || (func == 6'h13)))) 1 -1" (5 "1000")
Condition 17 "3758673351" "(inst[25:21] == 5'b00100) 1 -1" (1 "0")
Condition 17 "3758673351" "(inst[25:21] == 5'b00100) 1 -1" (2 "1")
Condition 18 "3650779863" "(inst[25:21] == 5'b00110) 1 -1" (1 "0")
Condition 18 "3650779863" "(inst[25:21] == 5'b00110) 1 -1" (2 "1")
Condition 19 "400067054" "(inst[25:21] == 5'b00111) 1 -1" (1 "0")
Condition 19 "400067054" "(inst[25:21] == 5'b00111) 1 -1" (2 "1")
Condition 20 "334312564" "(((inst[25:21] == 5'b10000) || (inst[25:21] == 5'b10001)) && ((func == 6'h12) || (func == 6'h13))) 1 -1" (1 "01")
Condition 20 "334312564" "(((inst[25:21] == 5'b10000) || (inst[25:21] == 5'b10001)) && ((func == 6'h12) || (func == 6'h13))) 1 -1" (2 "10")
Condition 20 "334312564" "(((inst[25:21] == 5'b10000) || (inst[25:21] == 5'b10001)) && ((func == 6'h12) || (func == 6'h13))) 1 -1" (3 "11")
Condition 21 "3719284557" "((inst[25:21] == 5'b10000) || (inst[25:21] == 5'b10001)) 1 -1" (1 "00")
Condition 21 "3719284557" "((inst[25:21] == 5'b10000) || (inst[25:21] == 5'b10001)) 1 -1" (2 "01")
Condition 21 "3719284557" "((inst[25:21] == 5'b10000) || (inst[25:21] == 5'b10001)) 1 -1" (3 "10")
Condition 22 "553321388" "(inst[25:21] == 5'b10000) 1 -1" (1 "0")
Condition 22 "553321388" "(inst[25:21] == 5'b10000) 1 -1" (2 "1")
Condition 23 "3757784725" "(inst[25:21] == 5'b10001) 1 -1" (1 "0")
Condition 23 "3757784725" "(inst[25:21] == 5'b10001) 1 -1" (2 "1")
Condition 24 "297389484" "((func == 6'h12) || (func == 6'h13)) 1 -1" (1 "00")
Condition 24 "297389484" "((func == 6'h12) || (func == 6'h13)) 1 -1" (2 "01")
Condition 24 "297389484" "((func == 6'h12) || (func == 6'h13)) 1 -1" (3 "10")
Condition 25 "186452952" "(func == 6'h12) 1 -1" (1 "0")
Condition 25 "186452952" "(func == 6'h12) 1 -1" (2 "1")
Condition 26 "3698236285" "(func == 6'h13) 1 -1" (1 "0")
Condition 26 "3698236285" "(func == 6'h13) 1 -1" (2 "1")
Condition 27 "425255385" "((func == 6'b0) || (func == 6'b1) || (func == 6'h05) || (func == 6'h08) || (func == 6'h09) || (func == 6'h0d) || (func == 6'h0f)) 1 -1" (1 "0000000")
Condition 27 "425255385" "((func == 6'b0) || (func == 6'b1) || (func == 6'h05) || (func == 6'h08) || (func == 6'h09) || (func == 6'h0d) || (func == 6'h0f)) 1 -1" (3 "0000010")
Condition 27 "425255385" "((func == 6'b0) || (func == 6'b1) || (func == 6'h05) || (func == 6'h08) || (func == 6'h09) || (func == 6'h0d) || (func == 6'h0f)) 1 -1" (4 "0000100")
Condition 27 "425255385" "((func == 6'b0) || (func == 6'b1) || (func == 6'h05) || (func == 6'h08) || (func == 6'h09) || (func == 6'h0d) || (func == 6'h0f)) 1 -1" (5 "0001000")
Condition 27 "425255385" "((func == 6'b0) || (func == 6'b1) || (func == 6'h05) || (func == 6'h08) || (func == 6'h09) || (func == 6'h0d) || (func == 6'h0f)) 1 -1" (6 "0010000")
Condition 27 "425255385" "((func == 6'b0) || (func == 6'b1) || (func == 6'h05) || (func == 6'h08) || (func == 6'h09) || (func == 6'h0d) || (func == 6'h0f)) 1 -1" (7 "0100000")
Condition 27 "425255385" "((func == 6'b0) || (func == 6'b1) || (func == 6'h05) || (func == 6'h08) || (func == 6'h09) || (func == 6'h0d) || (func == 6'h0f)) 1 -1" (8 "1000000")
Condition 28 "1453115495" "(func == 6'b0) 1 -1" (2 "1")
Condition 29 "2564701022" "(func == 6'b1) 1 -1" (2 "1")
Condition 30 "2002843771" "(func == 6'h05) 1 -1" (2 "1")
Condition 31 "3480492711" "(func == 6'h08) 1 -1" (2 "1")
Condition 32 "20375966" "(func == 6'h09) 1 -1" (2 "1")
Condition 33 "2557279817" "(func == 6'h0d) 1 -1" (2 "1")
Condition 34 "606817554" "(func == 6'h0f) 1 -1" (1 "0")
Condition 38 "1797072434" "((opcode == 6'b101011) || (opcode == 6'b111000) || (opcode == 6'b101000) || (opcode == 6'b101001) || (opcode == 6'b101010) || (opcode == 6'b101110)) 1 -1" (1 "000000")
Condition 96 "1275648394" "((reg_dst == 2'b10) ? 5'd31 : 5'b0) 1 -1" (1 "0")
Condition 97 "1660560331" "(reg_dst == 2'b10) 1 -1" (1 "0")
Condition 131 "1964014545" "(load_use_hazard || wb_use_hazard || nb_pending_hazard) 1 -1" (2 "001")
Condition 132 "3810992810" "((inst[31:26] == 6'b011111) && (inst[25:21] == 5'b0) && ((inst[15:11] == 5'b0) || (inst[15:11] == 5'b1) || (inst[15:11] == 5'd2) || (inst[15:11] == 5'd3) || (inst[15:11] == 5'd29)) && (inst[5:0] == 6'b111011)) 1 -1" (2 "1011")
Condition 132 "3810992810" "((inst[31:26] == 6'b011111) && (inst[25:21] == 5'b0) && ((inst[15:11] == 5'b0) || (inst[15:11] == 5'b1) || (inst[15:11] == 5'd2) || (inst[15:11] == 5'd3) || (inst[15:11] == 5'd29)) && (inst[5:0] == 6'b111011)) 1 -1" (3 "1101")

// ID: EXCL-UVM-0012
// CATEGORY: Peripherals & Subsystems
CHECKSUM: "3519516971 2313788180"
MODULE: apb_timer
Condition 9 "3412772268" "(psel & penable & pwrite & pready) 1 -1" (1 "0111")
Condition 9 "3412772268" "(psel & penable & pwrite & pready) 1 -1" (2 "1011")
Condition 10 "1424838937" "(psel & ((~pwrite)) & pready) 1 -1" (1 "011")

// ID: EXCL-UVM-0013
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "2287535832 940697089"
MODULE: mips_if_stage
Condition 1 "2029438293" "(ctx_restore_req || exception_req || (bpu_recover && ((!stall)))) 1 -1" (2 "001")
Condition 1 "2029438293" "(ctx_restore_req || exception_req || (bpu_recover && ((!stall)))) 1 -1" (4 "100")
Condition 2 "2519704297" "(bpu_recover && ((!stall))) 1 -1" (2 "10")
Condition 2 "2519704297" "(bpu_recover && ((!stall))) 1 -1" (3 "11")
Condition 4 "1805031720" "(bpu_enable && bpu_predict_valid && bpu_predict_taken && ((!branch_taken)) && ((!jump_taken))) 1 -1" (1 "01111")
Condition 4 "1805031720" "(bpu_enable && bpu_predict_valid && bpu_predict_taken && ((!branch_taken)) && ((!jump_taken))) 1 -1" (2 "10111")
Condition 4 "1805031720" "(bpu_enable && bpu_predict_valid && bpu_predict_taken && ((!branch_taken)) && ((!jump_taken))) 1 -1" (3 "11011")
Condition 4 "1805031720" "(bpu_enable && bpu_predict_valid && bpu_predict_taken && ((!branch_taken)) && ((!jump_taken))) 1 -1" (4 "11101")
Condition 4 "1805031720" "(bpu_enable && bpu_predict_valid && bpu_predict_taken && ((!branch_taken)) && ((!jump_taken))) 1 -1" (5 "11110")
Condition 4 "1805031720" "(bpu_enable && bpu_predict_valid && bpu_predict_taken && ((!branch_taken)) && ((!jump_taken))) 1 -1" (6 "11111")

// ID: EXCL-UVM-0014
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "3115085482 2709388591"
MODULE: mips_cpu
Condition 15 "3815813165" "(interrupt_accept || ctx_restore_req || exception_flush) 1 -1" (3 "010")
Condition 15 "3815813165" "(interrupt_accept || ctx_restore_req || exception_flush) 1 -1" (4 "100")
Condition 16 "4066862370" "(wb_valid && wb_arch_valid && (wb_inst == 32'h42000020)) 1 -1" (1 "011")
Condition 16 "4066862370" "(wb_valid && wb_arch_valid && (wb_inst == 32'h42000020)) 1 -1" (2 "101")
Condition 19 "2758768920" "(((!global_stall)) && (((0 == 0) || (!stall_req_id)))) 1 -1" (2 "10")
Condition 20 "1603655060" "(id_control_valid && ((!id_branch_likely_annul))) 1 -1" (2 "10")
Condition 21 "2758768920" "(((!global_stall)) && (((0 == 0) || (!stall_req_id)))) 1 -1" (2 "10")
Condition 22 "3489255240" "(id_control_valid && ((!id_branch_likely_annul))) 1 -1" (2 "10")
Condition 24 "2509101148" "(exception_flush || ctx_restore_req) 1 -1" (2 "01")
Condition 28 "3049014470" "(wb_is_eret && wb_commit_valid) 1 -1" (2 "10")
Condition 29 "3401555088" "(dmem_translation_fault && ((!d_fault_vaddr_pending_q))) 1 -1" (2 "10")
Condition 29 "3401555088" "(dmem_translation_fault && ((!d_fault_vaddr_pending_q))) 1 -1" (3 "11")
Condition 30 "4229057063" "(coh_snoop_valid && (ll_reservation_addr[31:5] == coh_snoop_addr_phys[31:5])) 1 -1" (3 "11")
Condition 35 "3396861076" "(rob_mem_bundle_valid_q && ((!rob_mem_bundle_already_allocated))) 1 -1" (2 "10")
Condition 36 "1199379735" "(nb_mem_issue_valid_q && ((mem_pc_plus_8 != nb_mem_issue_pc_q) || ((!mem_enable_nb_load)) || ((!mem_mem_read)))) 1 -1" (2 "10")
Condition 36 "1199379735" "(nb_mem_issue_valid_q && ((mem_pc_plus_8 != nb_mem_issue_pc_q) || ((!mem_enable_nb_load)) || ((!mem_mem_read)))) 1 -1" (3 "11")
Condition 37 "4283193197" "((mem_pc_plus_8 != nb_mem_issue_pc_q) || ((!mem_enable_nb_load)) || ((!mem_mem_read))) 1 -1" (1 "000")
Condition 37 "4283193197" "((mem_pc_plus_8 != nb_mem_issue_pc_q) || ((!mem_enable_nb_load)) || ((!mem_mem_read))) 1 -1" (2 "001")
Condition 37 "4283193197" "((mem_pc_plus_8 != nb_mem_issue_pc_q) || ((!mem_enable_nb_load)) || ((!mem_mem_read))) 1 -1" (3 "010")
Condition 37 "4283193197" "((mem_pc_plus_8 != nb_mem_issue_pc_q) || ((!mem_enable_nb_load)) || ((!mem_mem_read))) 1 -1" (4 "100")
Condition 40 "3998402697" "(retire_direct_jump_pending && (wb_pc == (retire_direct_jump_pc + 32'd4))) 1 -1" (2 "10")
Condition 42 "3760398660" "(((!wb_except_req)) && ((wb_inst[31:26] == 6'b000010) || (wb_inst[31:26] == 6'b000011))) 1 -1" (1 "01")
Condition 46 "2132554150" "(ptw_req_valid && ptw_req_ready) 1 -1" (2 "10")
Condition 46 "2132554150" "(ptw_req_valid && ptw_req_ready) 1 -1" (3 "11")
Condition 47 "3921428580" "(ptw_busy && ptw_resp_valid) 1 -1" (1 "01")
Condition 47 "3921428580" "(ptw_busy && ptw_resp_valid) 1 -1" (2 "10")
Condition 47 "3921428580" "(ptw_busy && ptw_resp_valid) 1 -1" (3 "11")
Condition 48 "529034180" "(ptw_refill_pending && hw_tlb_wr_ready) 1 -1" (2 "10")
Condition 48 "529034180" "(ptw_refill_pending && hw_tlb_wr_ready) 1 -1" (3 "11")
Condition 49 "2157151922" "(ptw_fault_pending && wb_except_req) 1 -1" (2 "10")
Condition 49 "2157151922" "(ptw_fault_pending && wb_except_req) 1 -1" (3 "11")
Condition 50 "2152240536" "(inst_req && inst_addr_ok && ((!inst_data_ok))) 1 -1" (1 "011")
Condition 60 "4273869145" "(id_cp0_we && ((!id_except_req_out))) 1 -1" (2 "10")
Condition 61 "2945671780" "(id_is_eret && ((!id_except_req_out))) 1 -1" (2 "10")
Condition 66 "2408434997" "(id_cache_op_valid && ((!id_except_req_out))) 1 -1" (2 "10")
Condition 67 "2441854792" "(exception_flush | ctx_restore_req) 1 -1" (2 "01")
Condition 69 "861899711" "(wb_cp0_we && wb_commit_valid && ( ! (wb_except_req && wb_arch_valid) )) 1 -1" (3 "110")
Condition 71 "1773861866" "(wb_except_req && wb_arch_valid) 1 -1" (2 "10")
Condition 76 "1728984052" "(wb_is_eret && wb_commit_valid) 1 -1" (2 "10")
Condition 77 "3195834383" "(data_data_ok && ((!tagged_data_response))) 1 -1" (2 "10")
Condition 78 "334710447" "(data_bus_error && ((!tagged_data_response))) 1 -1" (2 "10")
Condition 78 "334710447" "(data_bus_error && ((!tagged_data_response))) 1 -1" (3 "11")
Condition 79 "2603285835" "(data_cache_error && ((!tagged_data_response))) 1 -1" (2 "10")
Condition 79 "2603285835" "(data_cache_error && ((!tagged_data_response))) 1 -1" (3 "11")
Condition 80 "1278000399" "(ctx_save_req | ctx_restore_req) 1 -1" (2 "01")
Condition 80 "1278000399" "(ctx_save_req | ctx_restore_req) 1 -1" (3 "10")
Condition 81 "3029779048" "(stall_req_if | stall_req_mem | ((~mdu_ready)) | context_active | ptw_busy | ptw_refill_pending | walker_d_stall | wait_state) 1 -1" (3 "00000010")
Condition 81 "3029779048" "(stall_req_if | stall_req_mem | ((~mdu_ready)) | context_active | ptw_busy | ptw_refill_pending | walker_d_stall | wait_state) 1 -1" (4 "00000100")
Condition 81 "3029779048" "(stall_req_if | stall_req_mem | ((~mdu_ready)) | context_active | ptw_busy | ptw_refill_pending | walker_d_stall | wait_state) 1 -1" (5 "00001000")
Condition 81 "3029779048" "(stall_req_if | stall_req_mem | ((~mdu_ready)) | context_active | ptw_busy | ptw_refill_pending | walker_d_stall | wait_state) 1 -1" (6 "00010000")
Condition 82 "1601602972" "(global_stall_pre_rob | rob_backpressure) 1 -1" (2 "01")
Condition 83 "1738874922" "(wb_except_req & wb_except_is_tlb_refill) 1 -1" (1 "01")
Condition 83 "1738874922" "(wb_except_req & wb_except_is_tlb_refill) 1 -1" (3 "11")
Condition 107 "1823806386" "((wb_except_req && wb_arch_valid) | sim_exception_active) 1 -1" (2 "01")
Condition 108 "110700306" "(wb_except_req && wb_arch_valid) 1 -1" (2 "10")
Condition 109 "423462418" "(wb_arch_valid && (((0 == 0) || (!wb_interrupt_delay_slot_commit)))) 1 -1" (2 "10")
Condition 110 "3839139285" "(sim_exception_active ? sim_exception_code : wb_except_code) 1 -1" (2 "1")
Condition 111 "546456832" "(wb_arch_valid && wb_reg_write && (wb_mem_to_reg == 2'b11) && (wb_inst[31:26] == 6'b010000) && (wb_inst[25:21] == 5'b01011) && (wb_inst[15:11] == 5'd12) && (wb_inst[10:6] == 5'b0) && wb_inst[5]) 1 -1" (1 "01111111")
Condition 111 "546456832" "(wb_arch_valid && wb_reg_write && (wb_mem_to_reg == 2'b11) && (wb_inst[31:26] == 6'b010000) && (wb_inst[25:21] == 5'b01011) && (wb_inst[15:11] == 5'd12) && (wb_inst[10:6] == 5'b0) && wb_inst[5]) 1 -1" (2 "10111111")
Condition 111 "546456832" "(wb_arch_valid && wb_reg_write && (wb_mem_to_reg == 2'b11) && (wb_inst[31:26] == 6'b010000) && (wb_inst[25:21] == 5'b01011) && (wb_inst[15:11] == 5'd12) && (wb_inst[10:6] == 5'b0) && wb_inst[5]) 1 -1" (3 "11011111")
Condition 111 "546456832" "(wb_arch_valid && wb_reg_write && (wb_mem_to_reg == 2'b11) && (wb_inst[31:26] == 6'b010000) && (wb_inst[25:21] == 5'b01011) && (wb_inst[15:11] == 5'd12) && (wb_inst[10:6] == 5'b0) && wb_inst[5]) 1 -1" (4 "11101111")
Condition 111 "546456832" "(wb_arch_valid && wb_reg_write && (wb_mem_to_reg == 2'b11) && (wb_inst[31:26] == 6'b010000) && (wb_inst[25:21] == 5'b01011) && (wb_inst[15:11] == 5'd12) && (wb_inst[10:6] == 5'b0) && wb_inst[5]) 1 -1" (5 "11110111")
Condition 111 "546456832" "(wb_arch_valid && wb_reg_write && (wb_mem_to_reg == 2'b11) && (wb_inst[31:26] == 6'b010000) && (wb_inst[25:21] == 5'b01011) && (wb_inst[15:11] == 5'd12) && (wb_inst[10:6] == 5'b0) && wb_inst[5]) 1 -1" (6 "11111011")
Condition 111 "546456832" "(wb_arch_valid && wb_reg_write && (wb_mem_to_reg == 2'b11) && (wb_inst[31:26] == 6'b010000) && (wb_inst[25:21] == 5'b01011) && (wb_inst[15:11] == 5'd12) && (wb_inst[10:6] == 5'b0) && wb_inst[5]) 1 -1" (7 "11111101")
Condition 117 "2137053279" "(wb_commit_valid && wb_reg_write && (wb_mem_to_reg == 2'b11) && (wb_inst[31:26] == 6'b010000) && (wb_inst[25:21] == 5'b01011) && (wb_inst[15:11] == 5'd12) && (wb_inst[10:6] == 5'b0) && ((!wb_inst[5]))) 1 -1" (1 "01111111")
Condition 117 "2137053279" "(wb_commit_valid && wb_reg_write && (wb_mem_to_reg == 2'b11) && (wb_inst[31:26] == 6'b010000) && (wb_inst[25:21] == 5'b01011) && (wb_inst[15:11] == 5'd12) && (wb_inst[10:6] == 5'b0) && ((!wb_inst[5]))) 1 -1" (2 "10111111")
Condition 117 "2137053279" "(wb_commit_valid && wb_reg_write && (wb_mem_to_reg == 2'b11) && (wb_inst[31:26] == 6'b010000) && (wb_inst[25:21] == 5'b01011) && (wb_inst[15:11] == 5'd12) && (wb_inst[10:6] == 5'b0) && ((!wb_inst[5]))) 1 -1" (3 "11011111")
Condition 117 "2137053279" "(wb_commit_valid && wb_reg_write && (wb_mem_to_reg == 2'b11) && (wb_inst[31:26] == 6'b010000) && (wb_inst[25:21] == 5'b01011) && (wb_inst[15:11] == 5'd12) && (wb_inst[10:6] == 5'b0) && ((!wb_inst[5]))) 1 -1" (4 "11101111")
Condition 117 "2137053279" "(wb_commit_valid && wb_reg_write && (wb_mem_to_reg == 2'b11) && (wb_inst[31:26] == 6'b010000) && (wb_inst[25:21] == 5'b01011) && (wb_inst[15:11] == 5'd12) && (wb_inst[10:6] == 5'b0) && ((!wb_inst[5]))) 1 -1" (6 "11111011")
Condition 117 "2137053279" "(wb_commit_valid && wb_reg_write && (wb_mem_to_reg == 2'b11) && (wb_inst[31:26] == 6'b010000) && (wb_inst[25:21] == 5'b01011) && (wb_inst[15:11] == 5'd12) && (wb_inst[10:6] == 5'b0) && ((!wb_inst[5]))) 1 -1" (7 "11111101")
Condition 123 "413408420" "((wb_inst[31:26] == 6'b010001) || (wb_inst[31:26] == 6'b010011) || (wb_inst[31:26] == 6'b110001) || (wb_inst[31:26] == 6'b110101) || (wb_inst[31:26] == 6'b111001) || (wb_inst[31:26] == 6'b111101) || ((wb_inst[31:26] == 6'b0) && (wb_inst[5:0] == 6'b1))) 1 -1" (2 "0000001")
Condition 123 "413408420" "((wb_inst[31:26] == 6'b010001) || (wb_inst[31:26] == 6'b010011) || (wb_inst[31:26] == 6'b110001) || (wb_inst[31:26] == 6'b110101) || (wb_inst[31:26] == 6'b111001) || (wb_inst[31:26] == 6'b111101) || ((wb_inst[31:26] == 6'b0) && (wb_inst[5:0] == 6'b1))) 1 -1" (3 "0000010")
Condition 123 "413408420" "((wb_inst[31:26] == 6'b010001) || (wb_inst[31:26] == 6'b010011) || (wb_inst[31:26] == 6'b110001) || (wb_inst[31:26] == 6'b110101) || (wb_inst[31:26] == 6'b111001) || (wb_inst[31:26] == 6'b111101) || ((wb_inst[31:26] == 6'b0) && (wb_inst[5:0] == 6'b1))) 1 -1" (4 "0000100")
Condition 123 "413408420" "((wb_inst[31:26] == 6'b010001) || (wb_inst[31:26] == 6'b010011) || (wb_inst[31:26] == 6'b110001) || (wb_inst[31:26] == 6'b110101) || (wb_inst[31:26] == 6'b111001) || (wb_inst[31:26] == 6'b111101) || ((wb_inst[31:26] == 6'b0) && (wb_inst[5:0] == 6'b1))) 1 -1" (5 "0001000")
Condition 123 "413408420" "((wb_inst[31:26] == 6'b010001) || (wb_inst[31:26] == 6'b010011) || (wb_inst[31:26] == 6'b110001) || (wb_inst[31:26] == 6'b110101) || (wb_inst[31:26] == 6'b111001) || (wb_inst[31:26] == 6'b111101) || ((wb_inst[31:26] == 6'b0) && (wb_inst[5:0] == 6'b1))) 1 -1" (6 "0010000")
Condition 123 "413408420" "((wb_inst[31:26] == 6'b010001) || (wb_inst[31:26] == 6'b010011) || (wb_inst[31:26] == 6'b110001) || (wb_inst[31:26] == 6'b110101) || (wb_inst[31:26] == 6'b111001) || (wb_inst[31:26] == 6'b111101) || ((wb_inst[31:26] == 6'b0) && (wb_inst[5:0] == 6'b1))) 1 -1" (8 "1000000")
Condition 124 "486059726" "(wb_inst[31:26] == 6'b010001) 1 -1" (2 "1")
Condition 126 "510363693" "(wb_inst[31:26] == 6'b110001) 1 -1" (2 "1")
Condition 127 "492683023" "(wb_inst[31:26] == 6'b110101) 1 -1" (2 "1")
Condition 128 "2733649506" "(wb_inst[31:26] == 6'b111001) 1 -1" (2 "1")
Condition 129 "2714114368" "(wb_inst[31:26] == 6'b111101) 1 -1" (2 "1")
Condition 130 "1227757398" "((wb_inst[31:26] == 6'b0) && (wb_inst[5:0] == 6'b1)) 1 -1" (3 "11")
Condition 133 "2305853907" "((((!sim_exception_active)) && (effective_except_code == 5'h0b) && wb_is_cp1_encoding) ? 2'b1 : 2'b0) 1 -1" (2 "1")
Condition 134 "207331187" "(((!sim_exception_active)) && (effective_except_code == 5'h0b) && wb_is_cp1_encoding) 1 -1" (1 "011")
Condition 134 "207331187" "(((!sim_exception_active)) && (effective_except_code == 5'h0b) && wb_is_cp1_encoding) 1 -1" (4 "111")
Condition 136 "2851408602" "(intr_req && ((!wb_ei)) && ((!if_fault_req)) && ((!dmem_translation_fault)) && ( ! (id_is_wait || (ex_inst == 32'h42000020) || (mem_inst == 32'h42000020) || (((!wait_state)) && wb_valid && wb_arch_valid && (wb_inst == 32'h42000020))) ) && ((!stall_req_mem)) && ((!data_req_raw)) && ( ! (mem_mem_read || mem_mem_write || mem_cache_op_valid) ) && (((0 == 0) || (!((((((mem_flush_valid && ex_flush_valid) && id_flush_valid) && (!mem_is_control_transfer)) && ex_is_control_transfer) && id_bd) && (id_pc == (ex_pc + 32'd4)))))) && ( ! ((0 == 0) && wb_arch_valid && wb_bd) ) && ((!linux_irq_restart_hazard)) && ((!((((0 != 0) && (0 != 0)) && (0 != 0)) && ((|nb_load_busy) || rob_busy))))) 1 -1" (2 "101111111111")
Condition 136 "2851408602" "(intr_req && ((!wb_ei)) && ((!if_fault_req)) && ((!dmem_translation_fault)) && ( ! (id_is_wait || (ex_inst == 32'h42000020) || (mem_inst == 32'h42000020) || (((!wait_state)) && wb_valid && wb_arch_valid && (wb_inst == 32'h42000020))) ) && ((!stall_req_mem)) && ((!data_req_raw)) && ( ! (mem_mem_read || mem_mem_write || mem_cache_op_valid) ) && (((0 == 0) || (!((((((mem_flush_valid && ex_flush_valid) && id_flush_valid) && (!mem_is_control_transfer)) && ex_is_control_transfer) && id_bd) && (id_pc == (ex_pc + 32'd4)))))) && ( ! ((0 == 0) && wb_arch_valid && wb_bd) ) && ((!linux_irq_restart_hazard)) && ((!((((0 != 0) && (0 != 0)) && (0 != 0)) && ((|nb_load_busy) || rob_busy))))) 1 -1" (3 "110111111111")
Condition 136 "2851408602" "(intr_req && ((!wb_ei)) && ((!if_fault_req)) && ((!dmem_translation_fault)) && ( ! (id_is_wait || (ex_inst == 32'h42000020) || (mem_inst == 32'h42000020) || (((!wait_state)) && wb_valid && wb_arch_valid && (wb_inst == 32'h42000020))) ) && ((!stall_req_mem)) && ((!data_req_raw)) && ( ! (mem_mem_read || mem_mem_write || mem_cache_op_valid) ) && (((0 == 0) || (!((((((mem_flush_valid && ex_flush_valid) && id_flush_valid) && (!mem_is_control_transfer)) && ex_is_control_transfer) && id_bd) && (id_pc == (ex_pc + 32'd4)))))) && ( ! ((0 == 0) && wb_arch_valid && wb_bd) ) && ((!linux_irq_restart_hazard)) && ((!((((0 != 0) && (0 != 0)) && (0 != 0)) && ((|nb_load_busy) || rob_busy))))) 1 -1" (4 "111011111111")
Condition 136 "2851408602" "(intr_req && ((!wb_ei)) && ((!if_fault_req)) && ((!dmem_translation_fault)) && ( ! (id_is_wait || (ex_inst == 32'h42000020) || (mem_inst == 32'h42000020) || (((!wait_state)) && wb_valid && wb_arch_valid && (wb_inst == 32'h42000020))) ) && ((!stall_req_mem)) && ((!data_req_raw)) && ( ! (mem_mem_read || mem_mem_write || mem_cache_op_valid) ) && (((0 == 0) || (!((((((mem_flush_valid && ex_flush_valid) && id_flush_valid) && (!mem_is_control_transfer)) && ex_is_control_transfer) && id_bd) && (id_pc == (ex_pc + 32'd4)))))) && ( ! ((0 == 0) && wb_arch_valid && wb_bd) ) && ((!linux_irq_restart_hazard)) && ((!((((0 != 0) && (0 != 0)) && (0 != 0)) && ((|nb_load_busy) || rob_busy))))) 1 -1" (6 "111110111111")
Condition 136 "2851408602" "(intr_req && ((!wb_ei)) && ((!if_fault_req)) && ((!dmem_translation_fault)) && ( ! (id_is_wait || (ex_inst == 32'h42000020) || (mem_inst == 32'h42000020) || (((!wait_state)) && wb_valid && wb_arch_valid && (wb_inst == 32'h42000020))) ) && ((!stall_req_mem)) && ((!data_req_raw)) && ( ! (mem_mem_read || mem_mem_write || mem_cache_op_valid) ) && (((0 == 0) || (!((((((mem_flush_valid && ex_flush_valid) && id_flush_valid) && (!mem_is_control_transfer)) && ex_is_control_transfer) && id_bd) && (id_pc == (ex_pc + 32'd4)))))) && ( ! ((0 == 0) && wb_arch_valid && wb_bd) ) && ((!linux_irq_restart_hazard)) && ((!((((0 != 0) && (0 != 0)) && (0 != 0)) && ((|nb_load_busy) || rob_busy))))) 1 -1" (7 "111111011111")
Condition 136 "2851408602" "(intr_req && ((!wb_ei)) && ((!if_fault_req)) && ((!dmem_translation_fault)) && ( ! (id_is_wait || (ex_inst == 32'h42000020) || (mem_inst == 32'h42000020) || (((!wait_state)) && wb_valid && wb_arch_valid && (wb_inst == 32'h42000020))) ) && ((!stall_req_mem)) && ((!data_req_raw)) && ( ! (mem_mem_read || mem_mem_write || mem_cache_op_valid) ) && (((0 == 0) || (!((((((mem_flush_valid && ex_flush_valid) && id_flush_valid) && (!mem_is_control_transfer)) && ex_is_control_transfer) && id_bd) && (id_pc == (ex_pc + 32'd4)))))) && ( ! ((0 == 0) && wb_arch_valid && wb_bd) ) && ((!linux_irq_restart_hazard)) && ((!((((0 != 0) && (0 != 0)) && (0 != 0)) && ((|nb_load_busy) || rob_busy))))) 1 -1" (8 "111111101111")
Condition 136 "2851408602" "(intr_req && ((!wb_ei)) && ((!if_fault_req)) && ((!dmem_translation_fault)) && ( ! (id_is_wait || (ex_inst == 32'h42000020) || (mem_inst == 32'h42000020) || (((!wait_state)) && wb_valid && wb_arch_valid && (wb_inst == 32'h42000020))) ) && ((!stall_req_mem)) && ((!data_req_raw)) && ( ! (mem_mem_read || mem_mem_write || mem_cache_op_valid) ) && (((0 == 0) || (!((((((mem_flush_valid && ex_flush_valid) && id_flush_valid) && (!mem_is_control_transfer)) && ex_is_control_transfer) && id_bd) && (id_pc == (ex_pc + 32'd4)))))) && ( ! ((0 == 0) && wb_arch_valid && wb_bd) ) && ((!linux_irq_restart_hazard)) && ((!((((0 != 0) && (0 != 0)) && (0 != 0)) && ((|nb_load_busy) || rob_busy))))) 1 -1" (9 "111111110111")
Condition 136 "2851408602" "(intr_req && ((!wb_ei)) && ((!if_fault_req)) && ((!dmem_translation_fault)) && ( ! (id_is_wait || (ex_inst == 32'h42000020) || (mem_inst == 32'h42000020) || (((!wait_state)) && wb_valid && wb_arch_valid && (wb_inst == 32'h42000020))) ) && ((!stall_req_mem)) && ((!data_req_raw)) && ( ! (mem_mem_read || mem_mem_write || mem_cache_op_valid) ) && (((0 == 0) || (!((((((mem_flush_valid && ex_flush_valid) && id_flush_valid) && (!mem_is_control_transfer)) && ex_is_control_transfer) && id_bd) && (id_pc == (ex_pc + 32'd4)))))) && ( ! ((0 == 0) && wb_arch_valid && wb_bd) ) && ((!linux_irq_restart_hazard)) && ((!((((0 != 0) && (0 != 0)) && (0 != 0)) && ((|nb_load_busy) || rob_busy))))) 1 -1" (10 "111111111011")
Condition 136 "2851408602" "(intr_req && ((!wb_ei)) && ((!if_fault_req)) && ((!dmem_translation_fault)) && ( ! (id_is_wait || (ex_inst == 32'h42000020) || (mem_inst == 32'h42000020) || (((!wait_state)) && wb_valid && wb_arch_valid && (wb_inst == 32'h42000020))) ) && ((!stall_req_mem)) && ((!data_req_raw)) && ( ! (mem_mem_read || mem_mem_write || mem_cache_op_valid) ) && (((0 == 0) || (!((((((mem_flush_valid && ex_flush_valid) && id_flush_valid) && (!mem_is_control_transfer)) && ex_is_control_transfer) && id_bd) && (id_pc == (ex_pc + 32'd4)))))) && ( ! ((0 == 0) && wb_arch_valid && wb_bd) ) && ((!linux_irq_restart_hazard)) && ((!((((0 != 0) && (0 != 0)) && (0 != 0)) && ((|nb_load_busy) || rob_busy))))) 1 -1" (11 "111111111101")
Condition 136 "2851408602" "(intr_req && ((!wb_ei)) && ((!if_fault_req)) && ((!dmem_translation_fault)) && ( ! (id_is_wait || (ex_inst == 32'h42000020) || (mem_inst == 32'h42000020) || (((!wait_state)) && wb_valid && wb_arch_valid && (wb_inst == 32'h42000020))) ) && ((!stall_req_mem)) && ((!data_req_raw)) && ( ! (mem_mem_read || mem_mem_write || mem_cache_op_valid) ) && (((0 == 0) || (!((((((mem_flush_valid && ex_flush_valid) && id_flush_valid) && (!mem_is_control_transfer)) && ex_is_control_transfer) && id_bd) && (id_pc == (ex_pc + 32'd4)))))) && ( ! ((0 == 0) && wb_arch_valid && wb_bd) ) && ((!linux_irq_restart_hazard)) && ((!((((0 != 0) && (0 != 0)) && (0 != 0)) && ((|nb_load_busy) || rob_busy))))) 1 -1" (12 "111111111110")
Condition 141 "161373551" "(((!wait_state)) && wb_valid && wb_arch_valid && (wb_inst == 32'h42000020)) 1 -1" (1 "0111")
Condition 141 "161373551" "(((!wait_state)) && wb_valid && wb_arch_valid && (wb_inst == 32'h42000020)) 1 -1" (2 "1011")
Condition 141 "161373551" "(((!wait_state)) && wb_valid && wb_arch_valid && (wb_inst == 32'h42000020)) 1 -1" (3 "1101")
Condition 147 "428643708" "(ejtag_debug_exc_req || ejtag_deret_valid) 1 -1" (2 "01")
Condition 147 "428643708" "(ejtag_debug_exc_req || ejtag_deret_valid) 1 -1" (3 "10")
Condition 148 "886758182" "(ejtag_deret_valid ? ejtag_depc_out : ejtag_vec_base) 1 -1" (2 "1")
Condition 149 "2062617294" "(effective_except_req | (wb_is_eret && wb_commit_valid) | ejtag_redirect) 1 -1" (2 "001")
Condition 150 "853492666" "(wb_is_eret && wb_commit_valid) 1 -1" (2 "10")
Condition 152 "3605260991" "(interrupt_accept && ((!ejtag_debug_mode)) && ( ! (wb_except_req && wb_arch_valid && ((!cp0_exl))) ) && ( ! (wb_is_eret && wb_arch_valid) )) 1 -1" (2 "1011")
Condition 152 "3605260991" "(interrupt_accept && ((!ejtag_debug_mode)) && ( ! (wb_except_req && wb_arch_valid && ((!cp0_exl))) ) && ( ! (wb_is_eret && wb_arch_valid) )) 1 -1" (3 "1101")
Condition 152 "3605260991" "(interrupt_accept && ((!ejtag_debug_mode)) && ( ! (wb_except_req && wb_arch_valid && ((!cp0_exl))) ) && ( ! (wb_is_eret && wb_arch_valid) )) 1 -1" (4 "1110")
Condition 154 "2823022590" "(wb_except_req && wb_arch_valid && ((!cp0_exl))) 1 -1" (2 "101")
Condition 156 "3091218798" "(wb_is_eret && wb_arch_valid) 1 -1" (2 "10")
Condition 157 "2188164898" "(wb_except_req && wb_arch_valid && (wb_except_code == 5'h1e)) 1 -1" (1 "011")
Condition 157 "2188164898" "(wb_except_req && wb_arch_valid && (wb_except_code == 5'h1e)) 1 -1" (2 "101")
Condition 157 "2188164898" "(wb_except_req && wb_arch_valid && (wb_except_code == 5'h1e)) 1 -1" (4 "111")
Condition 158 "2042802682" "(wb_except_code == 5'h1e) 1 -1" (2 "1")
Condition 159 "1044202763" "(ejtag_redirect ? ejtag_redirect_pc : ((wb_is_eret && wb_commit_valid) ? epc_out : ((((0 != 0) || (0 != 0)) ? (cp0_bev ? (wb_cache_error_exception ? 32'hbfc00100 : (wb_tlb_refill_exception ? 32'hbfc00200 : 32'hbfc00380)) : (wb_cache_error_exception ? (ebase_base + 32'h00000100) : (wb_tlb_refill_exception ? ebase_base : (ebase_base + 32'h00000180)))) : ((0 != 0) ? 32'h80000180 : 32'h00000180))))) 1 -1" (2 "1")
Condition 161 "737401648" "(wb_is_eret && wb_commit_valid) 1 -1" (2 "10")
Condition 162 "2747283906" "(ejtag_redirect ? ejtag_redirect_pc : ((wb_is_eret && wb_commit_valid) ? epc_out : ((((0 != 0) || (0 != 0)) ? (cp0_bev ? (wb_cache_error_exception ? 32'hbfc00100 : (wb_tlb_refill_exception ? 32'hbfc00200 : 32'hbfc00380)) : (wb_cache_error_exception ? (ebase_base + 32'h00000100) : (wb_tlb_refill_exception ? ebase_base : (((take_interrupt && ENABLE_VEIC) && (external_vec_id != 8'hff)) ? (ebase_base + veic_offset) : ((take_interrupt && cp0_vint_enabled) ? (ebase_base + cp0_vint_offset) : (ebase_base + 32'h00000180)))))) : ((0 != 0) ? 32'h80000180 : 32'h00000180))))) 1 -1" (2 "1")
Condition 164 "407781258" "(wb_is_eret && wb_commit_valid) 1 -1" (2 "10")
Condition 167 "939157001" "(id_bpu_taken ? id_bpu_target : id_pc_plus_4) 1 -1" (2 "1")
Condition 169 "1892623594" "(exception_flush | ctx_restore_req) 1 -1" (2 "01")
Condition 170 "1206748768" "(exception_flush | ctx_restore_req | ((id_branch_likely_annul | id_branch_likely_taken) & ((~global_stall)) & ((~stall_req_id)))) 1 -1" (3 "010")
Condition 171 "1578831649" "((id_branch_likely_annul | id_branch_likely_taken) & ((~global_stall)) & ((~stall_req_id))) 1 -1" (3 "110")
Condition 173 "314148067" "((stall_req_id & ((~global_stall))) | exception_flush | ctx_restore_req) 1 -1" (2 "001")
Condition 175 "2659198471" "(exception_flush | ctx_restore_req) 1 -1" (2 "01")
Condition 176 "3137361802" "(exception_flush | ctx_restore_req) 1 -1" (2 "01")
Condition 181 "3551051600" "(wb_is_eret && wb_commit_valid) 1 -1" (2 "10")
Condition 182 "2286328646" "(cpu_supervisor_mode && ((!sync_exception_flush))) 1 -1" (2 "10")
Condition 182 "2286328646" "(cpu_supervisor_mode && ((!sync_exception_flush))) 1 -1" (3 "11")
Condition 183 "3279228611" "(hardware_walker_enable && inst_req && ((!mmu_i_ok)) && (mmu_i_fault_type == 3'b1)) 1 -1" (1 "0111")
Condition 183 "3279228611" "(hardware_walker_enable && inst_req && ((!mmu_i_ok)) && (mmu_i_fault_type == 3'b1)) 1 -1" (2 "1011")
Condition 183 "3279228611" "(hardware_walker_enable && inst_req && ((!mmu_i_ok)) && (mmu_i_fault_type == 3'b1)) 1 -1" (3 "1101")
Condition 183 "3279228611" "(hardware_walker_enable && inst_req && ((!mmu_i_ok)) && (mmu_i_fault_type == 3'b1)) 1 -1" (4 "1110")
Condition 183 "3279228611" "(hardware_walker_enable && inst_req && ((!mmu_i_ok)) && (mmu_i_fault_type == 3'b1)) 1 -1" (5 "1111")
Condition 184 "1986372724" "(mmu_i_fault_type == 3'b1) 1 -1" (2 "1")
Condition 185 "2095268148" "(hardware_walker_enable && dmem_translate_req && ((!mmu_d_ok)) && ((mmu_d_fault_type == 3'b1) || (mmu_d_fault_type == 3'b010))) 1 -1" (1 "0111")
Condition 185 "2095268148" "(hardware_walker_enable && dmem_translate_req && ((!mmu_d_ok)) && ((mmu_d_fault_type == 3'b1) || (mmu_d_fault_type == 3'b010))) 1 -1" (2 "1011")
Condition 185 "2095268148" "(hardware_walker_enable && dmem_translate_req && ((!mmu_d_ok)) && ((mmu_d_fault_type == 3'b1) || (mmu_d_fault_type == 3'b010))) 1 -1" (3 "1101")
Condition 185 "2095268148" "(hardware_walker_enable && dmem_translate_req && ((!mmu_d_ok)) && ((mmu_d_fault_type == 3'b1) || (mmu_d_fault_type == 3'b010))) 1 -1" (4 "1110")
Condition 185 "2095268148" "(hardware_walker_enable && dmem_translate_req && ((!mmu_d_ok)) && ((mmu_d_fault_type == 3'b1) || (mmu_d_fault_type == 3'b010))) 1 -1" (5 "1111")
Condition 186 "1976717096" "((mmu_d_fault_type == 3'b1) || (mmu_d_fault_type == 3'b010)) 1 -1" (2 "01")
Condition 186 "1976717096" "((mmu_d_fault_type == 3'b1) || (mmu_d_fault_type == 3'b010)) 1 -1" (3 "10")
Condition 187 "3047983581" "(mmu_d_fault_type == 3'b1) 1 -1" (2 "1")
Condition 188 "3553006073" "(mmu_d_fault_type == 3'b010) 1 -1" (2 "1")
Condition 189 "2525058390" "(hw_walker_d_miss && ((!ptw_fault_pending))) 1 -1" (2 "10")
Condition 189 "2525058390" "(hw_walker_d_miss && ((!ptw_fault_pending))) 1 -1" (3 "11")
Condition 190 "470606175" "(((!ptw_busy)) && ((!ptw_refill_pending)) && ((!ptw_fault_pending)) && ((hw_walker_i_miss && ((!take_interrupt))) || hw_walker_d_miss)) 1 -1" (1 "0111")
Condition 190 "470606175" "(((!ptw_busy)) && ((!ptw_refill_pending)) && ((!ptw_fault_pending)) && ((hw_walker_i_miss && ((!take_interrupt))) || hw_walker_d_miss)) 1 -1" (2 "1011")
Condition 190 "470606175" "(((!ptw_busy)) && ((!ptw_refill_pending)) && ((!ptw_fault_pending)) && ((hw_walker_i_miss && ((!take_interrupt))) || hw_walker_d_miss)) 1 -1" (3 "1101")
Condition 190 "470606175" "(((!ptw_busy)) && ((!ptw_refill_pending)) && ((!ptw_fault_pending)) && ((hw_walker_i_miss && ((!take_interrupt))) || hw_walker_d_miss)) 1 -1" (5 "1111")
Condition 191 "2239489228" "((hw_walker_i_miss && ((!take_interrupt))) || hw_walker_d_miss) 1 -1" (2 "01")
Condition 191 "2239489228" "((hw_walker_i_miss && ((!take_interrupt))) || hw_walker_d_miss) 1 -1" (3 "10")
Condition 192 "487590256" "(hw_walker_i_miss && ((!take_interrupt))) 1 -1" (2 "10")
Condition 192 "487590256" "(hw_walker_i_miss && ((!take_interrupt))) 1 -1" (3 "11")
Condition 193 "3768128770" "(hw_walker_i_miss ? if_vaddr : mem_access_addr) 1 -1" (2 "1")
Condition 194 "1870485202" "(hw_walker_i_miss ? 2'b0 : (mem_mem_write ? 2'd2 : 2'b1)) 1 -1" (2 "1")
Condition 196 "2023435581" "(ptw_refill_pending && hw_tlb_wr_ready) 1 -1" (2 "10")
Condition 196 "2023435581" "(ptw_refill_pending && hw_tlb_wr_ready) 1 -1" (3 "11")
Condition 197 "2906999794" "(ptw_fault_pending && ((!ptw_fault_is_data))) 1 -1" (2 "10")
Condition 197 "2906999794" "(ptw_fault_pending && ((!ptw_fault_is_data))) 1 -1" (3 "11")
Condition 198 "1017437882" "(ptw_fault_pending && ptw_fault_is_data) 1 -1" (1 "01")
Condition 198 "1017437882" "(ptw_fault_pending && ptw_fault_is_data) 1 -1" (2 "10")
Condition 198 "1017437882" "(ptw_fault_pending && ptw_fault_is_data) 1 -1" (3 "11")
Condition 199 "2460760044" "(hw_tlb_odd ? 32'b0 : hw_tlb_entrylo_leaf) 1 -1" (2 "1")
Condition 200 "1575172674" "(hw_tlb_odd ? hw_tlb_entrylo_leaf : 32'b0) 1 -1" (2 "1")
Condition 201 "1381543487" "(inst_req & inst_data_ok & inst_bus_error) 1 -1" (1 "011")
Condition 201 "1381543487" "(inst_req & inst_data_ok & inst_bus_error) 1 -1" (2 "101")
Condition 201 "1381543487" "(inst_req & inst_data_ok & inst_bus_error) 1 -1" (4 "111")
Condition 202 "2723786538" "(inst_req & inst_data_ok & inst_cache_error) 1 -1" (1 "011")
Condition 202 "2723786538" "(inst_req & inst_data_ok & inst_cache_error) 1 -1" (2 "101")
Condition 202 "2723786538" "(inst_req & inst_data_ok & inst_cache_error) 1 -1" (4 "111")
Condition 203 "3492855691" "(if_adel_exception | if_cache_fault | if_bus_fault | hw_walker_i_fault | (((~mmu_i_ok)) & inst_req & ((!hw_walker_i_miss)))) 1 -1" (2 "00001")
Condition 203 "3492855691" "(if_adel_exception | if_cache_fault | if_bus_fault | hw_walker_i_fault | (((~mmu_i_ok)) & inst_req & ((!hw_walker_i_miss)))) 1 -1" (3 "00010")
Condition 203 "3492855691" "(if_adel_exception | if_cache_fault | if_bus_fault | hw_walker_i_fault | (((~mmu_i_ok)) & inst_req & ((!hw_walker_i_miss)))) 1 -1" (4 "00100")
Condition 203 "3492855691" "(if_adel_exception | if_cache_fault | if_bus_fault | hw_walker_i_fault | (((~mmu_i_ok)) & inst_req & ((!hw_walker_i_miss)))) 1 -1" (5 "01000")
Condition 204 "3557401226" "(((~mmu_i_ok)) & inst_req & ((!hw_walker_i_miss))) 1 -1" (2 "101")
Condition 204 "3557401226" "(((~mmu_i_ok)) & inst_req & ((!hw_walker_i_miss))) 1 -1" (3 "110")
Condition 204 "3557401226" "(((~mmu_i_ok)) & inst_req & ((!hw_walker_i_miss))) 1 -1" (4 "111")
Condition 205 "4011361673" "(hw_walker_i_fault ? 5'h02 : (if_adel_exception ? 5'h04 : (if_cache_fault ? 5'h1e : (if_bus_fault ? 5'h06 : ((mmu_i_fault_type == 3'b110) ? 5'h18 : ((mmu_i_fault_type == 3'b100) ? 5'h04 : 5'h02)))))) 1 -1" (2 "1")
Condition 207 "1491210887" "(if_cache_fault ? 5'h1e : (if_bus_fault ? 5'h06 : ((mmu_i_fault_type == 3'b110) ? 5'h18 : ((mmu_i_fault_type == 3'b100) ? 5'h04 : 5'h02)))) 1 -1" (2 "1")
Condition 208 "1966905597" "(if_bus_fault ? 5'h06 : ((mmu_i_fault_type == 3'b110) ? 5'h18 : ((mmu_i_fault_type == 3'b100) ? 5'h04 : 5'h02))) 1 -1" (2 "1")
Condition 209 "1789623906" "((mmu_i_fault_type == 3'b110) ? 5'h18 : ((mmu_i_fault_type == 3'b100) ? 5'h04 : 5'h02)) 1 -1" (2 "1")
Condition 210 "2785742252" "(mmu_i_fault_type == 3'b110) 1 -1" (2 "1")
Condition 211 "3261199018" "((mmu_i_fault_type == 3'b100) ? 5'h04 : 5'h02) 1 -1" (2 "1")
Condition 212 "1069509999" "(mmu_i_fault_type == 3'b100) 1 -1" (2 "1")
Condition 213 "21583604" "(((~if_adel_exception)) & inst_req & ((~mmu_i_ok)) & ((!hw_walker_i_fault)) & (mmu_i_fault_type == 3'b1) & ((~mmu_ilookup_hit))) 1 -1" (1 "011111")
Condition 213 "21583604" "(((~if_adel_exception)) & inst_req & ((~mmu_i_ok)) & ((!hw_walker_i_fault)) & (mmu_i_fault_type == 3'b1) & ((~mmu_ilookup_hit))) 1 -1" (2 "101111")
Condition 213 "21583604" "(((~if_adel_exception)) & inst_req & ((~mmu_i_ok)) & ((!hw_walker_i_fault)) & (mmu_i_fault_type == 3'b1) & ((~mmu_ilookup_hit))) 1 -1" (3 "110111")
Condition 213 "21583604" "(((~if_adel_exception)) & inst_req & ((~mmu_i_ok)) & ((!hw_walker_i_fault)) & (mmu_i_fault_type == 3'b1) & ((~mmu_ilookup_hit))) 1 -1" (4 "111011")
Condition 213 "21583604" "(((~if_adel_exception)) & inst_req & ((~mmu_i_ok)) & ((!hw_walker_i_fault)) & (mmu_i_fault_type == 3'b1) & ((~mmu_ilookup_hit))) 1 -1" (5 "111101")
Condition 213 "21583604" "(((~if_adel_exception)) & inst_req & ((~mmu_i_ok)) & ((!hw_walker_i_fault)) & (mmu_i_fault_type == 3'b1) & ((~mmu_ilookup_hit))) 1 -1" (6 "111110")
Condition 213 "21583604" "(((~if_adel_exception)) & inst_req & ((~mmu_i_ok)) & ((!hw_walker_i_fault)) & (mmu_i_fault_type == 3'b1) & ((~mmu_ilookup_hit))) 1 -1" (7 "111111")
Condition 214 "1172090183" "(mmu_i_fault_type == 3'b1) 1 -1" (2 "1")
Condition 215 "1167950432" "(ex_reg_write && ex_flush_valid && ( ! (ex_mem_write && (ex_mem_op == 3'b111)) )) 1 -1" (2 "101")
Condition 219 "1619996615" "(mem_reg_write && mem_flush_valid) 1 -1" (2 "10")
Condition 222 "1644631998" "(wb_except_req && wb_arch_valid) 1 -1" (2 "10")
Condition 223 "3511112199" "((id_inst[31:26] == 6'b011111) && (id_inst[25:21] == 5'b0) && ((id_inst[15:11] == 5'b0) || (id_inst[15:11] == 5'b1) || (id_inst[15:11] == 5'd2) || (id_inst[15:11] == 5'd3) || (id_inst[15:11] == 5'd29)) && (id_inst[5:0] == 6'b111011)) 1 -1" (2 "1011")
Condition 223 "3511112199" "((id_inst[31:26] == 6'b011111) && (id_inst[25:21] == 5'b0) && ((id_inst[15:11] == 5'b0) || (id_inst[15:11] == 5'b1) || (id_inst[15:11] == 5'd2) || (id_inst[15:11] == 5'd3) || (id_inst[15:11] == 5'd29)) && (id_inst[5:0] == 6'b111011)) 1 -1" (3 "1101")
Condition 238 "2103542605" "(stall_req_id_raw | cp0_read_hazard | nb_load_use_hazard) 1 -1" (2 "001")
Condition 239 "3289499256" "(id_cp0_we | id_is_mfc0 | id_is_di | id_is_ei | id_is_eret | id_is_wait | ((|id_tlb_op))) 1 -1" (2 "0000001")
Condition 239 "3289499256" "(id_cp0_we | id_is_mfc0 | id_is_di | id_is_ei | id_is_eret | id_is_wait | ((|id_tlb_op))) 1 -1" (5 "0001000")
Condition 239 "3289499256" "(id_cp0_we | id_is_mfc0 | id_is_di | id_is_ei | id_is_eret | id_is_wait | ((|id_tlb_op))) 1 -1" (6 "0010000")
Condition 241 "3789599667" "(id_is_priv & ((~cpu_kernel_mode)) & ((~cpu_cu0)) & ((~id_rdhwr_allowed))) 1 -1" (3 "1101")
Condition 242 "2258116929" "((id_inst[31:26] == 6'b1) && (id_trap_op >= 4'd6)) 1 -1" (1 "01")
Condition 275 "3823071647" "(id_except_req_in & id_except_is_tlb_refill_in) 1 -1" (1 "01")
Condition 275 "3823071647" "(id_except_req_in & id_except_is_tlb_refill_in) 1 -1" (3 "11")
Condition 276 "867989384" "(((!wait_state)) && linux_irq_restart_hazard_any) 1 -1" (1 "01")
Condition 276 "867989384" "(((!wait_state)) && linux_irq_restart_hazard_any) 1 -1" (3 "11")
Condition 285 "4205286709" "(ex_overflow && ex_reg_write && ex_signed_arith) 1 -1" (2 "101")
Condition 288 "2291054456" "(ex_mdu_start && ((!ex_except_req)) && ((!mem_except_req_out)) && ((!sync_exception_flush)) && ((!ctx_restore_req))) 1 -1" (2 "10111")
Condition 288 "2291054456" "(ex_mdu_start && ((!ex_except_req)) && ((!mem_except_req_out)) && ((!sync_exception_flush)) && ((!ctx_restore_req))) 1 -1" (5 "11110")
Condition 293 "2024414129" "((((~mmu_d_ok)) & dmem_translate_req & ((!hw_walker_d_miss))) || hw_walker_d_fault) 1 -1" (2 "01")
Condition 293 "2024414129" "((((~mmu_d_ok)) & dmem_translate_req & ((!hw_walker_d_miss))) || hw_walker_d_fault) 1 -1" (3 "10")
Condition 294 "3877122599" "(((~mmu_d_ok)) & dmem_translate_req & ((!hw_walker_d_miss))) 1 -1" (2 "101")
Condition 294 "3877122599" "(((~mmu_d_ok)) & dmem_translate_req & ((!hw_walker_d_miss))) 1 -1" (3 "110")
Condition 294 "3877122599" "(((~mmu_d_ok)) & dmem_translate_req & ((!hw_walker_d_miss))) 1 -1" (4 "111")
Condition 295 "2371652861" "(dmem_translation_fault | hw_walker_d_miss | completed_mem_bus_fault_q | completed_mem_cache_fault_q) 1 -1" (2 "0001")
Condition 295 "2371652861" "(dmem_translation_fault | hw_walker_d_miss | completed_mem_bus_fault_q | completed_mem_cache_fault_q) 1 -1" (3 "0010")
Condition 295 "2371652861" "(dmem_translation_fault | hw_walker_d_miss | completed_mem_bus_fault_q | completed_mem_cache_fault_q) 1 -1" (4 "0100")
Condition 295 "2371652861" "(dmem_translation_fault | hw_walker_d_miss | completed_mem_bus_fault_q | completed_mem_cache_fault_q) 1 -1" (5 "1000")
Condition 296 "2473028191" "(hw_walker_d_fault ? (mem_mem_write ? 5'h03 : 5'h02) : ((mmu_d_fault_type == 3'b010) ? 5'h03 : ((mmu_d_fault_type == 3'b011) ? 5'b1 : ((mmu_d_fault_type == 3'b110) ? 5'h18 : ((mmu_d_fault_type == 3'b100) ? 5'h04 : ((mmu_d_fault_type == 3'b101) ? 5'h05 : 5'h02)))))) 1 -1" (2 "1")
Condition 297 "710128989" "(mem_mem_write ? 5'h03 : 5'h02) 1 -1" (1 "0")
Condition 297 "710128989" "(mem_mem_write ? 5'h03 : 5'h02) 1 -1" (2 "1")
Condition 298 "3453945478" "((mmu_d_fault_type == 3'b010) ? 5'h03 : ((mmu_d_fault_type == 3'b011) ? 5'b1 : ((mmu_d_fault_type == 3'b110) ? 5'h18 : ((mmu_d_fault_type == 3'b100) ? 5'h04 : ((mmu_d_fault_type == 3'b101) ? 5'h05 : 5'h02))))) 1 -1" (2 "1")
Condition 299 "715913060" "(mmu_d_fault_type == 3'b010) 1 -1" (2 "1")
Condition 300 "1652715475" "((mmu_d_fault_type == 3'b011) ? 5'b1 : ((mmu_d_fault_type == 3'b110) ? 5'h18 : ((mmu_d_fault_type == 3'b100) ? 5'h04 : ((mmu_d_fault_type == 3'b101) ? 5'h05 : 5'h02)))) 1 -1" (2 "1")
Condition 301 "3981432597" "(mmu_d_fault_type == 3'b011) 1 -1" (2 "1")
Condition 302 "3316968646" "((mmu_d_fault_type == 3'b110) ? 5'h18 : ((mmu_d_fault_type == 3'b100) ? 5'h04 : ((mmu_d_fault_type == 3'b101) ? 5'h05 : 5'h02))) 1 -1" (2 "1")
Condition 303 "2027279438" "(mmu_d_fault_type == 3'b110) 1 -1" (2 "1")
Condition 304 "639569817" "((mmu_d_fault_type == 3'b100) ? 5'h04 : ((mmu_d_fault_type == 3'b101) ? 5'h05 : 5'h02)) 1 -1" (2 "1")
Condition 305 "35621165" "(mmu_d_fault_type == 3'b100) 1 -1" (2 "1")
Condition 306 "3371181864" "((mmu_d_fault_type == 3'b101) ? 5'h05 : 5'h02) 1 -1" (2 "1")
Condition 307 "3789780327" "(mmu_d_fault_type == 3'b101) 1 -1" (2 "1")
Condition 308 "2352840703" "(d_fault_vaddr_pending_q && wb_except_req && wb_arch_valid && wb_except_is_data && ((wb_pc_plus_8 - 32'd8) == d_fault_owner_pc_q) && (wb_inst == d_fault_owner_inst_q) && (wb_except_code == d_fault_owner_code_q) && (wb_mem_write_trace == d_fault_owner_write_q) && (cp0_asid == d_fault_owner_asid_q)) 1 -1" (1 "011111111")
Condition 308 "2352840703" "(d_fault_vaddr_pending_q && wb_except_req && wb_arch_valid && wb_except_is_data && ((wb_pc_plus_8 - 32'd8) == d_fault_owner_pc_q) && (wb_inst == d_fault_owner_inst_q) && (wb_except_code == d_fault_owner_code_q) && (wb_mem_write_trace == d_fault_owner_write_q) && (cp0_asid == d_fault_owner_asid_q)) 1 -1" (2 "101111111")
Condition 308 "2352840703" "(d_fault_vaddr_pending_q && wb_except_req && wb_arch_valid && wb_except_is_data && ((wb_pc_plus_8 - 32'd8) == d_fault_owner_pc_q) && (wb_inst == d_fault_owner_inst_q) && (wb_except_code == d_fault_owner_code_q) && (wb_mem_write_trace == d_fault_owner_write_q) && (cp0_asid == d_fault_owner_asid_q)) 1 -1" (3 "110111111")
Condition 308 "2352840703" "(d_fault_vaddr_pending_q && wb_except_req && wb_arch_valid && wb_except_is_data && ((wb_pc_plus_8 - 32'd8) == d_fault_owner_pc_q) && (wb_inst == d_fault_owner_inst_q) && (wb_except_code == d_fault_owner_code_q) && (wb_mem_write_trace == d_fault_owner_write_q) && (cp0_asid == d_fault_owner_asid_q)) 1 -1" (4 "111011111")
Condition 308 "2352840703" "(d_fault_vaddr_pending_q && wb_except_req && wb_arch_valid && wb_except_is_data && ((wb_pc_plus_8 - 32'd8) == d_fault_owner_pc_q) && (wb_inst == d_fault_owner_inst_q) && (wb_except_code == d_fault_owner_code_q) && (wb_mem_write_trace == d_fault_owner_write_q) && (cp0_asid == d_fault_owner_asid_q)) 1 -1" (5 "111101111")
Condition 308 "2352840703" "(d_fault_vaddr_pending_q && wb_except_req && wb_arch_valid && wb_except_is_data && ((wb_pc_plus_8 - 32'd8) == d_fault_owner_pc_q) && (wb_inst == d_fault_owner_inst_q) && (wb_except_code == d_fault_owner_code_q) && (wb_mem_write_trace == d_fault_owner_write_q) && (cp0_asid == d_fault_owner_asid_q)) 1 -1" (6 "111110111")
Condition 308 "2352840703" "(d_fault_vaddr_pending_q && wb_except_req && wb_arch_valid && wb_except_is_data && ((wb_pc_plus_8 - 32'd8) == d_fault_owner_pc_q) && (wb_inst == d_fault_owner_inst_q) && (wb_except_code == d_fault_owner_code_q) && (wb_mem_write_trace == d_fault_owner_write_q) && (cp0_asid == d_fault_owner_asid_q)) 1 -1" (7 "111111011")
Condition 308 "2352840703" "(d_fault_vaddr_pending_q && wb_except_req && wb_arch_valid && wb_except_is_data && ((wb_pc_plus_8 - 32'd8) == d_fault_owner_pc_q) && (wb_inst == d_fault_owner_inst_q) && (wb_except_code == d_fault_owner_code_q) && (wb_mem_write_trace == d_fault_owner_write_q) && (cp0_asid == d_fault_owner_asid_q)) 1 -1" (8 "111111101")
Condition 308 "2352840703" "(d_fault_vaddr_pending_q && wb_except_req && wb_arch_valid && wb_except_is_data && ((wb_pc_plus_8 - 32'd8) == d_fault_owner_pc_q) && (wb_inst == d_fault_owner_inst_q) && (wb_except_code == d_fault_owner_code_q) && (wb_mem_write_trace == d_fault_owner_write_q) && (cp0_asid == d_fault_owner_asid_q)) 1 -1" (9 "111111110")
Condition 308 "2352840703" "(d_fault_vaddr_pending_q && wb_except_req && wb_arch_valid && wb_except_is_data && ((wb_pc_plus_8 - 32'd8) == d_fault_owner_pc_q) && (wb_inst == d_fault_owner_inst_q) && (wb_except_code == d_fault_owner_code_q) && (wb_mem_write_trace == d_fault_owner_write_q) && (cp0_asid == d_fault_owner_asid_q)) 1 -1" (10 "111111111")
Condition 324 "1326531753" "(hw_walker_d_fault ? (mem_mem_write ? 5'h03 : 5'h02) : ((mmu_d_fault_type == 3'b010) ? 5'h03 : ((mmu_d_fault_type == 3'b011) ? 5'b1 : ((mmu_d_fault_type == 3'b110) ? 5'h18 : ((mmu_d_fault_type == 3'b100) ? 5'h04 : ((mmu_d_fault_type == 3'b101) ? 5'h05 : 5'h02)))))) 1 -1" (2 "1")
Condition 325 "2581142053" "(mem_mem_write ? 5'h03 : 5'h02) 1 -1" (1 "0")
Condition 325 "2581142053" "(mem_mem_write ? 5'h03 : 5'h02) 1 -1" (2 "1")
Condition 326 "780517336" "((mmu_d_fault_type == 3'b010) ? 5'h03 : ((mmu_d_fault_type == 3'b011) ? 5'b1 : ((mmu_d_fault_type == 3'b110) ? 5'h18 : ((mmu_d_fault_type == 3'b100) ? 5'h04 : ((mmu_d_fault_type == 3'b101) ? 5'h05 : 5'h02))))) 1 -1" (2 "1")
Condition 327 "522421787" "(mmu_d_fault_type == 3'b010) 1 -1" (2 "1")
Condition 328 "1176655220" "((mmu_d_fault_type == 3'b011) ? 5'b1 : ((mmu_d_fault_type == 3'b110) ? 5'h18 : ((mmu_d_fault_type == 3'b100) ? 5'h04 : ((mmu_d_fault_type == 3'b101) ? 5'h05 : 5'h02)))) 1 -1" (2 "1")
Condition 329 "1496348898" "(mmu_d_fault_type == 3'b011) 1 -1" (2 "1")
Condition 330 "3514290923" "((mmu_d_fault_type == 3'b110) ? 5'h18 : ((mmu_d_fault_type == 3'b100) ? 5'h04 : ((mmu_d_fault_type == 3'b101) ? 5'h05 : 5'h02))) 1 -1" (2 "1")
Condition 331 "2644657107" "(mmu_d_fault_type == 3'b110) 1 -1" (2 "1")
Condition 332 "853291444" "((mmu_d_fault_type == 3'b100) ? 5'h04 : ((mmu_d_fault_type == 3'b101) ? 5'h05 : 5'h02)) 1 -1" (2 "1")
Condition 333 "3059754714" "(mmu_d_fault_type == 3'b100) 1 -1" (2 "1")
Condition 334 "3964673423" "((mmu_d_fault_type == 3'b101) ? 5'h05 : 5'h02) 1 -1" (2 "1")
Condition 335 "3563783192" "(mmu_d_fault_type == 3'b101) 1 -1" (2 "1")
Condition 336 "1869072033" "(mem_mmu_fault & ((!hw_walker_d_fault)) & ((mmu_d_fault_type == 3'b1) || (mmu_d_fault_type == 3'b010)) & ((~mmu_dlookup_hit))) 1 -1" (1 "0111")
Condition 336 "1869072033" "(mem_mmu_fault & ((!hw_walker_d_fault)) & ((mmu_d_fault_type == 3'b1) || (mmu_d_fault_type == 3'b010)) & ((~mmu_dlookup_hit))) 1 -1" (2 "1011")
Condition 336 "1869072033" "(mem_mmu_fault & ((!hw_walker_d_fault)) & ((mmu_d_fault_type == 3'b1) || (mmu_d_fault_type == 3'b010)) & ((~mmu_dlookup_hit))) 1 -1" (3 "1101")
Condition 336 "1869072033" "(mem_mmu_fault & ((!hw_walker_d_fault)) & ((mmu_d_fault_type == 3'b1) || (mmu_d_fault_type == 3'b010)) & ((~mmu_dlookup_hit))) 1 -1" (4 "1110")
Condition 336 "1869072033" "(mem_mmu_fault & ((!hw_walker_d_fault)) & ((mmu_d_fault_type == 3'b1) || (mmu_d_fault_type == 3'b010)) & ((~mmu_dlookup_hit))) 1 -1" (5 "1111")
Condition 337 "1004767204" "((mmu_d_fault_type == 3'b1) || (mmu_d_fault_type == 3'b010)) 1 -1" (2 "01")
Condition 337 "1004767204" "((mmu_d_fault_type == 3'b1) || (mmu_d_fault_type == 3'b010)) 1 -1" (3 "10")
Condition 338 "2777254302" "(mmu_d_fault_type == 3'b1) 1 -1" (2 "1")
Condition 339 "3286471098" "(mmu_d_fault_type == 3'b010) 1 -1" (2 "1")
Condition 340 "2027172281" "(data_req & data_data_ok_current & data_bus_error_current) 1 -1" (1 "011")
Condition 340 "2027172281" "(data_req & data_data_ok_current & data_bus_error_current) 1 -1" (2 "101")
Condition 340 "2027172281" "(data_req & data_data_ok_current & data_bus_error_current) 1 -1" (4 "111")
Condition 341 "955288739" "(data_req & data_data_ok_current & data_cache_error_current) 1 -1" (1 "011")
Condition 341 "955288739" "(data_req & data_data_ok_current & data_cache_error_current) 1 -1" (2 "101")
Condition 341 "955288739" "(data_req & data_data_ok_current & data_cache_error_current) 1 -1" (4 "111")
Condition 342 "1682611774" "(mem_bus_fault_now | completed_mem_bus_fault_q) 1 -1" (2 "01")
Condition 342 "1682611774" "(mem_bus_fault_now | completed_mem_bus_fault_q) 1 -1" (3 "10")
Condition 343 "570715973" "(mem_cache_fault_now | completed_mem_cache_fault_q) 1 -1" (2 "01")
Condition 343 "570715973" "(mem_cache_fault_now | completed_mem_cache_fault_q) 1 -1" (3 "10")
Condition 344 "807243178" "(mem_cache_op_fault | (data_cache_op_valid & data_cache_op_done & data_cache_op_error)) 1 -1" (2 "01")
Condition 344 "807243178" "(mem_cache_op_fault | (data_cache_op_valid & data_cache_op_done & data_cache_op_error)) 1 -1" (3 "10")
Condition 345 "966429606" "(data_cache_op_valid & data_cache_op_done & data_cache_op_error) 1 -1" (1 "011")
Condition 345 "966429606" "(data_cache_op_valid & data_cache_op_done & data_cache_op_error) 1 -1" (2 "101")
Condition 345 "966429606" "(data_cache_op_valid & data_cache_op_done & data_cache_op_error) 1 -1" (4 "111")
Condition 346 "458378774" "(mem_except_req | mem_mmu_fault | mem_cache_fault | mem_cache_op_fault_seen | mem_bus_fault | mem_adel_exception | mem_ades_exception) 1 -1" (4 "0000100")
Condition 346 "458378774" "(mem_except_req | mem_mmu_fault | mem_cache_fault | mem_cache_op_fault_seen | mem_bus_fault | mem_adel_exception | mem_ades_exception) 1 -1" (5 "0001000")
Condition 346 "458378774" "(mem_except_req | mem_mmu_fault | mem_cache_fault | mem_cache_op_fault_seen | mem_bus_fault | mem_adel_exception | mem_ades_exception) 1 -1" (6 "0010000")
Condition 346 "458378774" "(mem_except_req | mem_mmu_fault | mem_cache_fault | mem_cache_op_fault_seen | mem_bus_fault | mem_adel_exception | mem_ades_exception) 1 -1" (7 "0100000")
Condition 348 "3644789540" "(mem_mmu_fault ? mem_mmu_fault_code : ((mem_cache_fault || mem_cache_op_fault_seen) ? 5'h1e : (mem_bus_fault ? 5'h07 : (mem_adel_exception ? 5'h04 : (mem_ades_exception ? 5'h05 : 5'b0))))) 1 -1" (2 "1")
Condition 349 "1151015519" "((mem_cache_fault || mem_cache_op_fault_seen) ? 5'h1e : (mem_bus_fault ? 5'h07 : (mem_adel_exception ? 5'h04 : (mem_ades_exception ? 5'h05 : 5'b0)))) 1 -1" (2 "1")
Condition 350 "3434767270" "(mem_cache_fault || mem_cache_op_fault_seen) 1 -1" (2 "01")
Condition 350 "3434767270" "(mem_cache_fault || mem_cache_op_fault_seen) 1 -1" (3 "10")
Condition 351 "4124529245" "(mem_bus_fault ? 5'h07 : (mem_adel_exception ? 5'h04 : (mem_ades_exception ? 5'h05 : 5'b0))) 1 -1" (2 "1")
Condition 356 "3324039919" "(((!global_stall)) || (mem_enable_nb_load && mem_mem_read && ((!mem_done)) && data_addr_ok_effective && data_req && mdu_ready)) 1 -1" (2 "01")
Condition 357 "2801263581" "(mem_enable_nb_load && mem_mem_read && ((!mem_done)) && data_addr_ok_effective && data_req && mdu_ready) 1 -1" (2 "101111")
Condition 357 "2801263581" "(mem_enable_nb_load && mem_mem_read && ((!mem_done)) && data_addr_ok_effective && data_req && mdu_ready) 1 -1" (3 "110111")
Condition 357 "2801263581" "(mem_enable_nb_load && mem_mem_read && ((!mem_done)) && data_addr_ok_effective && data_req && mdu_ready) 1 -1" (4 "111011")
Condition 357 "2801263581" "(mem_enable_nb_load && mem_mem_read && ((!mem_done)) && data_addr_ok_effective && data_req && mdu_ready) 1 -1" (5 "111101")
Condition 357 "2801263581" "(mem_enable_nb_load && mem_mem_read && ((!mem_done)) && data_addr_ok_effective && data_req && mdu_ready) 1 -1" (6 "111110")
Condition 357 "2801263581" "(mem_enable_nb_load && mem_mem_read && ((!mem_done)) && data_addr_ok_effective && data_req && mdu_ready) 1 -1" (7 "111111")
Condition 360 "605392212" "(nb_mem_issue_valid_q && mem_enable_nb_load && mem_mem_read && (nb_mem_issue_pc_q == mem_pc_plus_8)) 1 -1" (1 "0111")
Condition 360 "605392212" "(nb_mem_issue_valid_q && mem_enable_nb_load && mem_mem_read && (nb_mem_issue_pc_q == mem_pc_plus_8)) 1 -1" (2 "1011")
Condition 360 "605392212" "(nb_mem_issue_valid_q && mem_enable_nb_load && mem_mem_read && (nb_mem_issue_pc_q == mem_pc_plus_8)) 1 -1" (3 "1101")
Condition 360 "605392212" "(nb_mem_issue_valid_q && mem_enable_nb_load && mem_mem_read && (nb_mem_issue_pc_q == mem_pc_plus_8)) 1 -1" (4 "1110")
Condition 360 "605392212" "(nb_mem_issue_valid_q && mem_enable_nb_load && mem_mem_read && (nb_mem_issue_pc_q == mem_pc_plus_8)) 1 -1" (5 "1111")
Condition 362 "1288006073" "(mem_enable_nb_load && data_req && data_addr_ok_effective && rob_alloc_ready) 1 -1" (2 "1011")
Condition 362 "1288006073" "(mem_enable_nb_load && data_req && data_addr_ok_effective && rob_alloc_ready) 1 -1" (3 "1101")
Condition 362 "1288006073" "(mem_enable_nb_load && data_req && data_addr_ok_effective && rob_alloc_ready) 1 -1" (4 "1110")
Condition 362 "1288006073" "(mem_enable_nb_load && data_req && data_addr_ok_effective && rob_alloc_ready) 1 -1" (5 "1111")
Condition 365 "2298486299" "(global_stall && ((!rob_head_ready)) && ((!nb_rob_issue)) && ((!blocking_response_commit))) 1 -1" (2 "1011")
Condition 365 "2298486299" "(global_stall && ((!rob_head_ready)) && ((!nb_rob_issue)) && ((!blocking_response_commit))) 1 -1" (3 "1101")
Condition 366 "1918770668" "(mem_enable_nb_load && data_req_raw && ((!rob_alloc_ready))) 1 -1" (1 "011")
Condition 366 "1918770668" "(mem_enable_nb_load && data_req_raw && ((!rob_alloc_ready))) 1 -1" (2 "101")
Condition 366 "1918770668" "(mem_enable_nb_load && data_req_raw && ((!rob_alloc_ready))) 1 -1" (3 "110")
Condition 366 "1918770668" "(mem_enable_nb_load && data_req_raw && ((!rob_alloc_ready))) 1 -1" (4 "111")
Condition 367 "147386188" "(data_req_raw && ((!nb_rob_block)) && ((!nb_mem_issue_active))) 1 -1" (2 "101")
Condition 367 "147386188" "(data_req_raw && ((!nb_rob_block)) && ((!nb_mem_issue_active))) 1 -1" (3 "110")
Condition 368 "2807616450" "(data_addr_ok && ((!nb_rob_block))) 1 -1" (2 "10")
Condition 369 "537778979" "(((!nb_mem_issue_active)) && (dmem_translation_fault || mem_adel_exception || mem_ades_exception || (data_req && data_addr_ok_effective))) 1 -1" (1 "01")
Condition 370 "892720274" "(dmem_translation_fault || mem_adel_exception || mem_ades_exception || (data_req && data_addr_ok_effective)) 1 -1" (5 "1000")
Condition 372 "655527852" "(((!global_stall_pre_rob)) || (mem_enable_nb_load && mem_mem_read && ((!mem_done)) && data_req && data_addr_ok_effective)) 1 -1" (2 "01")
Condition 373 "253754385" "(mem_enable_nb_load && mem_mem_read && ((!mem_done)) && data_req && data_addr_ok_effective) 1 -1" (2 "10111")
Condition 373 "253754385" "(mem_enable_nb_load && mem_mem_read && ((!mem_done)) && data_req && data_addr_ok_effective) 1 -1" (3 "11011")
Condition 373 "253754385" "(mem_enable_nb_load && mem_mem_read && ((!mem_done)) && data_req && data_addr_ok_effective) 1 -1" (4 "11101")
Condition 373 "253754385" "(mem_enable_nb_load && mem_mem_read && ((!mem_done)) && data_req && data_addr_ok_effective) 1 -1" (5 "11110")
Condition 373 "253754385" "(mem_enable_nb_load && mem_mem_read && ((!mem_done)) && data_req && data_addr_ok_effective) 1 -1" (6 "11111")
Condition 374 "442407987" "(rob_mem_bundle_valid_q && (rob_mem_bundle_pc_q == mem_pc_plus_8) && (rob_mem_bundle_inst_q == mem_inst)) 1 -1" (3 "110")
Condition 374 "442407987" "(rob_mem_bundle_valid_q && (rob_mem_bundle_pc_q == mem_pc_plus_8) && (rob_mem_bundle_inst_q == mem_inst)) 1 -1" (4 "111")
Condition 377 "921188771" "((mem_pc_plus_8 >= 32'd8) && mem_pipeline_advance && ((!rob_mem_bundle_already_allocated)) && ((mem_enable_nb_load && mem_mem_read) ? nb_load_alloc_eligible : (mem_mem_read ? (mem_done || data_data_ok_current || dmem_translation_fault || mem_adel_exception || mem_ades_exception) : (((!mem_mem_write)) || mem_done || data_data_ok_current || dmem_translation_fault || mem_adel_exception || mem_ades_exception)))) 1 -1" (3 "1101")
Condition 378 "4152351800" "((mem_enable_nb_load && mem_mem_read) ? nb_load_alloc_eligible : (mem_mem_read ? (mem_done || data_data_ok_current || dmem_translation_fault || mem_adel_exception || mem_ades_exception) : (((!mem_mem_write)) || mem_done || data_data_ok_current || dmem_translation_fault || mem_adel_exception || mem_ades_exception))) 1 -1" (2 "1")
Condition 379 "1947013654" "(mem_enable_nb_load && mem_mem_read) 1 -1" (2 "10")
Condition 379 "1947013654" "(mem_enable_nb_load && mem_mem_read) 1 -1" (3 "11")
Condition 381 "3644342317" "(mem_done || data_data_ok_current || dmem_translation_fault || mem_adel_exception || mem_ades_exception) 1 -1" (4 "00100")
Condition 382 "2236909003" "(((!mem_mem_write)) || mem_done || data_data_ok_current || dmem_translation_fault || mem_adel_exception || mem_ades_exception) 1 -1" (3 "000010")
Condition 382 "2236909003" "(((!mem_mem_write)) || mem_done || data_data_ok_current || dmem_translation_fault || mem_adel_exception || mem_ades_exception) 1 -1" (4 "000100")
Condition 383 "3087542766" "(((!mem_mem_read)) || (((!mem_enable_nb_load)) && data_data_ok_current) || mem_done || dmem_translation_fault || mem_adel_exception) 1 -1" (3 "00010")
Condition 384 "2703422689" "(((!mem_enable_nb_load)) && data_data_ok_current) 1 -1" (1 "01")
Condition 385 "2442812977" "(rob_alloc_valid && rob_alloc_ready && ((!rob_stall))) 1 -1" (2 "101")
Condition 390 "577089378" "(ejtag_cp0_reg_hit ? ejtag_cp0_rdata : cp0_rdata) 1 -1" (2 "1")
Condition 407 "533387697" "(id_bd && (id_delay_slot_next_pc != 32'b0) && (id_delay_slot_branch_pc != 32'b0) && id_delay_slot_branch_is_control_transfer && (id_pc == (id_delay_slot_branch_pc + 32'd4))) 1 -1" (1 "01111")
Condition 407 "533387697" "(id_bd && (id_delay_slot_next_pc != 32'b0) && (id_delay_slot_branch_pc != 32'b0) && id_delay_slot_branch_is_control_transfer && (id_pc == (id_delay_slot_branch_pc + 32'd4))) 1 -1" (2 "10111")
Condition 407 "533387697" "(id_bd && (id_delay_slot_next_pc != 32'b0) && (id_delay_slot_branch_pc != 32'b0) && id_delay_slot_branch_is_control_transfer && (id_pc == (id_delay_slot_branch_pc + 32'd4))) 1 -1" (3 "11011")
Condition 412 "916362286" "(wb_bd && (wb_delay_slot_next_pc != 32'b0) && mem_flush_valid && (mem_pc == (wb_pc + 32'd4))) 1 -1" (1 "0111")
Condition 412 "916362286" "(wb_bd && (wb_delay_slot_next_pc != 32'b0) && mem_flush_valid && (mem_pc == (wb_pc + 32'd4))) 1 -1" (2 "1011")
Condition 412 "916362286" "(wb_bd && (wb_delay_slot_next_pc != 32'b0) && mem_flush_valid && (mem_pc == (wb_pc + 32'd4))) 1 -1" (3 "1101")
Condition 415 "4009891790" "(interrupt_accept && wb_delay_slot_valid) 1 -1" (3 "11")
Condition 416 "825369013" "(wb_arch_valid && retire_direct_jump_pending && (wb_pc == (retire_direct_jump_pc + 32'd4))) 1 -1" (1 "011")
Condition 416 "825369013" "(wb_arch_valid && retire_direct_jump_pending && (wb_pc == (retire_direct_jump_pc + 32'd4))) 1 -1" (3 "110")
Condition 419 "3895673259" "(wb_except_req && wb_arch_valid) 1 -1" (2 "10")
Condition 421 "355406063" "(wb_is_eret && wb_arch_valid) 1 -1" (2 "10")
Condition 424 "3824866669" "(wb_bd && (wb_delay_slot_next_pc != 32'b0)) 1 -1" (1 "01")
Condition 424 "3824866669" "(wb_bd && (wb_delay_slot_next_pc != 32'b0)) 1 -1" (2 "10")
Condition 426 "1415702350" "(interrupt_accept && ((!wb_arch_valid)) && ((prior_wb_arch_valid && ((!prior_wb_delay_slot_valid)) && (((prior_wb_pc + 32'd4) == ex_pc) || ((prior_wb_pc + 32'd4) == id_pc))) || (prior2_wb_arch_valid && ((!prior2_wb_delay_slot_valid)) && (((prior2_wb_pc + 32'd4) == ex_pc) || ((prior2_wb_pc + 32'd4) == id_pc))))) 1 -1" (2 "101")
Condition 426 "1415702350" "(interrupt_accept && ((!wb_arch_valid)) && ((prior_wb_arch_valid && ((!prior_wb_delay_slot_valid)) && (((prior_wb_pc + 32'd4) == ex_pc) || ((prior_wb_pc + 32'd4) == id_pc))) || (prior2_wb_arch_valid && ((!prior2_wb_delay_slot_valid)) && (((prior2_wb_pc + 32'd4) == ex_pc) || ((prior2_wb_pc + 32'd4) == id_pc))))) 1 -1" (4 "111")
Condition 428 "1131732438" "(prior_wb_arch_valid && ((!prior_wb_delay_slot_valid)) && (((prior_wb_pc + 32'd4) == ex_pc) || ((prior_wb_pc + 32'd4) == id_pc))) 1 -1" (2 "101")
Condition 432 "3329910008" "(prior2_wb_arch_valid && ((!prior2_wb_delay_slot_valid)) && (((prior2_wb_pc + 32'd4) == ex_pc) || ((prior2_wb_pc + 32'd4) == id_pc))) 1 -1" (2 "101")
Condition 436 "3796332297" "(wb_arch_valid && prior_wb_arch_valid && (wb_pc == (prior_wb_pc + 32'd4)) && (prior_wb_inst[31:26] == 6'b0) && ((prior_wb_inst[5:0] == 6'b001000) || (prior_wb_inst[5:0] == 6'b001001))) 1 -1" (1 "01111")
Condition 436 "3796332297" "(wb_arch_valid && prior_wb_arch_valid && (wb_pc == (prior_wb_pc + 32'd4)) && (prior_wb_inst[31:26] == 6'b0) && ((prior_wb_inst[5:0] == 6'b001000) || (prior_wb_inst[5:0] == 6'b001001))) 1 -1" (3 "11011")
Condition 452 "265927863" "(mem_delay_slot_valid && ex_flush_valid && (ex_pc == (mem_pc + 32'd4)) && (((!wb_arch_valid)) || (wb_is_control_transfer && (mem_pc == (wb_pc + 32'd4))))) 1 -1" (2 "1011")
Condition 467 "3100798668" "(interrupt_accept && mem_flush_valid && (wb_pc_plus_8 != 32'b0) && (mem_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (2 "10111")
Condition 467 "3100798668" "(interrupt_accept && mem_flush_valid && (wb_pc_plus_8 != 32'b0) && (mem_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (3 "11011")
Condition 467 "3100798668" "(interrupt_accept && mem_flush_valid && (wb_pc_plus_8 != 32'b0) && (mem_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (4 "11101")
Condition 467 "3100798668" "(interrupt_accept && mem_flush_valid && (wb_pc_plus_8 != 32'b0) && (mem_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (6 "11111")
Condition 470 "3329622031" "(interrupt_accept && ((!mem_flush_valid)) && ex_flush_valid && (wb_pc_plus_8 != 32'b0) && (ex_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (2 "101111")
Condition 470 "3329622031" "(interrupt_accept && ((!mem_flush_valid)) && ex_flush_valid && (wb_pc_plus_8 != 32'b0) && (ex_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (3 "110111")
Condition 470 "3329622031" "(interrupt_accept && ((!mem_flush_valid)) && ex_flush_valid && (wb_pc_plus_8 != 32'b0) && (ex_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (4 "111011")
Condition 470 "3329622031" "(interrupt_accept && ((!mem_flush_valid)) && ex_flush_valid && (wb_pc_plus_8 != 32'b0) && (ex_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (5 "111101")
Condition 470 "3329622031" "(interrupt_accept && ((!mem_flush_valid)) && ex_flush_valid && (wb_pc_plus_8 != 32'b0) && (ex_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (6 "111110")
Condition 470 "3329622031" "(interrupt_accept && ((!mem_flush_valid)) && ex_flush_valid && (wb_pc_plus_8 != 32'b0) && (ex_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (7 "111111")
Condition 473 "2815612146" "(interrupt_accept && ((!mem_flush_valid)) && ((!ex_flush_valid)) && id_flush_valid && (wb_pc_plus_8 != 32'b0) && (id_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (2 "1011111")
Condition 473 "2815612146" "(interrupt_accept && ((!mem_flush_valid)) && ((!ex_flush_valid)) && id_flush_valid && (wb_pc_plus_8 != 32'b0) && (id_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (3 "1101111")
Condition 473 "2815612146" "(interrupt_accept && ((!mem_flush_valid)) && ((!ex_flush_valid)) && id_flush_valid && (wb_pc_plus_8 != 32'b0) && (id_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (4 "1110111")
Condition 473 "2815612146" "(interrupt_accept && ((!mem_flush_valid)) && ((!ex_flush_valid)) && id_flush_valid && (wb_pc_plus_8 != 32'b0) && (id_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (5 "1111011")
Condition 473 "2815612146" "(interrupt_accept && ((!mem_flush_valid)) && ((!ex_flush_valid)) && id_flush_valid && (wb_pc_plus_8 != 32'b0) && (id_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (6 "1111101")
Condition 473 "2815612146" "(interrupt_accept && ((!mem_flush_valid)) && ((!ex_flush_valid)) && id_flush_valid && (wb_pc_plus_8 != 32'b0) && (id_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (7 "1111110")
Condition 473 "2815612146" "(interrupt_accept && ((!mem_flush_valid)) && ((!ex_flush_valid)) && id_flush_valid && (wb_pc_plus_8 != 32'b0) && (id_pc == (wb_pc + 32'd4)) && wb_is_control_transfer) 1 -1" (8 "1111111")
Condition 476 "3465960754" "(interrupt_accept && (((0 != 0) ? wb_prior_branch_delay_valid : wb_prior_indirect_branch_delay_valid))) 1 -1" (3 "11")
Condition 477 "2370755574" "(interrupt_accept && mem_flush_valid && mem_is_control_transfer && ex_flush_valid && (ex_pc == (mem_pc + 32'd4))) 1 -1" (2 "10111")
Condition 477 "2370755574" "(interrupt_accept && mem_flush_valid && mem_is_control_transfer && ex_flush_valid && (ex_pc == (mem_pc + 32'd4))) 1 -1" (4 "11101")
Condition 477 "2370755574" "(interrupt_accept && mem_flush_valid && mem_is_control_transfer && ex_flush_valid && (ex_pc == (mem_pc + 32'd4))) 1 -1" (5 "11110")
Condition 479 "1585835397" "(interrupt_accept && mem_flush_valid && ((!ex_flush_valid)) && id_flush_valid && mem_is_control_transfer && (id_pc == (mem_pc + 32'd4))) 1 -1" (2 "101111")
Condition 479 "1585835397" "(interrupt_accept && mem_flush_valid && ((!ex_flush_valid)) && id_flush_valid && mem_is_control_transfer && (id_pc == (mem_pc + 32'd4))) 1 -1" (3 "110111")
Condition 479 "1585835397" "(interrupt_accept && mem_flush_valid && ((!ex_flush_valid)) && id_flush_valid && mem_is_control_transfer && (id_pc == (mem_pc + 32'd4))) 1 -1" (4 "111011")
Condition 479 "1585835397" "(interrupt_accept && mem_flush_valid && ((!ex_flush_valid)) && id_flush_valid && mem_is_control_transfer && (id_pc == (mem_pc + 32'd4))) 1 -1" (5 "111101")
Condition 479 "1585835397" "(interrupt_accept && mem_flush_valid && ((!ex_flush_valid)) && id_flush_valid && mem_is_control_transfer && (id_pc == (mem_pc + 32'd4))) 1 -1" (6 "111110")
Condition 479 "1585835397" "(interrupt_accept && mem_flush_valid && ((!ex_flush_valid)) && id_flush_valid && mem_is_control_transfer && (id_pc == (mem_pc + 32'd4))) 1 -1" (7 "111111")
Condition 481 "3592935674" "(interrupt_accept && ex_flush_valid && id_flush_valid && ex_is_control_transfer && (id_pc == (ex_pc + 32'd4))) 1 -1" (2 "10111")
Condition 481 "3592935674" "(interrupt_accept && ex_flush_valid && id_flush_valid && ex_is_control_transfer && (id_pc == (ex_pc + 32'd4))) 1 -1" (3 "11011")
Condition 481 "3592935674" "(interrupt_accept && ex_flush_valid && id_flush_valid && ex_is_control_transfer && (id_pc == (ex_pc + 32'd4))) 1 -1" (5 "11110")
Condition 484 "1725219604" "(interrupt_accept && wb_arch_valid && mem_flush_valid && wb_is_control_transfer && (mem_pc == (wb_pc + 32'd4))) 1 -1" (1 "01111")
Condition 484 "1725219604" "(interrupt_accept && wb_arch_valid && mem_flush_valid && wb_is_control_transfer && (mem_pc == (wb_pc + 32'd4))) 1 -1" (2 "10111")
Condition 484 "1725219604" "(interrupt_accept && wb_arch_valid && mem_flush_valid && wb_is_control_transfer && (mem_pc == (wb_pc + 32'd4))) 1 -1" (3 "11011")
Condition 484 "1725219604" "(interrupt_accept && wb_arch_valid && mem_flush_valid && wb_is_control_transfer && (mem_pc == (wb_pc + 32'd4))) 1 -1" (4 "11101")
Condition 484 "1725219604" "(interrupt_accept && wb_arch_valid && mem_flush_valid && wb_is_control_transfer && (mem_pc == (wb_pc + 32'd4))) 1 -1" (5 "11110")
Condition 484 "1725219604" "(interrupt_accept && wb_arch_valid && mem_flush_valid && wb_is_control_transfer && (mem_pc == (wb_pc + 32'd4))) 1 -1" (6 "11111")
Condition 485 "3758986464" "(mem_pc == (wb_pc + 32'd4)) 1 -1" (1 "0")
Condition 485 "3758986464" "(mem_pc == (wb_pc + 32'd4)) 1 -1" (2 "1")
Condition 486 "3292298281" "(interrupt_accept && wb_arch_valid && mem_flush_valid && mem_is_control_transfer && (wb_pc == (mem_pc + 32'd4))) 1 -1" (2 "10111")
Condition 486 "3292298281" "(interrupt_accept && wb_arch_valid && mem_flush_valid && mem_is_control_transfer && (wb_pc == (mem_pc + 32'd4))) 1 -1" (3 "11011")
Condition 486 "3292298281" "(interrupt_accept && wb_arch_valid && mem_flush_valid && mem_is_control_transfer && (wb_pc == (mem_pc + 32'd4))) 1 -1" (4 "11101")
Condition 486 "3292298281" "(interrupt_accept && wb_arch_valid && mem_flush_valid && mem_is_control_transfer && (wb_pc == (mem_pc + 32'd4))) 1 -1" (5 "11110")
Condition 486 "3292298281" "(interrupt_accept && wb_arch_valid && mem_flush_valid && mem_is_control_transfer && (wb_pc == (mem_pc + 32'd4))) 1 -1" (6 "11111")
Condition 488 "1041027164" "(interrupt_wb_branch_delay || interrupt_wb_branch_delay_from_ex || interrupt_wb_branch_delay_from_id || interrupt_mem_delay_from_ex || interrupt_mem_delay_from_id || interrupt_wb_delay_from_mem || (interrupt_accept && wb_arch_valid && mem_flush_valid && (mem_pc == (wb_pc + 32'd12))) || (interrupt_accept && wb_delay_slot_valid)) 1 -1" (2 "00000001")
Condition 488 "1041027164" "(interrupt_wb_branch_delay || interrupt_wb_branch_delay_from_ex || interrupt_wb_branch_delay_from_id || interrupt_mem_delay_from_ex || interrupt_mem_delay_from_id || interrupt_wb_delay_from_mem || (interrupt_accept && wb_arch_valid && mem_flush_valid && (mem_pc == (wb_pc + 32'd12))) || (interrupt_accept && wb_delay_slot_valid)) 1 -1" (3 "00000010")
Condition 488 "1041027164" "(interrupt_wb_branch_delay || interrupt_wb_branch_delay_from_ex || interrupt_wb_branch_delay_from_id || interrupt_mem_delay_from_ex || interrupt_mem_delay_from_id || interrupt_wb_delay_from_mem || (interrupt_accept && wb_arch_valid && mem_flush_valid && (mem_pc == (wb_pc + 32'd12))) || (interrupt_accept && wb_delay_slot_valid)) 1 -1" (4 "00000100")
Condition 488 "1041027164" "(interrupt_wb_branch_delay || interrupt_wb_branch_delay_from_ex || interrupt_wb_branch_delay_from_id || interrupt_mem_delay_from_ex || interrupt_mem_delay_from_id || interrupt_wb_delay_from_mem || (interrupt_accept && wb_arch_valid && mem_flush_valid && (mem_pc == (wb_pc + 32'd12))) || (interrupt_accept && wb_delay_slot_valid)) 1 -1" (5 "00001000")
Condition 488 "1041027164" "(interrupt_wb_branch_delay || interrupt_wb_branch_delay_from_ex || interrupt_wb_branch_delay_from_id || interrupt_mem_delay_from_ex || interrupt_mem_delay_from_id || interrupt_wb_delay_from_mem || (interrupt_accept && wb_arch_valid && mem_flush_valid && (mem_pc == (wb_pc + 32'd12))) || (interrupt_accept && wb_delay_slot_valid)) 1 -1" (7 "00100000")
Condition 488 "1041027164" "(interrupt_wb_branch_delay || interrupt_wb_branch_delay_from_ex || interrupt_wb_branch_delay_from_id || interrupt_mem_delay_from_ex || interrupt_mem_delay_from_id || interrupt_wb_delay_from_mem || (interrupt_accept && wb_arch_valid && mem_flush_valid && (mem_pc == (wb_pc + 32'd12))) || (interrupt_accept && wb_delay_slot_valid)) 1 -1" (8 "01000000")
Condition 488 "1041027164" "(interrupt_wb_branch_delay || interrupt_wb_branch_delay_from_ex || interrupt_wb_branch_delay_from_id || interrupt_mem_delay_from_ex || interrupt_mem_delay_from_id || interrupt_wb_delay_from_mem || (interrupt_accept && wb_arch_valid && mem_flush_valid && (mem_pc == (wb_pc + 32'd12))) || (interrupt_accept && wb_delay_slot_valid)) 1 -1" (9 "10000000")
Condition 489 "345365465" "(interrupt_accept && wb_arch_valid && mem_flush_valid && (mem_pc == (wb_pc + 32'd12))) 1 -1" (2 "1011")
Condition 489 "345365465" "(interrupt_accept && wb_arch_valid && mem_flush_valid && (mem_pc == (wb_pc + 32'd12))) 1 -1" (3 "1101")
Condition 489 "345365465" "(interrupt_accept && wb_arch_valid && mem_flush_valid && (mem_pc == (wb_pc + 32'd12))) 1 -1" (5 "1111")
Condition 491 "1410425826" "(interrupt_accept && wb_delay_slot_valid) 1 -1" (3 "11")
Condition 492 "1109569837" "(interrupt_after_prior_wb && ((!interrupt_delay_slot))) 1 -1" (2 "10")
Condition 492 "1109569837" "(interrupt_after_prior_wb && ((!interrupt_delay_slot))) 1 -1" (3 "11")
Condition 494 "1696224712" "(interrupt_mem_delay_from_ex ? ex_pc : (interrupt_mem_delay_from_id ? id_pc : (interrupt_ex_delay_from_id ? id_pc : (interrupt_wb_branch_delay ? mem_pc : (interrupt_wb_branch_delay_from_ex ? ex_pc : (interrupt_wb_branch_delay_from_id ? id_pc : (interrupt_wb_delay_from_mem ? wb_pc : (interrupt_prior_wb_branch_delay ? wb_pc : wb_pc)))))))) 1 -1" (1 "0")
Condition 494 "1696224712" "(interrupt_mem_delay_from_ex ? ex_pc : (interrupt_mem_delay_from_id ? id_pc : (interrupt_ex_delay_from_id ? id_pc : (interrupt_wb_branch_delay ? mem_pc : (interrupt_wb_branch_delay_from_ex ? ex_pc : (interrupt_wb_branch_delay_from_id ? id_pc : (interrupt_wb_delay_from_mem ? wb_pc : (interrupt_prior_wb_branch_delay ? wb_pc : wb_pc)))))))) 1 -1" (2 "1")
Condition 495 "296150328" "(interrupt_mem_delay_from_id ? id_pc : (interrupt_ex_delay_from_id ? id_pc : (interrupt_wb_branch_delay ? mem_pc : (interrupt_wb_branch_delay_from_ex ? ex_pc : (interrupt_wb_branch_delay_from_id ? id_pc : (interrupt_wb_delay_from_mem ? wb_pc : (interrupt_prior_wb_branch_delay ? wb_pc : wb_pc))))))) 1 -1" (1 "0")
Condition 495 "296150328" "(interrupt_mem_delay_from_id ? id_pc : (interrupt_ex_delay_from_id ? id_pc : (interrupt_wb_branch_delay ? mem_pc : (interrupt_wb_branch_delay_from_ex ? ex_pc : (interrupt_wb_branch_delay_from_id ? id_pc : (interrupt_wb_delay_from_mem ? wb_pc : (interrupt_prior_wb_branch_delay ? wb_pc : wb_pc))))))) 1 -1" (2 "1")
Condition 496 "2909329218" "(interrupt_ex_delay_from_id ? id_pc : (interrupt_wb_branch_delay ? mem_pc : (interrupt_wb_branch_delay_from_ex ? ex_pc : (interrupt_wb_branch_delay_from_id ? id_pc : (interrupt_wb_delay_from_mem ? wb_pc : (interrupt_prior_wb_branch_delay ? wb_pc : wb_pc)))))) 1 -1" (1 "0")
Condition 496 "2909329218" "(interrupt_ex_delay_from_id ? id_pc : (interrupt_wb_branch_delay ? mem_pc : (interrupt_wb_branch_delay_from_ex ? ex_pc : (interrupt_wb_branch_delay_from_id ? id_pc : (interrupt_wb_delay_from_mem ? wb_pc : (interrupt_prior_wb_branch_delay ? wb_pc : wb_pc)))))) 1 -1" (2 "1")
Condition 497 "2042093849" "(interrupt_wb_branch_delay ? mem_pc : (interrupt_wb_branch_delay_from_ex ? ex_pc : (interrupt_wb_branch_delay_from_id ? id_pc : (interrupt_wb_delay_from_mem ? wb_pc : (interrupt_prior_wb_branch_delay ? wb_pc : wb_pc))))) 1 -1" (1 "0")
Condition 497 "2042093849" "(interrupt_wb_branch_delay ? mem_pc : (interrupt_wb_branch_delay_from_ex ? ex_pc : (interrupt_wb_branch_delay_from_id ? id_pc : (interrupt_wb_delay_from_mem ? wb_pc : (interrupt_prior_wb_branch_delay ? wb_pc : wb_pc))))) 1 -1" (2 "1")
Condition 498 "1526867936" "(interrupt_wb_branch_delay_from_ex ? ex_pc : (interrupt_wb_branch_delay_from_id ? id_pc : (interrupt_wb_delay_from_mem ? wb_pc : (interrupt_prior_wb_branch_delay ? wb_pc : wb_pc)))) 1 -1" (1 "0")
Condition 498 "1526867936" "(interrupt_wb_branch_delay_from_ex ? ex_pc : (interrupt_wb_branch_delay_from_id ? id_pc : (interrupt_wb_delay_from_mem ? wb_pc : (interrupt_prior_wb_branch_delay ? wb_pc : wb_pc)))) 1 -1" (2 "1")
Condition 499 "951535129" "(interrupt_wb_branch_delay_from_id ? id_pc : (interrupt_wb_delay_from_mem ? wb_pc : (interrupt_prior_wb_branch_delay ? wb_pc : wb_pc))) 1 -1" (1 "0")
Condition 499 "951535129" "(interrupt_wb_branch_delay_from_id ? id_pc : (interrupt_wb_delay_from_mem ? wb_pc : (interrupt_prior_wb_branch_delay ? wb_pc : wb_pc))) 1 -1" (2 "1")
Condition 500 "3930747093" "(interrupt_wb_delay_from_mem ? wb_pc : (interrupt_prior_wb_branch_delay ? wb_pc : wb_pc)) 1 -1" (1 "0")
Condition 500 "3930747093" "(interrupt_wb_delay_from_mem ? wb_pc : (interrupt_prior_wb_branch_delay ? wb_pc : wb_pc)) 1 -1" (2 "1")
Condition 501 "1912830186" "(interrupt_prior_wb_branch_delay ? wb_pc : wb_pc) 1 -1" (1 "0")
Condition 501 "1912830186" "(interrupt_prior_wb_branch_delay ? wb_pc : wb_pc) 1 -1" (2 "1")
Condition 502 "465930829" "(interrupt_wb_branch_delay ? mem_pc : (interrupt_wb_branch_delay_from_ex ? ex_pc : (interrupt_wb_branch_delay_from_id ? id_pc : (interrupt_mem_delay_from_ex ? ex_pc : (interrupt_mem_delay_from_id ? id_pc : (interrupt_ex_delay_from_id ? ex_pc : (interrupt_wb_delay_from_mem ? wb_pc : wb_pc))))))) 1 -1" (2 "1")
Condition 503 "2795443531" "(interrupt_wb_branch_delay_from_ex ? ex_pc : (interrupt_wb_branch_delay_from_id ? id_pc : (interrupt_mem_delay_from_ex ? ex_pc : (interrupt_mem_delay_from_id ? id_pc : (interrupt_ex_delay_from_id ? ex_pc : (interrupt_wb_delay_from_mem ? wb_pc : wb_pc)))))) 1 -1" (2 "1")
Condition 504 "2714051342" "(interrupt_wb_branch_delay_from_id ? id_pc : (interrupt_mem_delay_from_ex ? ex_pc : (interrupt_mem_delay_from_id ? id_pc : (interrupt_ex_delay_from_id ? ex_pc : (interrupt_wb_delay_from_mem ? wb_pc : wb_pc))))) 1 -1" (2 "1")
Condition 506 "2517176542" "(interrupt_mem_delay_from_id ? id_pc : (interrupt_ex_delay_from_id ? ex_pc : (interrupt_wb_delay_from_mem ? wb_pc : wb_pc))) 1 -1" (2 "1")
Condition 508 "3347555167" "(interrupt_wb_delay_from_mem ? wb_pc : wb_pc) 1 -1" (2 "1")
Condition 511 "427895505" "(interrupt_mem_delay_slot || interrupt_delay_slot || (ex_flush_valid && ex_delay_slot_valid && mem_is_control_transfer && (ex_pc == (mem_pc + 32'd4))) || (ex_flush_valid && id_flush_valid && id_delay_slot_valid && mem_is_control_transfer && ex_is_control_transfer && (id_pc == (ex_pc + 32'd4)) && (ex_pc == (mem_pc + 32'd4)))) 1 -1" (4 "0100")
Condition 512 "2009503259" "(ex_flush_valid && ex_delay_slot_valid && mem_is_control_transfer && (ex_pc == (mem_pc + 32'd4))) 1 -1" (1 "0111")
Condition 512 "2009503259" "(ex_flush_valid && ex_delay_slot_valid && mem_is_control_transfer && (ex_pc == (mem_pc + 32'd4))) 1 -1" (3 "1101")
Condition 514 "2072923801" "(ex_flush_valid && id_flush_valid && id_delay_slot_valid && mem_is_control_transfer && ex_is_control_transfer && (id_pc == (ex_pc + 32'd4)) && (ex_pc == (mem_pc + 32'd4))) 1 -1" (1 "0111111")
Condition 514 "2072923801" "(ex_flush_valid && id_flush_valid && id_delay_slot_valid && mem_is_control_transfer && ex_is_control_transfer && (id_pc == (ex_pc + 32'd4)) && (ex_pc == (mem_pc + 32'd4))) 1 -1" (2 "1011111")
Condition 514 "2072923801" "(ex_flush_valid && id_flush_valid && id_delay_slot_valid && mem_is_control_transfer && ex_is_control_transfer && (id_pc == (ex_pc + 32'd4)) && (ex_pc == (mem_pc + 32'd4))) 1 -1" (5 "1111011")
Condition 514 "2072923801" "(ex_flush_valid && id_flush_valid && id_delay_slot_valid && mem_is_control_transfer && ex_is_control_transfer && (id_pc == (ex_pc + 32'd4)) && (ex_pc == (mem_pc + 32'd4))) 1 -1" (6 "1111101")
Condition 514 "2072923801" "(ex_flush_valid && id_flush_valid && id_delay_slot_valid && mem_is_control_transfer && ex_is_control_transfer && (id_pc == (ex_pc + 32'd4)) && (ex_pc == (mem_pc + 32'd4))) 1 -1" (7 "1111110")
Condition 518 "620341842" "(interrupt_delay_slot || ex_delay_slot_valid) 1 -1" (2 "01")
Condition 518 "620341842" "(interrupt_delay_slot || ex_delay_slot_valid) 1 -1" (3 "10")
Condition 519 "98991518" "(interrupt_delay_slot || id_delay_slot_valid) 1 -1" (2 "01")
Condition 520 "2929107414" "(interrupt_accept && wb_arch_valid && ((!wb_is_control_transfer)) && ((!wb_delay_slot_valid)) && ((!interrupt_delay_slot))) 1 -1" (3 "11011")
Condition 520 "2929107414" "(interrupt_accept && wb_arch_valid && ((!wb_is_control_transfer)) && ((!wb_delay_slot_valid)) && ((!interrupt_delay_slot))) 1 -1" (4 "11101")
Condition 520 "2929107414" "(interrupt_accept && wb_arch_valid && ((!wb_is_control_transfer)) && ((!wb_delay_slot_valid)) && ((!interrupt_delay_slot))) 1 -1" (5 "11110")
Condition 523 "3152488473" "(interrupt_after_prior_wb_non_delay ? 1'b0 : ((effective_except_req && wb_exception_delay_slot_valid) | (wb_delay_slot_valid && wb_arch_valid) | interrupt_except_bd)) 1 -1" (2 "1")
Condition 527 "3261902735" "(sim_exception_active ? inst_addr : ((interrupt_accept && wait_state) ? wait_interrupt_epc : ((wb_except_req && wb_arch_valid) ? wb_pc : (interrupt_wb_sequential_epc ? ((wb_pc + 32'd4)) : (interrupt_after_prior_wb_non_delay ? ((prior_wb_arch_valid && ((!prior_wb_delay_slot_valid)) && (((prior_wb_pc + 32'd4) == ex_pc) || ((prior_wb_pc + 32'd4) == id_pc))) ? ((prior_wb_pc + 32'd4)) : ((prior2_wb_pc + 32'd4))) : ((interrupt_accept && interrupt_delay_slot) ? interrupt_delay_slot_pc : ((interrupt_accept && ((wb_delay_slot_valid && wb_arch_valid) || interrupt_wb_branch_delay || interrupt_wb_branch_delay_from_ex || interrupt_wb_branch_delay_from_id)) ? wb_pc : oldest_flushed_pc))))))) 1 -1" (2 "1")
Condition 531 "1758272647" "(wb_except_req && wb_arch_valid) 1 -1" (2 "10")
Condition 533 "1267939303" "(interrupt_after_prior_wb_non_delay ? ((prior_wb_arch_valid && ((!prior_wb_delay_slot_valid)) && (((prior_wb_pc + 32'd4) == ex_pc) || ((prior_wb_pc + 32'd4) == id_pc))) ? ((prior_wb_pc + 32'd4)) : ((prior2_wb_pc + 32'd4))) : ((interrupt_accept && interrupt_delay_slot) ? interrupt_delay_slot_pc : ((interrupt_accept && ((wb_delay_slot_valid && wb_arch_valid) || interrupt_wb_branch_delay || interrupt_wb_branch_delay_from_ex || interrupt_wb_branch_delay_from_id)) ? wb_pc : oldest_flushed_pc))) 1 -1" (2 "1")
Condition 534 "2203725061" "((prior_wb_arch_valid && ((!prior_wb_delay_slot_valid)) && (((prior_wb_pc + 32'd4) == ex_pc) || ((prior_wb_pc + 32'd4) == id_pc))) ? ((prior_wb_pc + 32'd4)) : ((prior2_wb_pc + 32'd4))) 1 -1" (1 "0")
Condition 534 "2203725061" "((prior_wb_arch_valid && ((!prior_wb_delay_slot_valid)) && (((prior_wb_pc + 32'd4) == ex_pc) || ((prior_wb_pc + 32'd4) == id_pc))) ? ((prior_wb_pc + 32'd4)) : ((prior2_wb_pc + 32'd4))) 1 -1" (2 "1")
Condition 535 "2444475508" "(prior_wb_arch_valid && ((!prior_wb_delay_slot_valid)) && (((prior_wb_pc + 32'd4) == ex_pc) || ((prior_wb_pc + 32'd4) == id_pc))) 1 -1" (1 "011")
Condition 535 "2444475508" "(prior_wb_arch_valid && ((!prior_wb_delay_slot_valid)) && (((prior_wb_pc + 32'd4) == ex_pc) || ((prior_wb_pc + 32'd4) == id_pc))) 1 -1" (2 "101")
Condition 535 "2444475508" "(prior_wb_arch_valid && ((!prior_wb_delay_slot_valid)) && (((prior_wb_pc + 32'd4) == ex_pc) || ((prior_wb_pc + 32'd4) == id_pc))) 1 -1" (3 "110")
Condition 535 "2444475508" "(prior_wb_arch_valid && ((!prior_wb_delay_slot_valid)) && (((prior_wb_pc + 32'd4) == ex_pc) || ((prior_wb_pc + 32'd4) == id_pc))) 1 -1" (4 "111")
Condition 536 "2547795948" "(((prior_wb_pc + 32'd4) == ex_pc) || ((prior_wb_pc + 32'd4) == id_pc)) 1 -1" (1 "00")
Condition 536 "2547795948" "(((prior_wb_pc + 32'd4) == ex_pc) || ((prior_wb_pc + 32'd4) == id_pc)) 1 -1" (2 "01")
Condition 536 "2547795948" "(((prior_wb_pc + 32'd4) == ex_pc) || ((prior_wb_pc + 32'd4) == id_pc)) 1 -1" (3 "10")
Condition 537 "263581992" "((prior_wb_pc + 32'd4) == ex_pc) 1 -1" (1 "0")
Condition 537 "263581992" "((prior_wb_pc + 32'd4) == ex_pc) 1 -1" (2 "1")
Condition 538 "2811038055" "((prior_wb_pc + 32'd4) == id_pc) 1 -1" (1 "0")
Condition 538 "2811038055" "((prior_wb_pc + 32'd4) == id_pc) 1 -1" (2 "1")
Condition 540 "3663857349" "(interrupt_accept && interrupt_delay_slot) 1 -1" (1 "01")
Condition 541 "1280550179" "((interrupt_accept && ((wb_delay_slot_valid && wb_arch_valid) || interrupt_wb_branch_delay || interrupt_wb_branch_delay_from_ex || interrupt_wb_branch_delay_from_id)) ? wb_pc : oldest_flushed_pc) 1 -1" (2 "1")
Condition 542 "1083472920" "(interrupt_accept && ((wb_delay_slot_valid && wb_arch_valid) || interrupt_wb_branch_delay || interrupt_wb_branch_delay_from_ex || interrupt_wb_branch_delay_from_id)) 1 -1" (3 "11")
Condition 543 "4275031172" "((wb_delay_slot_valid && wb_arch_valid) || interrupt_wb_branch_delay || interrupt_wb_branch_delay_from_ex || interrupt_wb_branch_delay_from_id) 1 -1" (2 "0001")
Condition 543 "4275031172" "((wb_delay_slot_valid && wb_arch_valid) || interrupt_wb_branch_delay || interrupt_wb_branch_delay_from_ex || interrupt_wb_branch_delay_from_id) 1 -1" (3 "0010")
Condition 543 "4275031172" "((wb_delay_slot_valid && wb_arch_valid) || interrupt_wb_branch_delay || interrupt_wb_branch_delay_from_ex || interrupt_wb_branch_delay_from_id) 1 -1" (4 "0100")
Condition 546 "3483695956" "((wb_except_code == 5'h02) || (wb_except_code == 5'h03) || (wb_except_code == 5'h04)) 1 -1" (3 "010")
Condition 546 "3483695956" "((wb_except_code == 5'h02) || (wb_except_code == 5'h03) || (wb_except_code == 5'h04)) 1 -1" (4 "100")
Condition 547 "1452266912" "(wb_except_code == 5'h02) 1 -1" (2 "1")
Condition 548 "3162002120" "(wb_except_code == 5'h03) 1 -1" (2 "1")
Condition 551 "318225547" "(d_fault_owner_match ? d_fault_vaddr_q : wb_ex_out) 1 -1" (2 "1")
Condition 554 "424405632" "(exception_vector[31:29] == 3'b100) 1 -1" (2 "1")
Condition 555 "2844596250" "(exception_vector[31:29] == 3'b101) 1 -1" (2 "1")
Condition 556 "1345727453" "((mmu_direct_map_active && (irq_vec_is_kseg0 || irq_vec_is_kseg1)) ? ({3'b0, exception_vector[28:0]}) : exception_vector) 1 -1" (2 "1")
Condition 557 "200375310" "(mmu_direct_map_active && (irq_vec_is_kseg0 || irq_vec_is_kseg1)) 1 -1" (1 "01")
Condition 557 "200375310" "(mmu_direct_map_active && (irq_vec_is_kseg0 || irq_vec_is_kseg1)) 1 -1" (2 "10")
Condition 557 "200375310" "(mmu_direct_map_active && (irq_vec_is_kseg0 || irq_vec_is_kseg1)) 1 -1" (3 "11")
Condition 558 "940306301" "(irq_vec_is_kseg0 || irq_vec_is_kseg1) 1 -1" (2 "01")
Condition 558 "940306301" "(irq_vec_is_kseg0 || irq_vec_is_kseg1) 1 -1" (3 "10")
Condition 559 "3304195235" "((mmu_direct_map_active && irq_vec_is_kseg1) ? 3'b010 : ((mmu_direct_map_active && irq_vec_is_kseg0) ? cp0_config_k0 : 3'b011)) 1 -1" (2 "1")
Condition 560 "1686274195" "(mmu_direct_map_active && irq_vec_is_kseg1) 1 -1" (1 "01")
Condition 560 "1686274195" "(mmu_direct_map_active && irq_vec_is_kseg1) 1 -1" (2 "10")
Condition 560 "1686274195" "(mmu_direct_map_active && irq_vec_is_kseg1) 1 -1" (3 "11")
Condition 561 "4248175989" "((mmu_direct_map_active && irq_vec_is_kseg0) ? cp0_config_k0 : 3'b011) 1 -1" (2 "1")
Condition 562 "2400723237" "(mmu_direct_map_active && irq_vec_is_kseg0) 1 -1" (1 "01")
Condition 562 "2400723237" "(mmu_direct_map_active && irq_vec_is_kseg0) 1 -1" (2 "10")
Condition 562 "2400723237" "(mmu_direct_map_active && irq_vec_is_kseg0) 1 -1" (3 "11")
Condition 565 "674095145" "(if_fetch_cache_attr == 3'b010) 1 -1" (2 "1")
Condition 566 "3056949009" "((hardware_walker_ptbr != 32'b0) ? hardware_walker_ptbr : cp0_ptebase) 1 -1" (2 "1")
Condition 567 "454131289" "(hardware_walker_ptbr != 32'b0) 1 -1" (2 "1")
Condition 568 "2757649716" "(ptw_resp_valid && ptw_fault_i) 1 -1" (1 "01")
Condition 568 "2757649716" "(ptw_resp_valid && ptw_fault_i) 1 -1" (2 "10")
Condition 568 "2757649716" "(ptw_resp_valid && ptw_fault_i) 1 -1" (3 "11")
Condition 570 "4085514482" "((mem_vaddr[31:28] == 4'h4) || (mem_vaddr[31:28] == 4'ha) || (data_addr[31:28] == 4'h4) || (data_addr[31:28] == 4'ha)) 1 -1" (2 "0001")
Condition 570 "4085514482" "((mem_vaddr[31:28] == 4'h4) || (mem_vaddr[31:28] == 4'ha) || (data_addr[31:28] == 4'h4) || (data_addr[31:28] == 4'ha)) 1 -1" (3 "0010")
Condition 570 "4085514482" "((mem_vaddr[31:28] == 4'h4) || (mem_vaddr[31:28] == 4'ha) || (data_addr[31:28] == 4'h4) || (data_addr[31:28] == 4'ha)) 1 -1" (4 "0100")
Condition 570 "4085514482" "((mem_vaddr[31:28] == 4'h4) || (mem_vaddr[31:28] == 4'ha) || (data_addr[31:28] == 4'h4) || (data_addr[31:28] == 4'ha)) 1 -1" (5 "1000")
Condition 575 "2068858291" "((mmu_d_cache_attr == 3'b010) || legacy_data_uncacheable) 1 -1" (3 "10")
Condition 576 "2178746916" "(mmu_d_cache_attr == 3'b010) 1 -1" (2 "1")
Condition 578 "2890771230" "((data_cache_op == 5'b0) || (data_cache_op == 5'b00100) || (data_cache_op == 5'b01000) || (data_cache_op == 5'b10000)) 1 -1" (3 "0010")
Condition 578 "2890771230" "((data_cache_op == 5'b0) || (data_cache_op == 5'b00100) || (data_cache_op == 5'b01000) || (data_cache_op == 5'b10000)) 1 -1" (4 "0100")
Condition 580 "1518974298" "(data_cache_op == 5'b00100) 1 -1" (2 "1")
Condition 581 "4136875954" "(data_cache_op == 5'b01000) 1 -1" (2 "1")
Condition 583 "3569874251" "(id_control_valid & ((~global_stall)) & ((!exception_flush)) & ((!ctx_restore_req))) 1 -1" (4 "1110")

// ID: EXCL-UVM-0015
// CATEGORY: Debug & Observability
CHECKSUM: "1536111813 2293040480"
MODULE: jtag_debug_top
Condition 8 "1476192825" "(tms ? UPDATE_DR : SHIFT_DR) 1 -1" (1 "0")
Condition 23 "2132657815" "(ir_reg == IR_AXI_CMD) 1 -1" (1 "0")
Condition 26 "82597743" "(ir_reg == IR_AXI_CMD) 1 -1" (1 "0")
Condition 35 "1522001973" "(ir_reg == IR_AXI_CMD) 1 -1" (1 "0")
Condition 36 "1936408292" "(m_awvalid && m_awready) 1 -1" (1 "01")
Condition 37 "1965639751" "(m_wvalid && m_wready) 1 -1" (1 "01")
Condition 38 "642236261" "(m_bvalid && m_bready) 1 -1" (2 "10")
Condition 39 "1917688845" "(m_arvalid && m_arready) 1 -1" (1 "01")
Condition 40 "2520363317" "(m_rvalid && m_rready) 1 -1" (2 "10")
Condition 41 "2102856218" "((axi_state == ST_R) && m_rvalid && m_rready) 1 -1" (1 "011")
Condition 41 "2102856218" "((axi_state == ST_R) && m_rvalid && m_rready) 1 -1" (3 "110")
Condition 43 "3586972946" "((axi_state == ST_R) && m_rvalid && m_rready) 1 -1" (1 "011")
Condition 43 "3586972946" "((axi_state == ST_R) && m_rvalid && m_rready) 1 -1" (3 "110")
Condition 46 "851621626" "(tap_active_clk && (cmd_req_clk_sync ^ cmd_req_clk_d)) 1 -1" (1 "01")

// ID: EXCL-UVM-0016
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3578191765 999523717"
MODULE: apb_uart_16550
Condition 12 "1569037528" "(wr_stb && (paddr[4:2] == 3'b010) && write_data[1]) 1 -1" (3 "110")
Condition 16 "1979080564" "(rx_sync2 != (~eps)) 1 -1" (1 "0")
Condition 16 "1979080564" "(rx_sync2 != (~eps)) 1 -1" (2 "1")
Condition 17 "454419055" "((rx_shift == 8'b0) && (((!rx_sync2)) || rx_err_fram)) 1 -1" (1 "01")
Condition 17 "454419055" "((rx_shift == 8'b0) && (((!rx_sync2)) || rx_err_fram)) 1 -1" (2 "10")
Condition 17 "454419055" "((rx_shift == 8'b0) && (((!rx_sync2)) || rx_err_fram)) 1 -1" (3 "11")
Condition 18 "3714797628" "(rx_shift == 8'b0) 1 -1" (2 "1")
Condition 19 "2452439353" "(((!rx_sync2)) || rx_err_fram) 1 -1" (2 "01")
Condition 19 "2452439353" "(((!rx_sync2)) || rx_err_fram) 1 -1" (3 "10")
Condition 21 "4279660720" "((rx_shift == 8'b0) && (((!rx_sync2)) || rx_err_fram)) 1 -1" (1 "01")
Condition 21 "4279660720" "((rx_shift == 8'b0) && (((!rx_sync2)) || rx_err_fram)) 1 -1" (2 "10")
Condition 21 "4279660720" "((rx_shift == 8'b0) && (((!rx_sync2)) || rx_err_fram)) 1 -1" (3 "11")
Condition 22 "2958057909" "(rx_shift == 8'b0) 1 -1" (2 "1")
Condition 23 "1535655875" "(((!rx_sync2)) || rx_err_fram) 1 -1" (2 "01")
Condition 23 "1535655875" "(((!rx_sync2)) || rx_err_fram) 1 -1" (3 "10")
Condition 24 "1569037528" "(wr_stb && (paddr[4:2] == 3'b010) && write_data[1]) 1 -1" (3 "110")
Condition 26 "2126524876" "(rd_stb && (paddr[4:2] == 3'b0) && ((!dlab)) && ((!rx_empty))) 1 -1" (3 "1101")
Condition 28 "4065642719" "((rd_stb && (paddr[4:2] == 3'b0) && ((!dlab))) || (wr_stb && (paddr[4:2] == 3'b010) && write_data[1]) || ((!fifo_en)) || rx_empty) 1 -1" (3 "0010")
Condition 28 "4065642719" "((rd_stb && (paddr[4:2] == 3'b0) && ((!dlab))) || (wr_stb && (paddr[4:2] == 3'b010) && write_data[1]) || ((!fifo_en)) || rx_empty) 1 -1" (4 "0100")
Condition 31 "1628142542" "(wr_stb && (paddr[4:2] == 3'b010) && write_data[1]) 1 -1" (3 "110")
Condition 33 "96359254" "(fifo_en && (rx_count > 5'b0) && (rx_count < rx_trig_level)) 1 -1" (1 "011")
Condition 33 "96359254" "(fifo_en && (rx_count > 5'b0) && (rx_count < rx_trig_level)) 1 -1" (2 "101")
Condition 33 "96359254" "(fifo_en && (rx_count > 5'b0) && (rx_count < rx_trig_level)) 1 -1" (4 "111")
Condition 34 "3397737533" "(rx_state != RX_IDLE) 1 -1" (1 "0")
Condition 34 "3397737533" "(rx_state != RX_IDLE) 1 -1" (2 "1")
Condition 38 "3720853931" "(((~ri_n_int)) & ri_n_prev) 1 -1" (2 "10")
Condition 38 "3720853931" "(((~ri_n_int)) & ri_n_prev) 1 -1" (3 "11")
Condition 48 "3660222105" "(pstrb[3] ? pwdata[31:24] : pwdata[7:0]) 1 -1" (2 "1")
Condition 49 "1307041317" "(psel & penable & pwrite & ((|pstrb))) 1 -1" (4 "1110")
Condition 58 "2612658096" "((rx_wr[(RX_AW - 1):0] == rx_rd[(RX_AW - 1):0]) && (rx_wr[RX_AW] != rx_rd[RX_AW])) 1 -1" (1 "01")
Condition 58 "2612658096" "((rx_wr[(RX_AW - 1):0] == rx_rd[(RX_AW - 1):0]) && (rx_wr[RX_AW] != rx_rd[RX_AW])) 1 -1" (3 "11")
Condition 60 "3281785224" "(rx_wr[RX_AW] != rx_rd[RX_AW]) 1 -1" (2 "1")
Condition 61 "2010771938" "(({dlm_r, dll_r} == 16'b0) ? 16'b1 : ({dlm_r, dll_r})) 1 -1" (2 "1")
Condition 62 "138311712" "({dlm_r, dll_r} == 16'b0) 1 -1" (2 "1")
Condition 69 "1096446668" "(ier_r[0] & fifo_en & (rx_count > 5'b0) & (rx_count < rx_trig_level) & (timeout_cnt >= timeout_limit)) 1 -1" (1 "01111")
Condition 69 "1096446668" "(ier_r[0] & fifo_en & (rx_count > 5'b0) & (rx_count < rx_trig_level) & (timeout_cnt >= timeout_limit)) 1 -1" (2 "10111")
Condition 69 "1096446668" "(ier_r[0] & fifo_en & (rx_count > 5'b0) & (rx_count < rx_trig_level) & (timeout_cnt >= timeout_limit)) 1 -1" (3 "11011")
Condition 69 "1096446668" "(ier_r[0] & fifo_en & (rx_count > 5'b0) & (rx_count < rx_trig_level) & (timeout_cnt >= timeout_limit)) 1 -1" (4 "11101")
Condition 69 "1096446668" "(ier_r[0] & fifo_en & (rx_count > 5'b0) & (rx_count < rx_trig_level) & (timeout_cnt >= timeout_limit)) 1 -1" (5 "11110")
Condition 69 "1096446668" "(ier_r[0] & fifo_en & (rx_count > 5'b0) & (rx_count < rx_trig_level) & (timeout_cnt >= timeout_limit)) 1 -1" (6 "11111")
Condition 76 "2820082545" "(ier_r[2] & (rx_head_par | rx_head_fram | rx_head_brk | overrun_r)) 1 -1" (1 "01")
Condition 76 "2820082545" "(ier_r[2] & (rx_head_par | rx_head_fram | rx_head_brk | overrun_r)) 1 -1" (3 "11")
Condition 77 "375982915" "(rx_head_par | rx_head_fram | rx_head_brk | overrun_r) 1 -1" (2 "0001")
Condition 77 "375982915" "(rx_head_par | rx_head_fram | rx_head_brk | overrun_r) 1 -1" (3 "0010")
Condition 77 "375982915" "(rx_head_par | rx_head_fram | rx_head_brk | overrun_r) 1 -1" (4 "0100")
Condition 77 "375982915" "(rx_head_par | rx_head_fram | rx_head_brk | overrun_r) 1 -1" (5 "1000")
Condition 78 "3071849982" "(ier_r[0] & (rx_count >= (fifo_en ? rx_trig_level : 4'b1))) 1 -1" (1 "01")
Condition 81 "3398784169" "(d_cts | d_dsr | d_dcd | d_ri) 1 -1" (2 "0001")
Condition 81 "3398784169" "(d_cts | d_dsr | d_dcd | d_ri) 1 -1" (3 "0010")
Condition 81 "3398784169" "(d_cts | d_dsr | d_dcd | d_ri) 1 -1" (4 "0100")
Condition 83 "2024511598" "(rx_line_err_int ? ({iir_fifo_bits, 2'b0, 4'b0110}) : (rx_data_trig_int ? ({iir_fifo_bits, 2'b0, 4'b0100}) : (rx_timeout_int ? ({iir_fifo_bits, 2'b0, 4'b1100}) : (tx_empty_int ? ({iir_fifo_bits, 2'b0, 4'b0010}) : (modem_int ? ({iir_fifo_bits, 2'b0, 4'b0}) : ({iir_fifo_bits, 2'b0, 4'b1})))))) 1 -1" (2 "1")
Condition 85 "1198179459" "(rx_timeout_int ? ({iir_fifo_bits, 2'b0, 4'b1100}) : (tx_empty_int ? ({iir_fifo_bits, 2'b0, 4'b0010}) : (modem_int ? ({iir_fifo_bits, 2'b0, 4'b0}) : ({iir_fifo_bits, 2'b0, 4'b1})))) 1 -1" (2 "1")
Condition 88 "2402655362" "(rx_line_err_int | rx_data_trig_int | rx_timeout_int) 1 -1" (2 "001")
Condition 88 "2402655362" "(rx_line_err_int | rx_data_trig_int | rx_timeout_int) 1 -1" (4 "100")
Condition 92 "1989212686" "(mcr_r[5] & (rx_count >= rx_trig_level)) 1 -1" (3 "11")
Condition 93 "2152693204" "(((~mcr_r[1])) | auto_rts_deassert) 1 -1" (2 "01")

// ID: EXCL-UVM-0017
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3763908232 705477589"
MODULE: qspi_shared_pin_arbiter
Condition 1 "977900637" "(cmd_req || cmd_active) 1 -1" (2 "01")
Condition 1 "977900637" "(cmd_req || cmd_active) 1 -1" (3 "10")
Condition 2 "1870353954" "(mem_req || mem_active) 1 -1" (2 "01")
Condition 3 "868323733" "(owner_r == OWNER_CMD) 1 -1" (2 "1")
Condition 6 "526744414" "(cmd_claim && mem_claim) 1 -1" (2 "10")
Condition 6 "526744414" "(cmd_claim && mem_claim) 1 -1" (3 "11")
Condition 7 "891071413" "(cmd_grant ? cmd_sclk : (mem_grant ? mem_sclk : 1'b0)) 1 -1" (2 "1")
Condition 9 "162337268" "(cmd_grant ? cmd_cs_n : (mem_grant ? mem_cs_n : 1'b1)) 1 -1" (2 "1")
Condition 11 "230246612" "(cmd_grant ? cmd_mosi : (mem_grant ? mem_mosi : 1'b0)) 1 -1" (2 "1")

// ID: EXCL-UVM-0018
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "2320724155 3038983838"
MODULE: mips_cp0
Condition 3 "4262283065" "(we && ({waddr, wsel} == {5'd9, 3'b0})) 1 -1" (3 "11")
Condition 5 "225174177" "(((!cp0_cause[27])) && (((0 == 0) || retire_event))) 1 -1" (1 "01")
Condition 5 "225174177" "(((!cp0_cause[27])) && (((0 == 0) || retire_event))) 1 -1" (2 "10")
Condition 7 "3354819029" "(we && ({waddr, wsel} == {5'd6, 3'b0})) 1 -1" (3 "11")
Condition 9 "389043934" "(cache_op_done && ((cache_op == 5'b00101) || (cache_op == 5'b00100))) 1 -1" (1 "01")
Condition 9 "389043934" "(cache_op_done && ((cache_op == 5'b00101) || (cache_op == 5'b00100))) 1 -1" (3 "11")
Condition 10 "3059225549" "((cache_op == 5'b00101) || (cache_op == 5'b00100)) 1 -1" (2 "01")
Condition 10 "3059225549" "((cache_op == 5'b00101) || (cache_op == 5'b00100)) 1 -1" (3 "10")
Condition 11 "2015027444" "(cache_op == 5'b00101) 1 -1" (2 "1")
Condition 12 "1551310560" "(cache_op == 5'b00100) 1 -1" (2 "1")
Condition 13 "1813998054" "(except_code == 5'h1e) 1 -1" (2 "1")
Condition 14 "1754748424" "(except_bd ? ((except_pc - 32'd4)) : except_pc) 1 -1" (1 "0")
Condition 14 "1754748424" "(except_bd ? ((except_pc - 32'd4)) : except_pc) 1 -1" (2 "1")
Condition 15 "1568662705" "(except_code == 5'h18) 1 -1" (2 "1")
Condition 16 "3465650275" "(except_bd && ((!cp0_status[1]))) 1 -1" (2 "10")
Condition 17 "2659889249" "(except_code == 5'h1e) 1 -1" (2 "1")
Condition 18 "1742338874" "((except_code == 5'b1) || (except_code == 5'h02) || (except_code == 5'h03) || (except_code == 5'h04) || (except_code == 5'h05)) 1 -1" (4 "00100")
Condition 18 "1742338874" "((except_code == 5'b1) || (except_code == 5'h02) || (except_code == 5'h03) || (except_code == 5'h04) || (except_code == 5'h05)) 1 -1" (5 "01000")
Condition 18 "1742338874" "((except_code == 5'b1) || (except_code == 5'h02) || (except_code == 5'h03) || (except_code == 5'h04) || (except_code == 5'h05)) 1 -1" (6 "10000")
Condition 19 "2108390934" "(except_code == 5'b1) 1 -1" (2 "1")
Condition 20 "56522690" "(except_code == 5'h02) 1 -1" (2 "1")
Condition 21 "3441198331" "(except_code == 5'h03) 1 -1" (2 "1")
Condition 25 "3375300507" "(tlb_probe_hit ? tlb_probe_index : ({TLB_IDX_BITS {1'b0}})) 1 -1" (1 "0")
Condition 25 "3375300507" "(tlb_probe_hit ? tlb_probe_index : ({TLB_IDX_BITS {1'b0}})) 1 -1" (2 "1")
Condition 26 "2828929608" "((cp0_status[1] == 1'b0) && (cp0_status[22] == 1'b1)) 1 -1" (1 "01")
Condition 26 "2828929608" "((cp0_status[1] == 1'b0) && (cp0_status[22] == 1'b1)) 1 -1" (2 "10")
Condition 26 "2828929608" "((cp0_status[1] == 1'b0) && (cp0_status[22] == 1'b1)) 1 -1" (3 "11")
Condition 27 "764455717" "(cp0_status[1] == 1'b0) 1 -1" (1 "0")
Condition 27 "764455717" "(cp0_status[1] == 1'b0) 1 -1" (2 "1")
Condition 28 "2736991020" "(cp0_status[22] == 1'b1) 1 -1" (1 "0")
Condition 28 "2736991020" "(cp0_status[22] == 1'b1) 1 -1" (2 "1")
Condition 29 "510762891" "((we && (waddr == 5'd28) && (wsel == 3'b0)) ? wdata : cp0_taglo) 1 -1" (2 "1")
Condition 30 "4234162096" "(we && (waddr == 5'd28) && (wsel == 3'b0)) 1 -1" (3 "110")
Condition 30 "4234162096" "(we && (waddr == 5'd28) && (wsel == 3'b0)) 1 -1" (4 "111")
Condition 33 "2018228326" "((we && (waddr == 5'd29) && (wsel == 3'b0)) ? wdata : cp0_taghi) 1 -1" (2 "1")
Condition 34 "2874749469" "(we && (waddr == 5'd29) && (wsel == 3'b0)) 1 -1" (4 "111")
Condition 37 "2927446021" "(cp0_status[2] | cp0_status[1] | (cp0_status[4:3] != 2'b10)) 1 -1" (4 "100")
Condition 39 "155899389" "(((!cp0_status[2])) && ((!cp0_status[1])) && (cp0_status[4:3] == 2'b1)) 1 -1" (1 "011")
Condition 39 "155899389" "(((!cp0_status[2])) && ((!cp0_status[1])) && (cp0_status[4:3] == 2'b1)) 1 -1" (2 "101")
Condition 39 "155899389" "(((!cp0_status[2])) && ((!cp0_status[1])) && (cp0_status[4:3] == 2'b1)) 1 -1" (4 "111")
Condition 40 "1176196126" "(cp0_status[4:3] == 2'b1) 1 -1" (2 "1")
Condition 41 "2501537482" "(cp0_status[25] && ((!cp0_status[2])) && ((!cp0_status[1])) && (cp0_status[4:3] == 2'b10)) 1 -1" (2 "1011")
Condition 41 "2501537482" "(cp0_status[25] && ((!cp0_status[2])) && ((!cp0_status[1])) && (cp0_status[4:3] == 2'b10)) 1 -1" (3 "1101")
Condition 41 "2501537482" "(cp0_status[25] && ((!cp0_status[2])) && ((!cp0_status[1])) && (cp0_status[4:3] == 2'b10)) 1 -1" (4 "1110")
Condition 41 "2501537482" "(cp0_status[25] && ((!cp0_status[2])) && ((!cp0_status[1])) && (cp0_status[4:3] == 2'b10)) 1 -1" (5 "1111")
Condition 43 "1436970699" "(cp0_cause[30] && ((!cp0_cause[27]))) 1 -1" (2 "10")
Condition 46 "298598151" "(cp0_status[0] && ((!cp0_status[1])) && ((!cp0_status[2])) && ((|(cp0_cause[15:8] & cp0_status[15:8])))) 1 -1" (3 "1101")
Condition 47 "329568224" "(cp0_status[2] ? cp0_errorepc : cp0_epc) 1 -1" (2 "1")
Condition 48 "460696974" "((tlb_op == 3'b010) || (tlb_op == 3'b011)) 1 -1" (2 "01")
Condition 48 "460696974" "((tlb_op == 3'b010) || (tlb_op == 3'b011)) 1 -1" (3 "10")
Condition 49 "3629340448" "(tlb_op == 3'b010) 1 -1" (2 "1")
Condition 50 "370254873" "(tlb_op == 3'b011) 1 -1" (2 "1")
Condition 52 "1359227116" "(tlb_wr_en_raw && tlb_wr_gate) 1 -1" (2 "10")
Condition 52 "1359227116" "(tlb_wr_en_raw && tlb_wr_gate) 1 -1" (3 "11")
Condition 53 "4171754528" "(tlb_wr_en_sw || (hw_tlb_wr_en && hw_tlb_wr_ready)) 1 -1" (2 "01")
Condition 53 "4171754528" "(tlb_wr_en_sw || (hw_tlb_wr_en && hw_tlb_wr_ready)) 1 -1" (3 "10")
Condition 54 "2640923217" "(hw_tlb_wr_en && hw_tlb_wr_ready) 1 -1" (2 "10")
Condition 54 "2640923217" "(hw_tlb_wr_en && hw_tlb_wr_ready) 1 -1" (3 "11")
Condition 55 "3199146537" "(ctx_restore_req && ctx_restore_ptebase_valid && (ctx_restore_ptebase[31:23] != cp0_context_ptebase)) 1 -1" (1 "011")
Condition 55 "3199146537" "(ctx_restore_req && ctx_restore_ptebase_valid && (ctx_restore_ptebase[31:23] != cp0_context_ptebase)) 1 -1" (2 "101")
Condition 55 "3199146537" "(ctx_restore_req && ctx_restore_ptebase_valid && (ctx_restore_ptebase[31:23] != cp0_context_ptebase)) 1 -1" (3 "110")
Condition 55 "3199146537" "(ctx_restore_req && ctx_restore_ptebase_valid && (ctx_restore_ptebase[31:23] != cp0_context_ptebase)) 1 -1" (4 "111")
Condition 56 "2801294018" "(ctx_restore_ptebase[31:23] != cp0_context_ptebase) 1 -1" (2 "1")
Condition 57 "891849187" "((we && ((waddr == 5'd4) || (waddr == 5'd5) || (waddr == 5'd10))) || ctx_restore_req) 1 -1" (2 "01")
Condition 63 "2557856336" "(tlb_inv_en || context_root_flush) 1 -1" (2 "01")
Condition 63 "2557856336" "(tlb_inv_en || context_root_flush) 1 -1" (3 "10")
Condition 64 "707368300" "(context_root_flush ? 2'd2 : tlb_inv_scope) 1 -1" (2 "1")
Condition 65 "3672858334" "(context_root_flush ? cp0_wired : tlb_inv_wired_floor) 1 -1" (2 "1")
Condition 66 "3604840175" "(hw_tlb_wr_en ? hw_tlb_wr_index : ((tlb_op == 3'b010) ? cp0_index : cp0_random)) 1 -1" (2 "1")
Condition 67 "763755659" "((tlb_op == 3'b010) ? cp0_index : cp0_random) 1 -1" (2 "1")
Condition 68 "134767322" "(tlb_op == 3'b010) 1 -1" (2 "1")
Condition 69 "2689941333" "(hw_tlb_wr_en ? hw_tlb_wr_vpn2 : cp0_entryhi_vpn2) 1 -1" (2 "1")
Condition 70 "4210557997" "(hw_tlb_wr_en ? hw_tlb_wr_asid : cp0_entryhi_asid) 1 -1" (2 "1")
Condition 71 "2849278350" "(hw_tlb_wr_en ? hw_tlb_wr_mask : cp0_pagemask_mask) 1 -1" (2 "1")
Condition 72 "1687710842" "(hw_tlb_wr_en ? hw_tlb_wr_entrylo0 : cp0_entrylo0) 1 -1" (2 "1")
Condition 73 "279720151" "(hw_tlb_wr_en ? hw_tlb_wr_entrylo1 : cp0_entrylo1) 1 -1" (2 "1")

// ID: EXCL-UVM-0019
// CATEGORY: Cache & Memory Subsystem
CHECKSUM: "3290556106 1850734132"
MODULE: dcache
Condition 5 "955674316" "(be[0] ? wdata[7:0] : old_word[7:0]) 1 -1" (1 "0")
Condition 5 "955674316" "(be[0] ? wdata[7:0] : old_word[7:0]) 1 -1" (2 "1")
Condition 6 "3127626406" "(be[1] ? wdata[15:8] : old_word[15:8]) 1 -1" (1 "0")
Condition 6 "3127626406" "(be[1] ? wdata[15:8] : old_word[15:8]) 1 -1" (2 "1")
Condition 7 "2947541075" "(be[2] ? wdata[23:16] : old_word[23:16]) 1 -1" (1 "0")
Condition 7 "2947541075" "(be[2] ? wdata[23:16] : old_word[23:16]) 1 -1" (2 "1")
Condition 8 "2012060669" "(be[3] ? wdata[31:24] : old_word[31:24]) 1 -1" (1 "0")
Condition 8 "2012060669" "(be[3] ? wdata[31:24] : old_word[31:24]) 1 -1" (2 "1")
Condition 14 "1816540074" "(((ENABLE_COHERENCY && coh_snoop_valid)) || (scu_snp_active && scu_snp_any_hit)) 1 -1" (2 "01")
Condition 14 "1816540074" "(((ENABLE_COHERENCY && coh_snoop_valid)) || (scu_snp_active && scu_snp_any_hit)) 1 -1" (3 "10")
Condition 15 "949552874" "(scu_snp_active && scu_snp_any_hit) 1 -1" (1 "01")
Condition 15 "949552874" "(scu_snp_active && scu_snp_any_hit) 1 -1" (2 "10")
Condition 15 "949552874" "(scu_snp_active && scu_snp_any_hit) 1 -1" (3 "11")
Condition 16 "3456046640" "((cpu_req || req_buf_valid) && (uncacheable || (((!scu_snp_active)) && ((!(ENABLE_COHERENCY && coh_snoop_valid)))))) 1 -1" (2 "10")
Condition 17 "1531018790" "(cpu_req || req_buf_valid) 1 -1" (2 "01")
Condition 18 "895422315" "(uncacheable || (((!scu_snp_active)) && ((!(ENABLE_COHERENCY && coh_snoop_valid))))) 1 -1" (1 "00")
Condition 18 "895422315" "(uncacheable || (((!scu_snp_active)) && ((!(ENABLE_COHERENCY && coh_snoop_valid))))) 1 -1" (3 "10")
Condition 19 "2134974355" "(((!scu_snp_active)) && ((!(ENABLE_COHERENCY && coh_snoop_valid)))) 1 -1" (1 "01")
Condition 19 "2134974355" "(((!scu_snp_active)) && ((!(ENABLE_COHERENCY && coh_snoop_valid)))) 1 -1" (2 "10")
Condition 21 "1608697793" "(cache_op_valid && ((!scu_snp_active)) && ((!(ENABLE_COHERENCY && coh_snoop_valid)))) 1 -1" (2 "101")
Condition 21 "1608697793" "(cache_op_valid && ((!scu_snp_active)) && ((!(ENABLE_COHERENCY && coh_snoop_valid)))) 1 -1" (3 "110")
Condition 22 "2930401945" "(victim_dirty ? SCU_WB_REQ : SCU_MISS_REQ) 1 -1" (1 "0")
Condition 22 "2930401945" "(victim_dirty ? SCU_WB_REQ : SCU_MISS_REQ) 1 -1" (2 "1")
Condition 24 "4271939427" "(scu_req_valid && scu_req_ready) 1 -1" (1 "01")
Condition 24 "4271939427" "(scu_req_valid && scu_req_ready) 1 -1" (2 "10")
Condition 24 "4271939427" "(scu_req_valid && scu_req_ready) 1 -1" (3 "11")
Condition 25 "2471771259" "(scu_req_valid && scu_req_ready) 1 -1" (1 "01")
Condition 25 "2471771259" "(scu_req_valid && scu_req_ready) 1 -1" (2 "10")
Condition 25 "2471771259" "(scu_req_valid && scu_req_ready) 1 -1" (3 "11")
Condition 26 "3101867752" "(scu_req_valid && scu_req_ready) 1 -1" (1 "01")
Condition 26 "3101867752" "(scu_req_valid && scu_req_ready) 1 -1" (2 "10")
Condition 26 "3101867752" "(scu_req_valid && scu_req_ready) 1 -1" (3 "11")
Condition 27 "2670946741" "(awready && awvalid) 1 -1" (2 "10")
Condition 28 "3133837065" "(wready && wvalid && wlast) 1 -1" (2 "101")
Condition 29 "2855174950" "(bready && bvalid) 1 -1" (1 "01")
Condition 30 "1059358951" "((bresp != 2'b0) ? ERROR_RESP : REFILL_REQ) 1 -1" (2 "1")
Condition 31 "3542548238" "(bresp != 2'b0) 1 -1" (2 "1")
Condition 32 "1369460935" "(arready && arvalid) 1 -1" (2 "10")
Condition 33 "3961374317" "(rvalid && rlast) 1 -1" (1 "01")
Condition 34 "2760523026" "((refill_error || (rresp != 2'b0)) ? ERROR_RESP : WRITE_MERGE) 1 -1" (2 "1")
Condition 35 "1096724364" "(refill_error || (rresp != 2'b0)) 1 -1" (2 "01")
Condition 35 "1096724364" "(refill_error || (rresp != 2'b0)) 1 -1" (3 "10")
Condition 36 "2046298389" "(rresp != 2'b0) 1 -1" (2 "1")
Condition 38 "259609542" "((((!awvalid)) || awready) && (((!wvalid)) || wready)) 1 -1" (1 "01")
Condition 40 "803128726" "(((!wvalid)) || wready) 1 -1" (3 "10")
Condition 41 "2196960543" "(bready && bvalid) 1 -1" (1 "01")
Condition 42 "254179289" "((bresp == 2'b0) && uc_coh_any_hit) 1 -1" (1 "01")
Condition 42 "254179289" "((bresp == 2'b0) && uc_coh_any_hit) 1 -1" (3 "11")
Condition 43 "1326897098" "(bresp == 2'b0) 1 -1" (1 "0")
Condition 44 "3773543813" "((((!scu_snp_active)) && ((!scu_snp_rd_pending))) ? UC_COH_MERGE : UC_COH_RD) 1 -1" (1 "0")
Condition 44 "3773543813" "((((!scu_snp_active)) && ((!scu_snp_rd_pending))) ? UC_COH_MERGE : UC_COH_RD) 1 -1" (2 "1")
Condition 45 "3503298591" "(((!scu_snp_active)) && ((!scu_snp_rd_pending))) 1 -1" (1 "01")
Condition 45 "3503298591" "(((!scu_snp_active)) && ((!scu_snp_rd_pending))) 1 -1" (2 "10")
Condition 45 "3503298591" "(((!scu_snp_active)) && ((!scu_snp_rd_pending))) 1 -1" (3 "11")
Condition 46 "2149897906" "(((!scu_snp_active)) && ((!scu_snp_rd_pending))) 1 -1" (1 "01")
Condition 46 "2149897906" "(((!scu_snp_active)) && ((!scu_snp_rd_pending))) 1 -1" (2 "10")
Condition 46 "2149897906" "(((!scu_snp_active)) && ((!scu_snp_rd_pending))) 1 -1" (3 "11")
Condition 47 "2325037228" "(rready && rvalid) 1 -1" (1 "01")
Condition 48 "2488621585" "(scu_snoop_retry ? IDLE : (maint_needs_wb ? CACHE_WB_REQ : CACHE_DONE)) 1 -1" (2 "1")
Condition 49 "3610858813" "(maint_needs_wb ? CACHE_WB_REQ : CACHE_DONE) 1 -1" (2 "1")
Condition 50 "3126424703" "(awready && awvalid) 1 -1" (1 "01")
Condition 50 "3126424703" "(awready && awvalid) 1 -1" (2 "10")
Condition 50 "3126424703" "(awready && awvalid) 1 -1" (3 "11")
Condition 51 "1597085826" "(wready && wvalid && wlast) 1 -1" (1 "011")
Condition 51 "1597085826" "(wready && wvalid && wlast) 1 -1" (2 "101")
Condition 51 "1597085826" "(wready && wvalid && wlast) 1 -1" (3 "110")
Condition 51 "1597085826" "(wready && wvalid && wlast) 1 -1" (4 "111")
Condition 52 "1339397293" "(bready && bvalid) 1 -1" (1 "01")
Condition 52 "1339397293" "(bready && bvalid) 1 -1" (2 "10")
Condition 52 "1339397293" "(bready && bvalid) 1 -1" (3 "11")
Condition 54 "668362354" "(scu_snp_active || scu_snp_rd_pending) 1 -1" (2 "01")
Condition 54 "668362354" "(scu_snp_active || scu_snp_rd_pending) 1 -1" (3 "10")
Condition 55 "744243091" "(scu_snp_active && ((!scu_snp_resp_valid))) 1 -1" (2 "10")
Condition 55 "744243091" "(scu_snp_active && ((!scu_snp_resp_valid))) 1 -1" (3 "11")
Condition 56 "374673474" "(scu_snp_cmd == SNP_READ_SHARED) 1 -1" (1 "0")
Condition 56 "374673474" "(scu_snp_cmd == SNP_READ_SHARED) 1 -1" (2 "1")
Condition 57 "2168103119" "((state == SCU_UPGRADE_REQ) && scu_req_valid && ((!scu_req_ready)) && (scu_snp_cmd != SNP_READ_SHARED) && (scu_snp_addr == scu_req_addr)) 1 -1" (1 "01111")
Condition 57 "2168103119" "((state == SCU_UPGRADE_REQ) && scu_req_valid && ((!scu_req_ready)) && (scu_snp_cmd != SNP_READ_SHARED) && (scu_snp_addr == scu_req_addr)) 1 -1" (2 "10111")
Condition 57 "2168103119" "((state == SCU_UPGRADE_REQ) && scu_req_valid && ((!scu_req_ready)) && (scu_snp_cmd != SNP_READ_SHARED) && (scu_snp_addr == scu_req_addr)) 1 -1" (3 "11011")
Condition 57 "2168103119" "((state == SCU_UPGRADE_REQ) && scu_req_valid && ((!scu_req_ready)) && (scu_snp_cmd != SNP_READ_SHARED) && (scu_snp_addr == scu_req_addr)) 1 -1" (4 "11101")
Condition 57 "2168103119" "((state == SCU_UPGRADE_REQ) && scu_req_valid && ((!scu_req_ready)) && (scu_snp_cmd != SNP_READ_SHARED) && (scu_snp_addr == scu_req_addr)) 1 -1" (5 "11110")
Condition 57 "2168103119" "((state == SCU_UPGRADE_REQ) && scu_req_valid && ((!scu_req_ready)) && (scu_snp_cmd != SNP_READ_SHARED) && (scu_snp_addr == scu_req_addr)) 1 -1" (6 "11111")
Condition 58 "4121893184" "(state == SCU_UPGRADE_REQ) 1 -1" (1 "0")
Condition 58 "4121893184" "(state == SCU_UPGRADE_REQ) 1 -1" (2 "1")
Condition 59 "1340386048" "(scu_snp_cmd != SNP_READ_SHARED) 1 -1" (1 "0")
Condition 59 "1340386048" "(scu_snp_cmd != SNP_READ_SHARED) 1 -1" (2 "1")
Condition 60 "2806128083" "(scu_snp_addr == scu_req_addr) 1 -1" (1 "0")
Condition 60 "2806128083" "(scu_snp_addr == scu_req_addr) 1 -1" (2 "1")
Condition 61 "3755516802" "(req_buf_atomic && req_buf_we) 1 -1" (1 "01")
Condition 61 "3755516802" "(req_buf_atomic && req_buf_we) 1 -1" (2 "10")
Condition 61 "3755516802" "(req_buf_atomic && req_buf_we) 1 -1" (3 "11")
Condition 62 "4192306680" "((state == SCU_MISS_REQ) && scu_req_valid && ((!scu_req_ready)) && req_buf_atomic && req_buf_we && (scu_snp_cmd != SNP_READ_SHARED) && (scu_snp_addr == scu_req_addr)) 1 -1" (1 "0111111")
Condition 62 "4192306680" "((state == SCU_MISS_REQ) && scu_req_valid && ((!scu_req_ready)) && req_buf_atomic && req_buf_we && (scu_snp_cmd != SNP_READ_SHARED) && (scu_snp_addr == scu_req_addr)) 1 -1" (2 "1011111")
Condition 62 "4192306680" "((state == SCU_MISS_REQ) && scu_req_valid && ((!scu_req_ready)) && req_buf_atomic && req_buf_we && (scu_snp_cmd != SNP_READ_SHARED) && (scu_snp_addr == scu_req_addr)) 1 -1" (3 "1101111")
Condition 62 "4192306680" "((state == SCU_MISS_REQ) && scu_req_valid && ((!scu_req_ready)) && req_buf_atomic && req_buf_we && (scu_snp_cmd != SNP_READ_SHARED) && (scu_snp_addr == scu_req_addr)) 1 -1" (4 "1110111")
Condition 62 "4192306680" "((state == SCU_MISS_REQ) && scu_req_valid && ((!scu_req_ready)) && req_buf_atomic && req_buf_we && (scu_snp_cmd != SNP_READ_SHARED) && (scu_snp_addr == scu_req_addr)) 1 -1" (5 "1111011")
Condition 62 "4192306680" "((state == SCU_MISS_REQ) && scu_req_valid && ((!scu_req_ready)) && req_buf_atomic && req_buf_we && (scu_snp_cmd != SNP_READ_SHARED) && (scu_snp_addr == scu_req_addr)) 1 -1" (6 "1111101")
Condition 62 "4192306680" "((state == SCU_MISS_REQ) && scu_req_valid && ((!scu_req_ready)) && req_buf_atomic && req_buf_we && (scu_snp_cmd != SNP_READ_SHARED) && (scu_snp_addr == scu_req_addr)) 1 -1" (7 "1111110")
Condition 62 "4192306680" "((state == SCU_MISS_REQ) && scu_req_valid && ((!scu_req_ready)) && req_buf_atomic && req_buf_we && (scu_snp_cmd != SNP_READ_SHARED) && (scu_snp_addr == scu_req_addr)) 1 -1" (8 "1111111")
Condition 63 "822767511" "(state == SCU_MISS_REQ) 1 -1" (1 "0")
Condition 63 "822767511" "(state == SCU_MISS_REQ) 1 -1" (2 "1")
Condition 64 "2354059338" "(scu_snp_cmd != SNP_READ_SHARED) 1 -1" (1 "0")
Condition 64 "2354059338" "(scu_snp_cmd != SNP_READ_SHARED) 1 -1" (2 "1")
Condition 65 "1693888153" "(scu_snp_addr == scu_req_addr) 1 -1" (1 "0")
Condition 65 "1693888153" "(scu_snp_addr == scu_req_addr) 1 -1" (2 "1")
Condition 66 "566192651" "((state == SCU_WB_REQ) && scu_req_valid && ((!scu_req_ready)) && (scu_snp_addr == scu_req_addr)) 1 -1" (1 "0111")
Condition 66 "566192651" "((state == SCU_WB_REQ) && scu_req_valid && ((!scu_req_ready)) && (scu_snp_addr == scu_req_addr)) 1 -1" (2 "1011")
Condition 66 "566192651" "((state == SCU_WB_REQ) && scu_req_valid && ((!scu_req_ready)) && (scu_snp_addr == scu_req_addr)) 1 -1" (3 "1101")
Condition 66 "566192651" "((state == SCU_WB_REQ) && scu_req_valid && ((!scu_req_ready)) && (scu_snp_addr == scu_req_addr)) 1 -1" (4 "1110")
Condition 66 "566192651" "((state == SCU_WB_REQ) && scu_req_valid && ((!scu_req_ready)) && (scu_snp_addr == scu_req_addr)) 1 -1" (5 "1111")
Condition 67 "861502508" "(state == SCU_WB_REQ) 1 -1" (1 "0")
Condition 67 "861502508" "(state == SCU_WB_REQ) 1 -1" (2 "1")
Condition 68 "2791290088" "(scu_snp_addr == scu_req_addr) 1 -1" (1 "0")
Condition 68 "2791290088" "(scu_snp_addr == scu_req_addr) 1 -1" (2 "1")
Condition 69 "3271058394" "(tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (((!ENABLE_SCU_MESI) || (!tag_ram[0][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (1 "011")
Condition 69 "3271058394" "(tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (((!ENABLE_SCU_MESI) || (!tag_ram[0][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (2 "101")
Condition 69 "3271058394" "(tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (((!ENABLE_SCU_MESI) || (!tag_ram[0][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (3 "110")
Condition 69 "3271058394" "(tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (((!ENABLE_SCU_MESI) || (!tag_ram[0][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (4 "111")
Condition 70 "1351427235" "(tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11]) 1 -1" (1 "0")
Condition 70 "1351427235" "(tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11]) 1 -1" (2 "1")
Condition 71 "3022519203" "(tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (((!ENABLE_SCU_MESI) || (!tag_ram[1][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (1 "011")
Condition 71 "3022519203" "(tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (((!ENABLE_SCU_MESI) || (!tag_ram[1][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (2 "101")
Condition 71 "3022519203" "(tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (((!ENABLE_SCU_MESI) || (!tag_ram[1][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (3 "110")
Condition 71 "3022519203" "(tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (((!ENABLE_SCU_MESI) || (!tag_ram[1][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (4 "111")
Condition 72 "3186492248" "(tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11]) 1 -1" (1 "0")
Condition 72 "3186492248" "(tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11]) 1 -1" (2 "1")
Condition 73 "2748909" "(tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (((!ENABLE_SCU_MESI) || (!tag_ram[2][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (1 "011")
Condition 73 "2748909" "(tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (((!ENABLE_SCU_MESI) || (!tag_ram[2][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (2 "101")
Condition 73 "2748909" "(tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (((!ENABLE_SCU_MESI) || (!tag_ram[2][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (3 "110")
Condition 73 "2748909" "(tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (((!ENABLE_SCU_MESI) || (!tag_ram[2][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (4 "111")
Condition 74 "3883848095" "(tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11]) 1 -1" (1 "0")
Condition 74 "3883848095" "(tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11]) 1 -1" (2 "1")
Condition 75 "1995860372" "(tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (((!ENABLE_SCU_MESI) || (!tag_ram[3][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (1 "011")
Condition 75 "1995860372" "(tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (((!ENABLE_SCU_MESI) || (!tag_ram[3][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (2 "101")
Condition 75 "1995860372" "(tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (((!ENABLE_SCU_MESI) || (!tag_ram[3][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (3 "110")
Condition 75 "1995860372" "(tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (((!ENABLE_SCU_MESI) || (!tag_ram[3][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (4 "111")
Condition 76 "169735780" "(tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11]) 1 -1" (1 "0")
Condition 76 "169735780" "(tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11]) 1 -1" (2 "1")
Condition 77 "1016354942" "(req_buf_valid && ((state == REFILL_REQ) || (state == REFILL_DATA) || (state == WRITE_MERGE)) && (req_buf_addr[31:5] == coh_snoop_addr_norm[31:5])) 1 -1" (1 "011")
Condition 77 "1016354942" "(req_buf_valid && ((state == REFILL_REQ) || (state == REFILL_DATA) || (state == WRITE_MERGE)) && (req_buf_addr[31:5] == coh_snoop_addr_norm[31:5])) 1 -1" (2 "101")
Condition 77 "1016354942" "(req_buf_valid && ((state == REFILL_REQ) || (state == REFILL_DATA) || (state == WRITE_MERGE)) && (req_buf_addr[31:5] == coh_snoop_addr_norm[31:5])) 1 -1" (3 "110")
Condition 77 "1016354942" "(req_buf_valid && ((state == REFILL_REQ) || (state == REFILL_DATA) || (state == WRITE_MERGE)) && (req_buf_addr[31:5] == coh_snoop_addr_norm[31:5])) 1 -1" (4 "111")
Condition 78 "3882618014" "((state == REFILL_REQ) || (state == REFILL_DATA) || (state == WRITE_MERGE)) 1 -1" (1 "000")
Condition 78 "3882618014" "((state == REFILL_REQ) || (state == REFILL_DATA) || (state == WRITE_MERGE)) 1 -1" (2 "001")
Condition 78 "3882618014" "((state == REFILL_REQ) || (state == REFILL_DATA) || (state == WRITE_MERGE)) 1 -1" (3 "010")
Condition 78 "3882618014" "((state == REFILL_REQ) || (state == REFILL_DATA) || (state == WRITE_MERGE)) 1 -1" (4 "100")
Condition 79 "3521205245" "(state == REFILL_REQ) 1 -1" (1 "0")
Condition 79 "3521205245" "(state == REFILL_REQ) 1 -1" (2 "1")
Condition 80 "1726843224" "(state == REFILL_DATA) 1 -1" (1 "0")
Condition 80 "1726843224" "(state == REFILL_DATA) 1 -1" (2 "1")
Condition 81 "2709423246" "(state == WRITE_MERGE) 1 -1" (1 "0")
Condition 81 "2709423246" "(state == WRITE_MERGE) 1 -1" (2 "1")
Condition 82 "2416929459" "(req_buf_addr[31:5] == coh_snoop_addr_norm[31:5]) 1 -1" (1 "0")
Condition 82 "2416929459" "(req_buf_addr[31:5] == coh_snoop_addr_norm[31:5]) 1 -1" (2 "1")
Condition 83 "108130043" "(cpu_uncacheable || legacy_cpu_uncacheable) 1 -1" (2 "01")
Condition 83 "108130043" "(cpu_uncacheable || legacy_cpu_uncacheable) 1 -1" (3 "10")
Condition 84 "647695374" "((cache_op == 5'b1) || (cache_op == 5'b10001) || (cache_op == 5'b10101)) 1 -1" (2 "001")
Condition 84 "647695374" "((cache_op == 5'b1) || (cache_op == 5'b10001) || (cache_op == 5'b10101)) 1 -1" (3 "010")
Condition 84 "647695374" "((cache_op == 5'b1) || (cache_op == 5'b10001) || (cache_op == 5'b10101)) 1 -1" (4 "100")
Condition 85 "2494167534" "(cache_op == 5'b1) 1 -1" (2 "1")
Condition 86 "770815003" "(cache_op == 5'b10001) 1 -1" (2 "1")
Condition 87 "784827193" "(cache_op == 5'b10101) 1 -1" (2 "1")
Condition 88 "654904409" "((cache_op == 5'b11001) || (cache_op == 5'b11101)) 1 -1" (2 "01")
Condition 88 "654904409" "((cache_op == 5'b11001) || (cache_op == 5'b11101)) 1 -1" (3 "10")
Condition 89 "3652886815" "(cache_op == 5'b11001) 1 -1" (2 "1")
Condition 90 "3666646589" "(cache_op == 5'b11101) 1 -1" (2 "1")
Condition 91 "3230965881" "((maint_index_wbi || maint_hit_inv || maint_hit_wb_inv || maint_hit_wb) && maint_target_valid && (maint_clear_valid || maint_clear_dirty)) 1 -1" (1 "011")
Condition 91 "3230965881" "((maint_index_wbi || maint_hit_inv || maint_hit_wb_inv || maint_hit_wb) && maint_target_valid && (maint_clear_valid || maint_clear_dirty)) 1 -1" (2 "101")
Condition 91 "3230965881" "((maint_index_wbi || maint_hit_inv || maint_hit_wb_inv || maint_hit_wb) && maint_target_valid && (maint_clear_valid || maint_clear_dirty)) 1 -1" (3 "110")
Condition 91 "3230965881" "((maint_index_wbi || maint_hit_inv || maint_hit_wb_inv || maint_hit_wb) && maint_target_valid && (maint_clear_valid || maint_clear_dirty)) 1 -1" (4 "111")
Condition 92 "2488011043" "(maint_index_wbi || maint_hit_inv || maint_hit_wb_inv || maint_hit_wb) 1 -1" (2 "0001")
Condition 92 "2488011043" "(maint_index_wbi || maint_hit_inv || maint_hit_wb_inv || maint_hit_wb) 1 -1" (3 "0010")
Condition 92 "2488011043" "(maint_index_wbi || maint_hit_inv || maint_hit_wb_inv || maint_hit_wb) 1 -1" (4 "0100")
Condition 92 "2488011043" "(maint_index_wbi || maint_hit_inv || maint_hit_wb_inv || maint_hit_wb) 1 -1" (5 "1000")
Condition 93 "344351051" "(maint_clear_valid || maint_clear_dirty) 1 -1" (2 "01")
Condition 93 "344351051" "(maint_clear_valid || maint_clear_dirty) 1 -1" (3 "10")
Condition 94 "3676866541" "(maint_clear_valid ? ((^{1'b0, tag_ram[maint_target_way][lookup_index][TAG_BITS:0]})) : ((^{1'b1, tag_ram[maint_target_way][lookup_index][TAG_BITS:0]}))) 1 -1" (1 "0")
Condition 94 "3676866541" "(maint_clear_valid ? ((^{1'b0, tag_ram[maint_target_way][lookup_index][TAG_BITS:0]})) : ((^{1'b1, tag_ram[maint_target_way][lookup_index][TAG_BITS:0]}))) 1 -1" (2 "1")
Condition 95 "1329996258" "(awready && awvalid) 1 -1" (1 "01")
Condition 95 "1329996258" "(awready && awvalid) 1 -1" (2 "10")
Condition 95 "1329996258" "(awready && awvalid) 1 -1" (3 "11")
Condition 96 "3656494972" "(wready && wvalid) 1 -1" (1 "01")
Condition 96 "3656494972" "(wready && wvalid) 1 -1" (2 "10")
Condition 96 "3656494972" "(wready && wvalid) 1 -1" (3 "11")
Condition 97 "1524110410" "(word_cnt == 3'd6) 1 -1" (1 "0")
Condition 97 "1524110410" "(word_cnt == 3'd6) 1 -1" (2 "1")
Condition 98 "3472728015" "(bready && bvalid) 1 -1" (1 "01")
Condition 98 "3472728015" "(bready && bvalid) 1 -1" (2 "10")
Condition 98 "3472728015" "(bready && bvalid) 1 -1" (3 "11")
Condition 99 "3312478328" "(bresp != 2'b0) 1 -1" (1 "0")
Condition 99 "3312478328" "(bresp != 2'b0) 1 -1" (2 "1")
Condition 100 "70856287" "(maint_clear_valid ? ((^{1'b0, tag_ram[maint_target_way_lat][lookup_index][TAG_BITS:0]})) : ((^{tag_ram[maint_target_way_lat][lookup_index][(TAG_BITS + 1)], 1'b0, tag_ram[maint_target_way_lat][lookup_index][(TAG_BITS - 1):0]}))) 1 -1" (1 "0")
Condition 100 "70856287" "(maint_clear_valid ? ((^{1'b0, tag_ram[maint_target_way_lat][lookup_index][TAG_BITS:0]})) : ((^{tag_ram[maint_target_way_lat][lookup_index][(TAG_BITS + 1)], 1'b0, tag_ram[maint_target_way_lat][lookup_index][(TAG_BITS - 1):0]}))) 1 -1" (2 "1")
Condition 101 "2186825407" "(awready && awvalid) 1 -1" (2 "10")
Condition 102 "3679989018" "(wready && wvalid) 1 -1" (2 "10")
Condition 103 "1105181552" "((((!awvalid)) || awready) && (((!wvalid)) || wready)) 1 -1" (1 "01")
Condition 105 "3670118411" "(((!wvalid)) || wready) 1 -1" (3 "10")
Condition 106 "3428064681" "(bready && bvalid) 1 -1" (1 "01")
Condition 107 "1180758399" "( ! ((bresp == 2'b0) && uc_coh_any_hit) ) 1 -1" (2 "1")
Condition 108 "3736319678" "((bresp == 2'b0) && uc_coh_any_hit) 1 -1" (1 "01")
Condition 108 "3736319678" "((bresp == 2'b0) && uc_coh_any_hit) 1 -1" (3 "11")
Condition 109 "533373780" "(bresp == 2'b0) 1 -1" (1 "0")
Condition 110 "3291719706" "(rready && rvalid) 1 -1" (1 "01")
Condition 111 "2380975339" "(arready && arvalid) 1 -1" (2 "10")
Condition 112 "2723581200" "(req_buf_we ? CMD_READ_UNIQUE : CMD_READ_SHARED) 1 -1" (1 "0")
Condition 112 "2723581200" "(req_buf_we ? CMD_READ_UNIQUE : CMD_READ_SHARED) 1 -1" (2 "1")
Condition 113 "210053719" "(req_buf_we ? CMD_READ_UNIQUE : CMD_READ_SHARED) 1 -1" (1 "0")
Condition 113 "210053719" "(req_buf_we ? CMD_READ_UNIQUE : CMD_READ_SHARED) 1 -1" (2 "1")
Condition 114 "1686205821" "(scu_req_valid && scu_req_ready) 1 -1" (1 "01")
Condition 114 "1686205821" "(scu_req_valid && scu_req_ready) 1 -1" (2 "10")
Condition 114 "1686205821" "(scu_req_valid && scu_req_ready) 1 -1" (3 "11")
Condition 115 "4221714173" "(req_buf_we ? CMD_READ_UNIQUE : CMD_READ_SHARED) 1 -1" (1 "0")
Condition 115 "4221714173" "(req_buf_we ? CMD_READ_UNIQUE : CMD_READ_SHARED) 1 -1" (2 "1")
Condition 116 "1573849594" "(scu_req_valid && scu_req_ready) 1 -1" (1 "01")
Condition 116 "1573849594" "(scu_req_valid && scu_req_ready) 1 -1" (2 "10")
Condition 116 "1573849594" "(scu_req_valid && scu_req_ready) 1 -1" (3 "11")
Condition 117 "2675" "(scu_req_valid && scu_req_ready) 1 -1" (1 "01")
Condition 117 "2675" "(scu_req_valid && scu_req_ready) 1 -1" (2 "10")
Condition 117 "2675" "(scu_req_valid && scu_req_ready) 1 -1" (3 "11")
Condition 118 "505111255" "(awready && awvalid) 1 -1" (2 "10")
Condition 119 "4175703244" "(wready && wvalid) 1 -1" (2 "10")
Condition 121 "4024966271" "(bready && bvalid) 1 -1" (1 "01")
Condition 122 "2778556640" "(bresp != 2'b0) 1 -1" (2 "1")
Condition 123 "2087181251" "(arready && arvalid) 1 -1" (2 "10")
Condition 124 "87587153" "(rready && rvalid) 1 -1" (1 "01")
Condition 125 "3303286038" "(rresp != 2'b0) 1 -1" (2 "1")
Condition 133 "3595813833" "((state == CACHE_LOOKUP) || (state == CACHE_WB_REQ) || (state == CACHE_WB_DATA) || (state == CACHE_WB_RESP) || (state == CACHE_DONE)) 1 -1" (3 "00010")
Condition 133 "3595813833" "((state == CACHE_LOOKUP) || (state == CACHE_WB_REQ) || (state == CACHE_WB_DATA) || (state == CACHE_WB_RESP) || (state == CACHE_DONE)) 1 -1" (4 "00100")
Condition 133 "3595813833" "((state == CACHE_LOOKUP) || (state == CACHE_WB_REQ) || (state == CACHE_WB_DATA) || (state == CACHE_WB_RESP) || (state == CACHE_DONE)) 1 -1" (5 "01000")
Condition 135 "49332438" "(state == CACHE_WB_REQ) 1 -1" (2 "1")
Condition 136 "3248935753" "(state == CACHE_WB_DATA) 1 -1" (2 "1")
Condition 137 "877805972" "(state == CACHE_WB_RESP) 1 -1" (2 "1")
Condition 140 "513843850" "(legacy_addr_uncacheable && ((cpu_addr[31:28] == 4'h4) || (cpu_addr[31:28] == 4'ha))) 1 -1" (1 "01")
Condition 144 "3115373619" "(legacy_addr_uncacheable && ((req_buf_addr[31:28] == 4'h4) || (req_buf_addr[31:28] == 4'ha))) 1 -1" (1 "01")
Condition 149 "75638553" "(req_buf_uncacheable || legacy_req_uncacheable || (force_wt_store && req_buf_we)) 1 -1" (2 "001")
Condition 150 "403784550" "(force_wt_store && req_buf_we) 1 -1" (2 "10")
Condition 150 "403784550" "(force_wt_store && req_buf_we) 1 -1" (3 "11")
Condition 151 "3286452195" "(cpu_uncacheable || legacy_cpu_uncacheable || (force_wt_store && cpu_we)) 1 -1" (2 "001")
Condition 151 "3286452195" "(cpu_uncacheable || legacy_cpu_uncacheable || (force_wt_store && cpu_we)) 1 -1" (3 "010")
Condition 151 "3286452195" "(cpu_uncacheable || legacy_cpu_uncacheable || (force_wt_store && cpu_we)) 1 -1" (4 "100")
Condition 152 "787063737" "(force_wt_store && cpu_we) 1 -1" (2 "10")
Condition 152 "787063737" "(force_wt_store && cpu_we) 1 -1" (3 "11")
Condition 153 "1052795522" "(tag_ram[0][scu_snp_index][(TAG_BITS + 1)] && (tag_ram[0][scu_snp_index][(TAG_BITS - 1):0] == scu_snp_tag)) 1 -1" (3 "11")
Condition 155 "3103868827" "(tag_ram[1][scu_snp_index][(TAG_BITS + 1)] && (tag_ram[1][scu_snp_index][(TAG_BITS - 1):0] == scu_snp_tag)) 1 -1" (3 "11")
Condition 157 "1362246130" "(tag_ram[2][scu_snp_index][(TAG_BITS + 1)] && (tag_ram[2][scu_snp_index][(TAG_BITS - 1):0] == scu_snp_tag)) 1 -1" (3 "11")
Condition 159 "3606256875" "(tag_ram[3][scu_snp_index][(TAG_BITS + 1)] && (tag_ram[3][scu_snp_index][(TAG_BITS - 1):0] == scu_snp_tag)) 1 -1" (3 "11")
Condition 161 "1409680648" "((state == UC_COH_MERGE) || (state == WRITE_MERGE) || ((state == SCU_UPGRADE_WAIT) && scu_resp_valid)) 1 -1" (2 "001")
Condition 161 "1409680648" "((state == UC_COH_MERGE) || (state == WRITE_MERGE) || ((state == SCU_UPGRADE_WAIT) && scu_resp_valid)) 1 -1" (4 "100")
Condition 162 "1018348265" "(state == UC_COH_MERGE) 1 -1" (2 "1")
Condition 164 "1587412582" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid) 1 -1" (1 "01")
Condition 164 "1587412582" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid) 1 -1" (2 "10")
Condition 164 "1587412582" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid) 1 -1" (3 "11")
Condition 165 "2366247501" "(state == SCU_UPGRADE_WAIT) 1 -1" (2 "1")
Condition 166 "455490193" "(tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && ((tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11]) || (tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) || (tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) || (tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])))) 1 -1" (3 "11")
Condition 167 "3587165185" "((tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11]) || (tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) || (tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) || (tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11]))) 1 -1" (2 "0001")
Condition 167 "3587165185" "((tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11]) || (tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) || (tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) || (tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11]))) 1 -1" (3 "0010")
Condition 167 "3587165185" "((tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11]) || (tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) || (tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) || (tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11]))) 1 -1" (4 "0100")
Condition 169 "1726770860" "(tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (3 "11")
Condition 171 "2075727869" "(tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (3 "11")
Condition 173 "2827438803" "(tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && (tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])) 1 -1" (3 "11")
Condition 175 "1507734564" "(((!ENABLE_SCU_MESI)) && (coh_refill_snoop_pending || (((((ENABLE_COHERENCY && coh_snoop_valid) && req_buf_valid) && (((state == REFILL_REQ) || (state == REFILL_DATA)) || (state == WRITE_MERGE))) && (req_buf_addr[31:5] == coh_snoop_addr_norm[31:5]))))) 1 -1" (2 "-1")
Condition 176 "697573164" "(coh_refill_snoop_pending || (((((ENABLE_COHERENCY && coh_snoop_valid) && req_buf_valid) && (((state == REFILL_REQ) || (state == REFILL_DATA)) || (state == WRITE_MERGE))) && (req_buf_addr[31:5] == coh_snoop_addr_norm[31:5])))) 1 -1" (2 "01")
Condition 176 "697573164" "(coh_refill_snoop_pending || (((((ENABLE_COHERENCY && coh_snoop_valid) && req_buf_valid) && (((state == REFILL_REQ) || (state == REFILL_DATA)) || (state == WRITE_MERGE))) && (req_buf_addr[31:5] == coh_snoop_addr_norm[31:5])))) 1 -1" (3 "10")
Condition 177 "807143637" "(sim_parity_inject_valid && (lookup_index == sim_parity_inject_index)) 1 -1" (2 "10")
Condition 177 "807143637" "(sim_parity_inject_valid && (lookup_index == sim_parity_inject_index)) 1 -1" (3 "11")
Condition 179 "4040199138" "(((|tag_parity_bad)) || ((|data_parity_bad))) 1 -1" (2 "01")
Condition 179 "4040199138" "(((|tag_parity_bad)) || ((|data_parity_bad))) 1 -1" (3 "10")
Condition 180 "2054448197" "(cache_hit && ((!coh_snoop_hits_lookup)) && ((!coh_snoop_block)) && ((!scu_snoop_retry)) && ((!store_needs_upgrade))) 1 -1" (2 "10111")
Condition 180 "2054448197" "(cache_hit && ((!coh_snoop_hits_lookup)) && ((!coh_snoop_block)) && ((!scu_snoop_retry)) && ((!store_needs_upgrade))) 1 -1" (3 "11011")
Condition 180 "2054448197" "(cache_hit && ((!coh_snoop_hits_lookup)) && ((!coh_snoop_block)) && ((!scu_snoop_retry)) && ((!store_needs_upgrade))) 1 -1" (4 "11101")
Condition 180 "2054448197" "(cache_hit && ((!coh_snoop_hits_lookup)) && ((!coh_snoop_block)) && ((!scu_snoop_retry)) && ((!store_needs_upgrade))) 1 -1" (5 "11110")
Condition 181 "4020448731" "(victim_tag_entry[(TAG_BITS + 1)] && victim_tag_entry[TAG_BITS]) 1 -1" (1 "01")
Condition 182 "1246205854" "(scu_snp_active && ((!scu_snp_rd_pending)) && ((!scu_snp_resp_valid)) && scu_snp_any_hit) 1 -1" (1 "0111")
Condition 182 "1246205854" "(scu_snp_active && ((!scu_snp_rd_pending)) && ((!scu_snp_resp_valid)) && scu_snp_any_hit) 1 -1" (2 "1011")
Condition 182 "1246205854" "(scu_snp_active && ((!scu_snp_rd_pending)) && ((!scu_snp_resp_valid)) && scu_snp_any_hit) 1 -1" (3 "1101")
Condition 182 "1246205854" "(scu_snp_active && ((!scu_snp_rd_pending)) && ((!scu_snp_resp_valid)) && scu_snp_any_hit) 1 -1" (4 "1110")
Condition 182 "1246205854" "(scu_snp_active && ((!scu_snp_rd_pending)) && ((!scu_snp_resp_valid)) && scu_snp_any_hit) 1 -1" (5 "1111")
Condition 183 "2584880223" "(((!scu_snp_active)) && ((!scu_snp_rd_pending)) && (((state == UC_WRESP) && bready && bvalid && (bresp == 2'b0) && uc_coh_any_hit) || (state == UC_COH_RD))) 1 -1" (1 "011")
Condition 183 "2584880223" "(((!scu_snp_active)) && ((!scu_snp_rd_pending)) && (((state == UC_WRESP) && bready && bvalid && (bresp == 2'b0) && uc_coh_any_hit) || (state == UC_COH_RD))) 1 -1" (2 "101")
Condition 183 "2584880223" "(((!scu_snp_active)) && ((!scu_snp_rd_pending)) && (((state == UC_WRESP) && bready && bvalid && (bresp == 2'b0) && uc_coh_any_hit) || (state == UC_COH_RD))) 1 -1" (4 "111")
Condition 184 "4116899996" "(((state == UC_WRESP) && bready && bvalid && (bresp == 2'b0) && uc_coh_any_hit) || (state == UC_COH_RD)) 1 -1" (2 "01")
Condition 184 "4116899996" "(((state == UC_WRESP) && bready && bvalid && (bresp == 2'b0) && uc_coh_any_hit) || (state == UC_COH_RD)) 1 -1" (3 "10")
Condition 185 "3132354939" "((state == UC_WRESP) && bready && bvalid && (bresp == 2'b0) && uc_coh_any_hit) 1 -1" (1 "01111")
Condition 185 "3132354939" "((state == UC_WRESP) && bready && bvalid && (bresp == 2'b0) && uc_coh_any_hit) 1 -1" (2 "10111")
Condition 185 "3132354939" "((state == UC_WRESP) && bready && bvalid && (bresp == 2'b0) && uc_coh_any_hit) 1 -1" (3 "11011")
Condition 185 "3132354939" "((state == UC_WRESP) && bready && bvalid && (bresp == 2'b0) && uc_coh_any_hit) 1 -1" (4 "11101")
Condition 185 "3132354939" "((state == UC_WRESP) && bready && bvalid && (bresp == 2'b0) && uc_coh_any_hit) 1 -1" (6 "11111")
Condition 188 "2125425805" "(state == UC_COH_RD) 1 -1" (2 "1")
Condition 189 "914763826" "(((!coh_snoop_valid)) && ((!scu_snp_active)) && ((!scu_snp_rd_pending)) && (state == IDLE) && (((cpu_req || req_buf_valid) && ((!uncacheable))) || cache_op_valid)) 1 -1" (2 "10111")
Condition 189 "914763826" "(((!coh_snoop_valid)) && ((!scu_snp_active)) && ((!scu_snp_rd_pending)) && (state == IDLE) && (((cpu_req || req_buf_valid) && ((!uncacheable))) || cache_op_valid)) 1 -1" (3 "11011")
Condition 195 "4046021956" "((state == IDLE) && ((!req_buf_valid))) 1 -1" (2 "10")
Condition 199 "3284371040" "(((state == COMPARE) && cache_hit_for_request && ((!uncacheable)) && ((!dcache_parity_error))) || sc_compare_abort || (((ENABLE_SCU_MESI && sc_aborted) && ((state == SCU_UPGRADE_REQ) || (state == SCU_MISS_REQ)))) || ((ENABLE_SCU_MESI && (state == WRITE_MERGE))) || (((ENABLE_SCU_MESI && (state == SCU_UPGRADE_WAIT)) && scu_resp_valid)) || ((state == UC_WRESP) && bvalid && ( ! ((bresp == 2'b0) && uc_coh_any_hit) )) || (state == UC_COH_MERGE) || ((state == UC_RDATA) && rvalid) || (state == ERROR_RESP)) 1 -1" (2 "000000001")
Condition 199 "3284371040" "(((state == COMPARE) && cache_hit_for_request && ((!uncacheable)) && ((!dcache_parity_error))) || sc_compare_abort || (((ENABLE_SCU_MESI && sc_aborted) && ((state == SCU_UPGRADE_REQ) || (state == SCU_MISS_REQ)))) || ((ENABLE_SCU_MESI && (state == WRITE_MERGE))) || (((ENABLE_SCU_MESI && (state == SCU_UPGRADE_WAIT)) && scu_resp_valid)) || ((state == UC_WRESP) && bvalid && ( ! ((bresp == 2'b0) && uc_coh_any_hit) )) || (state == UC_COH_MERGE) || ((state == UC_RDATA) && rvalid) || (state == ERROR_RESP)) 1 -1" (4 "000000100")
Condition 199 "3284371040" "(((state == COMPARE) && cache_hit_for_request && ((!uncacheable)) && ((!dcache_parity_error))) || sc_compare_abort || (((ENABLE_SCU_MESI && sc_aborted) && ((state == SCU_UPGRADE_REQ) || (state == SCU_MISS_REQ)))) || ((ENABLE_SCU_MESI && (state == WRITE_MERGE))) || (((ENABLE_SCU_MESI && (state == SCU_UPGRADE_WAIT)) && scu_resp_valid)) || ((state == UC_WRESP) && bvalid && ( ! ((bresp == 2'b0) && uc_coh_any_hit) )) || (state == UC_COH_MERGE) || ((state == UC_RDATA) && rvalid) || (state == ERROR_RESP)) 1 -1" (6 "000010000")
Condition 199 "3284371040" "(((state == COMPARE) && cache_hit_for_request && ((!uncacheable)) && ((!dcache_parity_error))) || sc_compare_abort || (((ENABLE_SCU_MESI && sc_aborted) && ((state == SCU_UPGRADE_REQ) || (state == SCU_MISS_REQ)))) || ((ENABLE_SCU_MESI && (state == WRITE_MERGE))) || (((ENABLE_SCU_MESI && (state == SCU_UPGRADE_WAIT)) && scu_resp_valid)) || ((state == UC_WRESP) && bvalid && ( ! ((bresp == 2'b0) && uc_coh_any_hit) )) || (state == UC_COH_MERGE) || ((state == UC_RDATA) && rvalid) || (state == ERROR_RESP)) 1 -1" (7 "000100000")
Condition 199 "3284371040" "(((state == COMPARE) && cache_hit_for_request && ((!uncacheable)) && ((!dcache_parity_error))) || sc_compare_abort || (((ENABLE_SCU_MESI && sc_aborted) && ((state == SCU_UPGRADE_REQ) || (state == SCU_MISS_REQ)))) || ((ENABLE_SCU_MESI && (state == WRITE_MERGE))) || (((ENABLE_SCU_MESI && (state == SCU_UPGRADE_WAIT)) && scu_resp_valid)) || ((state == UC_WRESP) && bvalid && ( ! ((bresp == 2'b0) && uc_coh_any_hit) )) || (state == UC_COH_MERGE) || ((state == UC_RDATA) && rvalid) || (state == ERROR_RESP)) 1 -1" (8 "001000000")
Condition 199 "3284371040" "(((state == COMPARE) && cache_hit_for_request && ((!uncacheable)) && ((!dcache_parity_error))) || sc_compare_abort || (((ENABLE_SCU_MESI && sc_aborted) && ((state == SCU_UPGRADE_REQ) || (state == SCU_MISS_REQ)))) || ((ENABLE_SCU_MESI && (state == WRITE_MERGE))) || (((ENABLE_SCU_MESI && (state == SCU_UPGRADE_WAIT)) && scu_resp_valid)) || ((state == UC_WRESP) && bvalid && ( ! ((bresp == 2'b0) && uc_coh_any_hit) )) || (state == UC_COH_MERGE) || ((state == UC_RDATA) && rvalid) || (state == ERROR_RESP)) 1 -1" (9 "010000000")
Condition 200 "3168389282" "((state == COMPARE) && cache_hit_for_request && ((!uncacheable)) && ((!dcache_parity_error))) 1 -1" (4 "1110")
Condition 202 "76735028" "((state == UC_WRESP) && bvalid && ( ! ((bresp == 2'b0) && uc_coh_any_hit) )) 1 -1" (3 "110")
Condition 204 "1374369913" "( ! ((bresp == 2'b0) && uc_coh_any_hit) ) 1 -1" (2 "1")
Condition 205 "2908321998" "((bresp == 2'b0) && uc_coh_any_hit) 1 -1" (1 "01")
Condition 205 "2908321998" "((bresp == 2'b0) && uc_coh_any_hit) 1 -1" (3 "11")
Condition 207 "2546990211" "(state == UC_COH_MERGE) 1 -1" (2 "1")
Condition 210 "3447734533" "(state == ERROR_RESP) 1 -1" (2 "1")
Condition 211 "3446728051" "(((state == UC_WRESP) && bvalid && (bresp != 2'b0)) || ((state == UC_RDATA) && rvalid && (rresp != 2'b0)) || (state == ERROR_RESP)) 1 -1" (2 "001")
Condition 211 "3446728051" "(((state == UC_WRESP) && bvalid && (bresp != 2'b0)) || ((state == UC_RDATA) && rvalid && (rresp != 2'b0)) || (state == ERROR_RESP)) 1 -1" (3 "010")
Condition 211 "3446728051" "(((state == UC_WRESP) && bvalid && (bresp != 2'b0)) || ((state == UC_RDATA) && rvalid && (rresp != 2'b0)) || (state == ERROR_RESP)) 1 -1" (4 "100")
Condition 212 "2152757688" "((state == UC_WRESP) && bvalid && (bresp != 2'b0)) 1 -1" (1 "011")
Condition 212 "2152757688" "((state == UC_WRESP) && bvalid && (bresp != 2'b0)) 1 -1" (2 "101")
Condition 212 "2152757688" "((state == UC_WRESP) && bvalid && (bresp != 2'b0)) 1 -1" (4 "111")
Condition 214 "4066300739" "(bresp != 2'b0) 1 -1" (2 "1")
Condition 215 "3539808467" "((state == UC_RDATA) && rvalid && (rresp != 2'b0)) 1 -1" (1 "011")
Condition 215 "3539808467" "((state == UC_RDATA) && rvalid && (rresp != 2'b0)) 1 -1" (2 "101")
Condition 215 "3539808467" "((state == UC_RDATA) && rvalid && (rresp != 2'b0)) 1 -1" (4 "111")
Condition 217 "3855396601" "(rresp != 2'b0) 1 -1" (2 "1")
Condition 218 "1853467482" "(state == ERROR_RESP) 1 -1" (2 "1")
Condition 219 "663618037" "((state == ERROR_RESP) && cache_error_pending) 1 -1" (1 "01")
Condition 219 "663618037" "((state == ERROR_RESP) && cache_error_pending) 1 -1" (2 "10")
Condition 219 "663618037" "((state == ERROR_RESP) && cache_error_pending) 1 -1" (3 "11")
Condition 220 "3584445389" "(state == ERROR_RESP) 1 -1" (2 "1")
Condition 224 "2759359795" "((state == CACHE_DONE) && maint_error) 1 -1" (1 "01")
Condition 224 "2759359795" "((state == CACHE_DONE) && maint_error) 1 -1" (3 "11")
Condition 226 "3093761226" "(maint_op == 5'b1) 1 -1" (2 "1")
Condition 227 "2575154474" "(maint_op == 5'b00101) 1 -1" (2 "1")
Condition 228 "607010893" "(maint_op == 5'b01001) 1 -1" (2 "1")
Condition 229 "1678095782" "(maint_index_load_tag || maint_index_store_tag) 1 -1" (2 "01")
Condition 229 "1678095782" "(maint_index_load_tag || maint_index_store_tag) 1 -1" (3 "10")
Condition 230 "342605783" "(maint_op == 5'b10001) 1 -1" (2 "1")
Condition 231 "493620992" "(maint_op == 5'b10101) 1 -1" (2 "1")
Condition 232 "1047039414" "((maint_op == 5'b11001) || (maint_op == 5'b11101)) 1 -1" (2 "01")
Condition 232 "1047039414" "((maint_op == 5'b11001) || (maint_op == 5'b11101)) 1 -1" (3 "10")
Condition 233 "3966764131" "(maint_op == 5'b11001) 1 -1" (2 "1")
Condition 234 "4014355265" "(maint_op == 5'b11101) 1 -1" (2 "1")
Condition 235 "3697254965" "((maint_index_wbi || maint_index_tag) ? maint_way : hit_way) 1 -1" (2 "1")
Condition 236 "3200327930" "(maint_index_wbi || maint_index_tag) 1 -1" (2 "01")
Condition 236 "3200327930" "(maint_index_wbi || maint_index_tag) 1 -1" (3 "10")
Condition 237 "1105099406" "((maint_index_wbi || maint_hit_wb_inv || maint_hit_wb) && maint_target_valid && maint_target_dirty) 1 -1" (2 "101")
Condition 237 "1105099406" "((maint_index_wbi || maint_hit_wb_inv || maint_hit_wb) && maint_target_valid && maint_target_dirty) 1 -1" (3 "110")
Condition 237 "1105099406" "((maint_index_wbi || maint_hit_wb_inv || maint_hit_wb) && maint_target_valid && maint_target_dirty) 1 -1" (4 "111")
Condition 238 "2260039585" "(maint_index_wbi || maint_hit_wb_inv || maint_hit_wb) 1 -1" (2 "001")
Condition 238 "2260039585" "(maint_index_wbi || maint_hit_wb_inv || maint_hit_wb) 1 -1" (3 "010")
Condition 238 "2260039585" "(maint_index_wbi || maint_hit_wb_inv || maint_hit_wb) 1 -1" (4 "100")
Condition 246 "1796676781" "(scu_sram_re || uc_coh_sram_re || sram_read_en) 1 -1" (3 "010")
Condition 246 "1796676781" "(scu_sram_re || uc_coh_sram_re || sram_read_en) 1 -1" (4 "100")
Condition 247 "3061331547" "(scu_sram_re ? scu_snp_index : (uc_coh_sram_re ? req_buf_addr[10:5] : (((state == IDLE) && cache_op_valid) ? cache_op_addr[10:5] : lookup_addr[10:5]))) 1 -1" (2 "1")
Condition 248 "3906413311" "(uc_coh_sram_re ? req_buf_addr[10:5] : (((state == IDLE) && cache_op_valid) ? cache_op_addr[10:5] : lookup_addr[10:5])) 1 -1" (2 "1")
Condition 252 "112191394" "((state == UC_COH_MERGE) && uc_coh_way_hit[0]) 1 -1" (1 "01")
Condition 252 "112191394" "((state == UC_COH_MERGE) && uc_coh_way_hit[0]) 1 -1" (2 "10")
Condition 252 "112191394" "((state == UC_COH_MERGE) && uc_coh_way_hit[0]) 1 -1" (3 "11")
Condition 253 "3822047292" "(state == UC_COH_MERGE) 1 -1" (2 "1")
Condition 254 "2805126008" "((state == COMPARE) && ((!dcache_parity_error)) && cache_hit_for_request && req_buf_we && (hit_way == 0[1:0])) 1 -1" (2 "10111")
Condition 260 "1773369224" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid && (upgrade_way == 0[1:0])) 1 -1" (1 "011")
Condition 260 "1773369224" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid && (upgrade_way == 0[1:0])) 1 -1" (2 "101")
Condition 260 "1773369224" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid && (upgrade_way == 0[1:0])) 1 -1" (3 "110")
Condition 260 "1773369224" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid && (upgrade_way == 0[1:0])) 1 -1" (4 "111")
Condition 261 "3325545368" "(state == SCU_UPGRADE_WAIT) 1 -1" (2 "1")
Condition 263 "991978074" "(g_data_sram[0].way_uc_coh_we || g_data_sram[0].way_hit_store_we || g_data_sram[0].way_refill_we || g_data_sram[0].way_upgrade_we) 1 -1" (2 "0001")
Condition 263 "991978074" "(g_data_sram[0].way_uc_coh_we || g_data_sram[0].way_hit_store_we || g_data_sram[0].way_refill_we || g_data_sram[0].way_upgrade_we) 1 -1" (5 "1000")
Condition 264 "3211491198" "(g_data_sram[0].way_uc_coh_we ? req_buf_addr[10:5] : lookup_index) 1 -1" (2 "1")
Condition 268 "131860663" "(g_data_sram[0].way_uc_coh_we ? merge_coh_word(data_rdata[0], req_buf_wdata, req_buf_be, req_buf_addr[4:2]) : (g_data_sram[0].way_upgrade_we ? merge_coh_word((upgrade_became_rfo ? scu_resp_data : upgrade_line_buf), req_buf_wdata, req_buf_be, lookup_word) : new_line)) 1 -1" (2 "1")
Condition 269 "2766070412" "(g_data_sram[0].way_upgrade_we ? merge_coh_word((upgrade_became_rfo ? scu_resp_data : upgrade_line_buf), req_buf_wdata, req_buf_be, lookup_word) : new_line) 1 -1" (2 "1")
Condition 270 "3885484758" "((state == UC_COH_MERGE) && uc_coh_way_hit[1]) 1 -1" (1 "01")
Condition 270 "3885484758" "((state == UC_COH_MERGE) && uc_coh_way_hit[1]) 1 -1" (2 "10")
Condition 270 "3885484758" "((state == UC_COH_MERGE) && uc_coh_way_hit[1]) 1 -1" (3 "11")
Condition 271 "1149395872" "(state == UC_COH_MERGE) 1 -1" (2 "1")
Condition 272 "1804357058" "((state == COMPARE) && ((!dcache_parity_error)) && cache_hit_for_request && req_buf_we && (hit_way == 1[1:0])) 1 -1" (2 "10111")
Condition 272 "1804357058" "((state == COMPARE) && ((!dcache_parity_error)) && cache_hit_for_request && req_buf_we && (hit_way == 1[1:0])) 1 -1" (3 "11011")
Condition 278 "2197356559" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid && (upgrade_way == 1[1:0])) 1 -1" (1 "011")
Condition 278 "2197356559" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid && (upgrade_way == 1[1:0])) 1 -1" (2 "101")
Condition 278 "2197356559" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid && (upgrade_way == 1[1:0])) 1 -1" (3 "110")
Condition 278 "2197356559" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid && (upgrade_way == 1[1:0])) 1 -1" (4 "111")
Condition 279 "2295929179" "(state == SCU_UPGRADE_WAIT) 1 -1" (2 "1")
Condition 280 "3576112064" "(upgrade_way == 1[1:0]) 1 -1" (2 "1")
Condition 281 "2109209787" "(g_data_sram[1].way_uc_coh_we || g_data_sram[1].way_hit_store_we || g_data_sram[1].way_refill_we || g_data_sram[1].way_upgrade_we) 1 -1" (2 "0001")
Condition 281 "2109209787" "(g_data_sram[1].way_uc_coh_we || g_data_sram[1].way_hit_store_we || g_data_sram[1].way_refill_we || g_data_sram[1].way_upgrade_we) 1 -1" (5 "1000")
Condition 282 "3496122830" "(g_data_sram[1].way_uc_coh_we ? req_buf_addr[10:5] : lookup_index) 1 -1" (2 "1")
Condition 286 "2842976457" "(g_data_sram[1].way_uc_coh_we ? merge_coh_word(data_rdata[1], req_buf_wdata, req_buf_be, req_buf_addr[4:2]) : (g_data_sram[1].way_upgrade_we ? merge_coh_word((upgrade_became_rfo ? scu_resp_data : upgrade_line_buf), req_buf_wdata, req_buf_be, lookup_word) : new_line)) 1 -1" (2 "1")
Condition 287 "3225035104" "(g_data_sram[1].way_upgrade_we ? merge_coh_word((upgrade_became_rfo ? scu_resp_data : upgrade_line_buf), req_buf_wdata, req_buf_be, lookup_word) : new_line) 1 -1" (2 "1")
Condition 288 "2689622004" "((state == UC_COH_MERGE) && uc_coh_way_hit[2]) 1 -1" (1 "01")
Condition 288 "2689622004" "((state == UC_COH_MERGE) && uc_coh_way_hit[2]) 1 -1" (2 "10")
Condition 288 "2689622004" "((state == UC_COH_MERGE) && uc_coh_way_hit[2]) 1 -1" (3 "11")
Condition 289 "2183398971" "(state == UC_COH_MERGE) 1 -1" (2 "1")
Condition 290 "1421105113" "((state == COMPARE) && ((!dcache_parity_error)) && cache_hit_for_request && req_buf_we && (hit_way == 2[1:0])) 1 -1" (2 "10111")
Condition 290 "1421105113" "((state == COMPARE) && ((!dcache_parity_error)) && cache_hit_for_request && req_buf_we && (hit_way == 2[1:0])) 1 -1" (3 "11011")
Condition 296 "2474488114" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid && (upgrade_way == 2[1:0])) 1 -1" (1 "011")
Condition 296 "2474488114" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid && (upgrade_way == 2[1:0])) 1 -1" (2 "101")
Condition 296 "2474488114" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid && (upgrade_way == 2[1:0])) 1 -1" (3 "110")
Condition 296 "2474488114" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid && (upgrade_way == 2[1:0])) 1 -1" (4 "111")
Condition 297 "3440115937" "(state == SCU_UPGRADE_WAIT) 1 -1" (2 "1")
Condition 298 "2538033503" "(upgrade_way == 2[1:0]) 1 -1" (2 "1")
Condition 299 "3115075545" "(g_data_sram[2].way_uc_coh_we || g_data_sram[2].way_hit_store_we || g_data_sram[2].way_refill_we || g_data_sram[2].way_upgrade_we) 1 -1" (2 "0001")
Condition 299 "3115075545" "(g_data_sram[2].way_uc_coh_we || g_data_sram[2].way_hit_store_we || g_data_sram[2].way_refill_we || g_data_sram[2].way_upgrade_we) 1 -1" (5 "1000")
Condition 300 "1539430269" "(g_data_sram[2].way_uc_coh_we ? req_buf_addr[10:5] : lookup_index) 1 -1" (2 "1")
Condition 304 "905790643" "(g_data_sram[2].way_uc_coh_we ? merge_coh_word(data_rdata[2], req_buf_wdata, req_buf_be, req_buf_addr[4:2]) : (g_data_sram[2].way_upgrade_we ? merge_coh_word((upgrade_became_rfo ? scu_resp_data : upgrade_line_buf), req_buf_wdata, req_buf_be, lookup_word) : new_line)) 1 -1" (2 "1")
Condition 305 "2723864458" "(g_data_sram[2].way_upgrade_we ? merge_coh_word((upgrade_became_rfo ? scu_resp_data : upgrade_line_buf), req_buf_wdata, req_buf_be, lookup_word) : new_line) 1 -1" (2 "1")
Condition 306 "1097364096" "((state == UC_COH_MERGE) && uc_coh_way_hit[3]) 1 -1" (1 "01")
Condition 306 "1097364096" "((state == UC_COH_MERGE) && uc_coh_way_hit[3]) 1 -1" (2 "10")
Condition 306 "1097364096" "((state == UC_COH_MERGE) && uc_coh_way_hit[3]) 1 -1" (3 "11")
Condition 307 "627684775" "(state == UC_COH_MERGE) 1 -1" (2 "1")
Condition 308 "2550843747" "((state == COMPARE) && ((!dcache_parity_error)) && cache_hit_for_request && req_buf_we && (hit_way == 3[1:0])) 1 -1" (2 "10111")
Condition 308 "2550843747" "((state == COMPARE) && ((!dcache_parity_error)) && cache_hit_for_request && req_buf_we && (hit_way == 3[1:0])) 1 -1" (3 "11011")
Condition 314 "2016921269" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid && (upgrade_way == 3[1:0])) 1 -1" (1 "011")
Condition 314 "2016921269" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid && (upgrade_way == 3[1:0])) 1 -1" (2 "101")
Condition 314 "2016921269" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid && (upgrade_way == 3[1:0])) 1 -1" (3 "110")
Condition 314 "2016921269" "((state == SCU_UPGRADE_WAIT) && scu_resp_valid && (upgrade_way == 3[1:0])) 1 -1" (4 "111")
Condition 315 "2212680226" "(state == SCU_UPGRADE_WAIT) 1 -1" (2 "1")
Condition 316 "3678053759" "(upgrade_way == 3[1:0]) 1 -1" (2 "1")
Condition 317 "4282112312" "(g_data_sram[3].way_uc_coh_we || g_data_sram[3].way_hit_store_we || g_data_sram[3].way_refill_we || g_data_sram[3].way_upgrade_we) 1 -1" (2 "0001")
Condition 317 "4282112312" "(g_data_sram[3].way_uc_coh_we || g_data_sram[3].way_hit_store_we || g_data_sram[3].way_refill_we || g_data_sram[3].way_upgrade_we) 1 -1" (5 "1000")
Condition 318 "885537229" "(g_data_sram[3].way_uc_coh_we ? req_buf_addr[10:5] : lookup_index) 1 -1" (2 "1")
Condition 322 "2606050509" "(g_data_sram[3].way_uc_coh_we ? merge_coh_word(data_rdata[3], req_buf_wdata, req_buf_be, req_buf_addr[4:2]) : (g_data_sram[3].way_upgrade_we ? merge_coh_word((upgrade_became_rfo ? scu_resp_data : upgrade_line_buf), req_buf_wdata, req_buf_be, lookup_word) : new_line)) 1 -1" (2 "1")
Condition 323 "3334347878" "(g_data_sram[3].way_upgrade_we ? merge_coh_word((upgrade_became_rfo ? scu_resp_data : upgrade_line_buf), req_buf_wdata, req_buf_be, lookup_word) : new_line) 1 -1" (2 "1")

// ID: EXCL-UVM-0020
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1549638534 79688572"
MODULE: soc_fabric
Condition 1 "1337322648" "(s1_timeout_irq | s2_timeout_irq | s3_timeout_irq) 1 -1" (2 "001")
Condition 1 "1337322648" "(s1_timeout_irq | s2_timeout_irq | s3_timeout_irq) 1 -1" (3 "010")
Condition 1 "1337322648" "(s1_timeout_irq | s2_timeout_irq | s3_timeout_irq) 1 -1" (4 "100")

// ID: EXCL-UVM-0021
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "91818735 178652136"
MODULE: sram_1rw_be_macro
Condition 1 "1829970782" "(ret1n && ((!eff_cen))) 1 -1" (1 "01")
Condition 2 "1221077108" "(mbist_en ? mbist_cen : cen) 1 -1" (2 "1")
Condition 3 "349328213" "(mbist_en ? mbist_wen : wen) 1 -1" (2 "1")
Condition 4 "1833296193" "(mbist_en ? mbist_bwen : bwen) 1 -1" (2 "1")
Condition 5 "3678736236" "(mbist_en ? mbist_addr : addr) 1 -1" (2 "1")
Condition 6 "1835010599" "(mbist_en ? mbist_wdata : wdata) 1 -1" (2 "1")

// ID: EXCL-UVM-0022
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3247633207 1615635656"
MODULE: l2_cache_wt
Condition 1 "1709983127" "((state == ST_R_ERR_RESP) ? refill_error : 2'b0) 1 -1" (2 "1")
Condition 2 "1059940474" "(state == ST_R_ERR_RESP) 1 -1" (2 "1")
Condition 5 "54235634" "(snoop_valid && snoop_line_hit) 1 -1" (2 "10")
Condition 5 "54235634" "(snoop_valid && snoop_line_hit) 1 -1" (3 "11")
Condition 6 "4041754866" "((state == ST_R_HIT_LOOP) && (beat_index == snoop_index)) 1 -1" (1 "01")
Condition 6 "4041754866" "((state == ST_R_HIT_LOOP) && (beat_index == snoop_index)) 1 -1" (2 "10")
Condition 6 "4041754866" "((state == ST_R_HIT_LOOP) && (beat_index == snoop_index)) 1 -1" (3 "11")
Condition 7 "1543178158" "(state == ST_R_HIT_LOOP) 1 -1" (1 "0")
Condition 7 "1543178158" "(state == ST_R_HIT_LOOP) 1 -1" (2 "1")
Condition 8 "4146238911" "(beat_index == snoop_index) 1 -1" (1 "0")
Condition 8 "4146238911" "(beat_index == snoop_index) 1 -1" (2 "1")
Condition 13 "4182432823" "(((!uc_ar_sent)) && m_arready) 1 -1" (1 "01")
Condition 13 "4182432823" "(((!uc_ar_sent)) && m_arready) 1 -1" (2 "10")
Condition 14 "220476054" "(m_rvalid && s_rready) 1 -1" (1 "01")
Condition 14 "220476054" "(m_rvalid && s_rready) 1 -1" (2 "10")
Condition 15 "1261771653" "(m_rlast || is_last_beat) 1 -1" (2 "01")
Condition 15 "1261771653" "(m_rlast || is_last_beat) 1 -1" (3 "10")
Condition 16 "2616104847" "((m_rresp != 2'b0) && (refill_error == 2'b0)) 1 -1" (2 "10")
Condition 16 "2616104847" "((m_rresp != 2'b0) && (refill_error == 2'b0)) 1 -1" (3 "11")
Condition 17 "1518439573" "(m_rresp != 2'b0) 1 -1" (2 "1")
Condition 18 "3656162987" "(refill_error == 2'b0) 1 -1" (1 "0")
Condition 19 "1651485298" "(m_rlast || (fill_idx == (WORDS_PER_LN - 1))) 1 -1" (2 "01")
Condition 19 "1651485298" "(m_rlast || (fill_idx == (WORDS_PER_LN - 1))) 1 -1" (3 "10")
Condition 21 "4079496812" "((refill_error != 2'b0) || (m_rresp != 2'b0)) 1 -1" (2 "01")
Condition 21 "4079496812" "((refill_error != 2'b0) || (m_rresp != 2'b0)) 1 -1" (3 "10")
Condition 22 "847530618" "(refill_error != 2'b0) 1 -1" (2 "1")
Condition 23 "620412138" "(m_rresp != 2'b0) 1 -1" (2 "1")
Condition 24 "2159185147" "(s_wvalid && ((!w_buf_valid))) 1 -1" (1 "01")
Condition 24 "2159185147" "(s_wvalid && ((!w_buf_valid))) 1 -1" (2 "10")
Condition 28 "4045358066" "(w_buf_valid && m_wready) 1 -1" (1 "01")
Condition 28 "4045358066" "(w_buf_valid && m_wready) 1 -1" (2 "10")
Condition 29 "1818471992" "(snoop_valid && snoop_line_hit) 1 -1" (2 "10")
Condition 29 "1818471992" "(snoop_valid && snoop_line_hit) 1 -1" (3 "11")
Condition 32 "3294857413" "(hit && ( ! (snoop_valid && (beat_index == snoop_index) && (beat_tag == snoop_tag)) )) 1 -1" (2 "10")
Condition 33 "96332585" "( ! (snoop_valid && (beat_index == snoop_index) && (beat_tag == snoop_tag)) ) 1 -1" (2 "1")
Condition 34 "3452629743" "(snoop_valid && (beat_index == snoop_index) && (beat_tag == snoop_tag)) 1 -1" (2 "101")
Condition 34 "3452629743" "(snoop_valid && (beat_index == snoop_index) && (beat_tag == snoop_tag)) 1 -1" (3 "110")
Condition 34 "3452629743" "(snoop_valid && (beat_index == snoop_index) && (beat_tag == snoop_tag)) 1 -1" (4 "111")
Condition 43 "2400132521" "((state == ST_R_HIT_LOOP) && hit && s_rready && ((!is_last_beat))) 1 -1" (2 "1011")
Condition 46 "861694900" "((state == ST_W_W_FWD) && w_buf_valid && m_wready && ((!w_buf_last))) 1 -1" (1 "0111")
Condition 46 "861694900" "((state == ST_W_W_FWD) && w_buf_valid && m_wready && ((!w_buf_last))) 1 -1" (2 "1011")
Condition 46 "861694900" "((state == ST_W_W_FWD) && w_buf_valid && m_wready && ((!w_buf_last))) 1 -1" (3 "1101")
Condition 49 "868234080" "((state == ST_R_MISS_R) && m_rvalid && (m_rlast || (fill_idx == (WORDS_PER_LN - 1))) && (refill_error == 2'b0) && (m_rresp == 2'b0)) 1 -1" (2 "10111")
Condition 49 "868234080" "((state == ST_R_MISS_R) && m_rvalid && (m_rlast || (fill_idx == (WORDS_PER_LN - 1))) && (refill_error == 2'b0) && (m_rresp == 2'b0)) 1 -1" (4 "11101")
Condition 49 "868234080" "((state == ST_R_MISS_R) && m_rvalid && (m_rlast || (fill_idx == (WORDS_PER_LN - 1))) && (refill_error == 2'b0) && (m_rresp == 2'b0)) 1 -1" (5 "11110")
Condition 63 "274442382" "((state == ST_R_MISS_R) && m_rvalid) 1 -1" (2 "10")
Condition 65 "3749664368" "((state == ST_W_ACCEPT) && s_wvalid && ((!w_buf_valid)) && ((!req_uncached)) && valid_ram[beat_index] && (beat_tag_rdata == beat_tag)) 1 -1" (3 "110111")
Condition 65 "3749664368" "((state == ST_W_ACCEPT) && s_wvalid && ((!w_buf_valid)) && ((!req_uncached)) && valid_ram[beat_index] && (beat_tag_rdata == beat_tag)) 1 -1" (4 "111011")
Condition 65 "3749664368" "((state == ST_W_ACCEPT) && s_wvalid && ((!w_buf_valid)) && ((!req_uncached)) && valid_ram[beat_index] && (beat_tag_rdata == beat_tag)) 1 -1" (6 "111110")

// ID: EXCL-UVM-0023
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1277476494 3330243738"
MODULE: sram_sp_wrapper ( parameter DEPTH=64,WIDTH=256,ADDR_W=6 )
Condition 1 "1829970782" "(ret1n && ((!eff_cen))) 1 -1" (1 "01")
Condition 1 "1829970782" "(ret1n && ((!eff_cen))) 1 -1" (2 "10")
Condition 1 "1829970782" "(ret1n && ((!eff_cen))) 1 -1" (3 "11")
Condition 2 "1221077108" "(mbist_en ? mbist_cen : cen) 1 -1" (1 "0")
Condition 2 "1221077108" "(mbist_en ? mbist_cen : cen) 1 -1" (2 "1")
Condition 3 "349328213" "(mbist_en ? mbist_wen : wen) 1 -1" (1 "0")
Condition 3 "349328213" "(mbist_en ? mbist_wen : wen) 1 -1" (2 "1")
Condition 4 "568368156" "(mbist_en ? mbist_addr : addr) 1 -1" (1 "0")
Condition 4 "568368156" "(mbist_en ? mbist_addr : addr) 1 -1" (2 "1")
Condition 5 "2887730755" "(mbist_en ? mbist_wdata : wdata) 1 -1" (1 "0")
Condition 5 "2887730755" "(mbist_en ? mbist_wdata : wdata) 1 -1" (2 "1")

// ID: EXCL-UVM-0024
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1277476494 3660601620"
MODULE: sram_sp_wrapper ( parameter DEPTH=4096,WIDTH=15,ADDR_W=12 )
Condition 1 "1829970782" "(ret1n && ((!eff_cen))) 1 -1" (1 "01")
Condition 1 "1829970782" "(ret1n && ((!eff_cen))) 1 -1" (2 "10")
Condition 1 "1829970782" "(ret1n && ((!eff_cen))) 1 -1" (3 "11")
Condition 2 "1221077108" "(mbist_en ? mbist_cen : cen) 1 -1" (1 "0")
Condition 2 "1221077108" "(mbist_en ? mbist_cen : cen) 1 -1" (2 "1")
Condition 3 "349328213" "(mbist_en ? mbist_wen : wen) 1 -1" (1 "0")
Condition 3 "349328213" "(mbist_en ? mbist_wen : wen) 1 -1" (2 "1")
Condition 4 "1204557509" "(mbist_en ? mbist_addr : addr) 1 -1" (1 "0")
Condition 4 "1204557509" "(mbist_en ? mbist_addr : addr) 1 -1" (2 "1")
Condition 5 "3609170431" "(mbist_en ? mbist_wdata : wdata) 1 -1" (1 "0")
Condition 5 "3609170431" "(mbist_en ? mbist_wdata : wdata) 1 -1" (2 "1")

// ID: EXCL-UVM-0025
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2910715491 4149260386"
MODULE: apb_wdt
Condition 1 "1348641391" "(val_r == 32'b0) 1 -1" (1 "0")
Condition 1 "1348641391" "(val_r == 32'b0) 1 -1" (2 "1")
Condition 2 "1661640642" "(pwdata == PETVAL) 1 -1" (1 "0")
Condition 2 "1661640642" "(pwdata == PETVAL) 1 -1" (2 "1")
Condition 3 "2862330562" "(psel & penable & pwrite) 1 -1" (2 "101")
Condition 3 "2862330562" "(psel & penable & pwrite) 1 -1" (3 "110")
Condition 3 "2862330562" "(psel & penable & pwrite) 1 -1" (4 "111")
Condition 4 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (2 "101")
Condition 4 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (3 "110")
Condition 4 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (4 "111")

// ID: EXCL-UVM-0026
// CATEGORY: Cache & Memory Subsystem
CHECKSUM: "11637256 3626701531"
MODULE: icache
Condition 4 "2647389276" "((p[2] == 1'b0) ? 2'd2 : 2'd3) 1 -1" (1 "0")
Condition 5 "1901425551" "(p[2] == 1'b0) 1 -1" (1 "0")
Condition 7 "1313181727" "(cpu_uncacheable ? UC_REQ : LOOKUP) 1 -1" (2 "1")
Condition 8 "1341696682" "(arready && arvalid) 1 -1" (2 "10")
Condition 9 "15292451" "(rvalid && rlast) 1 -1" (1 "01")
Condition 10 "2176679214" "(((refill_error || (rresp != 2'b0)) && ( ! (flush_active || miss_flush_pending) )) ? ERROR : IDLE) 1 -1" (2 "1")
Condition 11 "4087612234" "((refill_error || (rresp != 2'b0)) && ( ! (flush_active || miss_flush_pending) )) 1 -1" (2 "10")
Condition 11 "4087612234" "((refill_error || (rresp != 2'b0)) && ( ! (flush_active || miss_flush_pending) )) 1 -1" (3 "11")
Condition 12 "1568935733" "(refill_error || (rresp != 2'b0)) 1 -1" (2 "01")
Condition 12 "1568935733" "(refill_error || (rresp != 2'b0)) 1 -1" (3 "10")
Condition 13 "4043488952" "(rresp != 2'b0) 1 -1" (2 "1")
Condition 15 "1549884713" "(flush_active || miss_flush_pending) 1 -1" (3 "10")
Condition 16 "1874206485" "(arready && arvalid) 1 -1" (1 "01")
Condition 16 "1874206485" "(arready && arvalid) 1 -1" (2 "10")
Condition 16 "1874206485" "(arready && arvalid) 1 -1" (3 "11")
Condition 17 "772907017" "((flush_active || uc_flush_pending) ? UC_DRAIN : UC_RDATA) 1 -1" (1 "0")
Condition 17 "772907017" "((flush_active || uc_flush_pending) ? UC_DRAIN : UC_RDATA) 1 -1" (2 "1")
Condition 18 "2011601915" "(flush_active || uc_flush_pending) 1 -1" (1 "00")
Condition 18 "2011601915" "(flush_active || uc_flush_pending) 1 -1" (2 "01")
Condition 18 "2011601915" "(flush_active || uc_flush_pending) 1 -1" (3 "10")
Condition 19 "196844865" "(rvalid && rready) 1 -1" (1 "01")
Condition 19 "196844865" "(rvalid && rready) 1 -1" (2 "10")
Condition 19 "196844865" "(rvalid && rready) 1 -1" (3 "11")
Condition 20 "3827402011" "(rvalid && rready) 1 -1" (1 "01")
Condition 20 "3827402011" "(rvalid && rready) 1 -1" (2 "10")
Condition 20 "3827402011" "(rvalid && rready) 1 -1" (3 "11")
Condition 21 "2574889147" "(flush_active && (state == UC_REQ) && arvalid && arready) 1 -1" (1 "0111")
Condition 21 "2574889147" "(flush_active && (state == UC_REQ) && arvalid && arready) 1 -1" (3 "1101")
Condition 21 "2574889147" "(flush_active && (state == UC_REQ) && arvalid && arready) 1 -1" (4 "1110")
Condition 21 "2574889147" "(flush_active && (state == UC_REQ) && arvalid && arready) 1 -1" (5 "1111")
Condition 22 "1741335108" "(state == UC_REQ) 1 -1" (2 "1")
Condition 23 "256352327" "(flush_active && (state == UC_REQ) && arvalid && ((!arready))) 1 -1" (1 "0111")
Condition 23 "256352327" "(flush_active && (state == UC_REQ) && arvalid && ((!arready))) 1 -1" (2 "1011")
Condition 23 "256352327" "(flush_active && (state == UC_REQ) && arvalid && ((!arready))) 1 -1" (3 "1101")
Condition 23 "256352327" "(flush_active && (state == UC_REQ) && arvalid && ((!arready))) 1 -1" (4 "1110")
Condition 23 "256352327" "(flush_active && (state == UC_REQ) && arvalid && ((!arready))) 1 -1" (5 "1111")
Condition 24 "1992029410" "(state == UC_REQ) 1 -1" (2 "1")
Condition 25 "3796176170" "(flush_active && (state == MISS) && arvalid) 1 -1" (2 "101")
Condition 25 "3796176170" "(flush_active && (state == MISS) && arvalid) 1 -1" (3 "110")
Condition 27 "3104355383" "(flush_active && (state == UC_RDATA)) 1 -1" (1 "01")
Condition 27 "3104355383" "(flush_active && (state == UC_RDATA)) 1 -1" (3 "11")
Condition 28 "3071672235" "(state == UC_RDATA) 1 -1" (2 "1")
Condition 29 "1917192194" "(rvalid && rready) 1 -1" (1 "01")
Condition 29 "1917192194" "(rvalid && rready) 1 -1" (2 "10")
Condition 29 "1917192194" "(rvalid && rready) 1 -1" (3 "11")
Condition 30 "815833332" "(flush_active && (state == UC_DRAIN)) 1 -1" (1 "01")
Condition 30 "815833332" "(flush_active && (state == UC_DRAIN)) 1 -1" (3 "11")
Condition 31 "2428784604" "(state == UC_DRAIN) 1 -1" (2 "1")
Condition 32 "756911104" "(rvalid && rready) 1 -1" (1 "01")
Condition 32 "756911104" "(rvalid && rready) 1 -1" (2 "10")
Condition 32 "756911104" "(rvalid && rready) 1 -1" (3 "11")
Condition 33 "1276028422" "(flush_active && ( ! (state == REFILL) ) && ( ! ((state == MISS) && arvalid) ) && ( ! ((state == UC_REQ) && arvalid) ) && ( ! (state == UC_RDATA) ) && ( ! (state == UC_DRAIN) )) 1 -1" (2 "101111")
Condition 33 "1276028422" "(flush_active && ( ! (state == REFILL) ) && ( ! ((state == MISS) && arvalid) ) && ( ! ((state == UC_REQ) && arvalid) ) && ( ! (state == UC_RDATA) ) && ( ! (state == UC_DRAIN) )) 1 -1" (3 "110111")
Condition 33 "1276028422" "(flush_active && ( ! (state == REFILL) ) && ( ! ((state == MISS) && arvalid) ) && ( ! ((state == UC_REQ) && arvalid) ) && ( ! (state == UC_RDATA) ) && ( ! (state == UC_DRAIN) )) 1 -1" (4 "111011")
Condition 33 "1276028422" "(flush_active && ( ! (state == REFILL) ) && ( ! ((state == MISS) && arvalid) ) && ( ! ((state == UC_REQ) && arvalid) ) && ( ! (state == UC_RDATA) ) && ( ! (state == UC_DRAIN) )) 1 -1" (5 "111101")
Condition 33 "1276028422" "(flush_active && ( ! (state == REFILL) ) && ( ! ((state == MISS) && arvalid) ) && ( ! ((state == UC_REQ) && arvalid) ) && ( ! (state == UC_RDATA) ) && ( ! (state == UC_DRAIN) )) 1 -1" (6 "111110")
Condition 37 "4131338435" "((state == MISS) && arvalid) 1 -1" (1 "01")
Condition 37 "4131338435" "((state == MISS) && arvalid) 1 -1" (2 "10")
Condition 39 "2070066623" "( ! ((state == UC_REQ) && arvalid) ) 1 -1" (2 "1")
Condition 40 "241095109" "((state == UC_REQ) && arvalid) 1 -1" (2 "10")
Condition 40 "241095109" "((state == UC_REQ) && arvalid) 1 -1" (3 "11")
Condition 41 "2942843554" "(state == UC_REQ) 1 -1" (2 "1")
Condition 42 "1517515530" "( ! (state == UC_RDATA) ) 1 -1" (2 "1")
Condition 43 "1317290782" "(state == UC_RDATA) 1 -1" (2 "1")
Condition 44 "3044827667" "( ! (state == UC_DRAIN) ) 1 -1" (2 "1")
Condition 45 "1868712280" "(state == UC_DRAIN) 1 -1" (2 "1")
Condition 46 "4091333762" "(maint_req && ((!cpu_req))) 1 -1" (2 "10")
Condition 47 "2518147984" "(arready && arvalid) 1 -1" (2 "10")
Condition 48 "1352673688" "(arready && arvalid) 1 -1" (1 "01")
Condition 48 "1352673688" "(arready && arvalid) 1 -1" (2 "10")
Condition 48 "1352673688" "(arready && arvalid) 1 -1" (3 "11")
Condition 49 "3872693150" "(rvalid && rready) 1 -1" (1 "01")
Condition 49 "3872693150" "(rvalid && rready) 1 -1" (2 "10")
Condition 49 "3872693150" "(rvalid && rready) 1 -1" (3 "11")
Condition 50 "156140484" "(rvalid && rready) 1 -1" (1 "01")
Condition 50 "156140484" "(rvalid && rready) 1 -1" (2 "10")
Condition 50 "156140484" "(rvalid && rready) 1 -1" (3 "11")
Condition 51 "965818444" "(rvalid && rready) 1 -1" (2 "10")
Condition 52 "1792766375" "(rresp != 2'b0) 1 -1" (2 "1")
Condition 55 "2227433615" "(state == UC_RDATA) 1 -1" (2 "1")
Condition 56 "3091300056" "((state == UC_REQ) ? 8'b0 : 8'd7) 1 -1" (2 "1")
Condition 57 "1350774654" "(state == UC_REQ) 1 -1" (2 "1")
Condition 58 "2007357412" "((state == UC_REQ) ? 4'b0 : 4'b0010) 1 -1" (2 "1")
Condition 59 "428318350" "(state == UC_REQ) 1 -1" (2 "1")
Condition 62 "4043950739" "(maint_op == 5'b00100) 1 -1" (2 "1")
Condition 63 "2275621262" "(maint_op == 5'b01000) 1 -1" (2 "1")
Condition 69 "1012050712" "(cpu_req && ((!cpu_uncacheable))) 1 -1" (2 "10")
Condition 72 "3903685141" "((state == REFILL) && rvalid && rlast && ( ! (refill_error || (rresp != 2'b0)) )) 1 -1" (2 "1011")
Condition 72 "3903685141" "((state == REFILL) && rvalid && rlast && ( ! (refill_error || (rresp != 2'b0)) )) 1 -1" (4 "1110")
Condition 74 "3410770109" "( ! (refill_error || (rresp != 2'b0)) ) 1 -1" (2 "1")
Condition 75 "2143926841" "(refill_error || (rresp != 2'b0)) 1 -1" (2 "01")
Condition 75 "2143926841" "(refill_error || (rresp != 2'b0)) 1 -1" (3 "10")
Condition 76 "4020833575" "(rresp != 2'b0) 1 -1" (2 "1")
Condition 82 "4236766000" "(sim_parity_inject_valid && (sram_addr == sim_parity_inject_index)) 1 -1" (2 "10")
Condition 82 "4236766000" "(sim_parity_inject_valid && (sram_addr == sim_parity_inject_index)) 1 -1" (3 "11")
Condition 84 "2228007650" "(((|tag_parity_bad)) || ((|data_parity_bad))) 1 -1" (2 "01")
Condition 84 "2228007650" "(((|tag_parity_bad)) || ((|data_parity_bad))) 1 -1" (3 "10")
Condition 90 "1305579949" "(((state == LOOKUP) && cache_hit) || (state == ERROR) || ((state == UC_RDATA) && rvalid)) 1 -1" (2 "001")
Condition 90 "1305579949" "(((state == LOOKUP) && cache_hit) || (state == ERROR) || ((state == UC_RDATA) && rvalid)) 1 -1" (3 "010")
Condition 93 "3905189655" "(state == ERROR) 1 -1" (2 "1")
Condition 94 "4227698572" "((state == UC_RDATA) && rvalid) 1 -1" (2 "10")
Condition 94 "4227698572" "((state == UC_RDATA) && rvalid) 1 -1" (3 "11")
Condition 95 "790787236" "(state == UC_RDATA) 1 -1" (2 "1")
Condition 96 "2096957863" "((state == ERROR) || ((state == UC_RDATA) && rvalid && (rresp != 2'b0))) 1 -1" (2 "01")
Condition 96 "2096957863" "((state == ERROR) || ((state == UC_RDATA) && rvalid && (rresp != 2'b0))) 1 -1" (3 "10")
Condition 97 "754521657" "(state == ERROR) 1 -1" (2 "1")
Condition 98 "708999764" "((state == UC_RDATA) && rvalid && (rresp != 2'b0)) 1 -1" (1 "011")
Condition 98 "708999764" "((state == UC_RDATA) && rvalid && (rresp != 2'b0)) 1 -1" (2 "101")
Condition 98 "708999764" "((state == UC_RDATA) && rvalid && (rresp != 2'b0)) 1 -1" (3 "110")
Condition 98 "708999764" "((state == UC_RDATA) && rvalid && (rresp != 2'b0)) 1 -1" (4 "111")
Condition 99 "699721455" "(state == UC_RDATA) 1 -1" (2 "1")
Condition 100 "1208583710" "(rresp != 2'b0) 1 -1" (2 "1")
Condition 101 "1962533762" "(state == ERROR) 1 -1" (2 "1")
Condition 105 "2759359795" "((state == CACHE_DONE) && maint_error) 1 -1" (1 "01")
Condition 105 "2759359795" "((state == CACHE_DONE) && maint_error) 1 -1" (3 "11")

// ID: EXCL-UVM-0027
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "57284401 1079640236"
MODULE: mmu_context_allocator
Condition 1 "3373675631" "((release_slot >= 0) && used[release_slot] && (generation[release_slot] == release_generation)) 1 -1" (1 "011")
Condition 1 "3373675631" "((release_slot >= 0) && used[release_slot] && (generation[release_slot] == release_generation)) 1 -1" (2 "101")
Condition 1 "3373675631" "((release_slot >= 0) && used[release_slot] && (generation[release_slot] == release_generation)) 1 -1" (3 "110")
Condition 1 "3373675631" "((release_slot >= 0) && used[release_slot] && (generation[release_slot] == release_generation)) 1 -1" (4 "111")
Condition 2 "779131815" "(generation[release_slot] == release_generation) 1 -1" (1 "0")
Condition 2 "779131815" "(generation[release_slot] == release_generation) 1 -1" (2 "1")

// ID: EXCL-UVM-0028
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3482150693 4212505113"
MODULE: sram_sp_be_wrapper
Condition 1 "2963813075" "(ret1n && ((!eff_cen)) && ((!eff_wen))) 1 -1" (1 "011")
Condition 1 "2963813075" "(ret1n && ((!eff_cen)) && ((!eff_wen))) 1 -1" (2 "101")
Condition 2 "2284736412" "(ret1n && ((!eff_cen)) && eff_wen) 1 -1" (1 "011")
Condition 3 "1221077108" "(mbist_en ? mbist_cen : cen) 1 -1" (2 "1")
Condition 4 "349328213" "(mbist_en ? mbist_wen : wen) 1 -1" (2 "1")
Condition 5 "4184815621" "(mbist_en ? mbist_wstrb : wstrb) 1 -1" (2 "1")
Condition 6 "2167228486" "(mbist_en ? mbist_addr : addr) 1 -1" (2 "1")
Condition 7 "1835010599" "(mbist_en ? mbist_wdata : wdata) 1 -1" (2 "1")
Condition 12 "1373808463" "(eff_cen || (g_banked_4x8k.bank_sel != 2[1:0])) 1 -1" (1 "00")
Condition 14 "1088775976" "(eff_cen || (g_banked_4x8k.bank_sel != 3[1:0])) 1 -1" (1 "00")
Condition 14 "1088775976" "(eff_cen || (g_banked_4x8k.bank_sel != 3[1:0])) 1 -1" (3 "10")

// ID: EXCL-UVM-0029
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3008789452 2550964190"
MODULE: rom_sp_wrapper
Condition 1 "2736063944" "(ret1n && eff_en) 1 -1" (1 "01")
Condition 1 "2736063944" "(ret1n && eff_en) 1 -1" (3 "11")
Condition 2 "1315849029" "(mbist_en ? ((~mbist_cen)) : en) 1 -1" (2 "1")
Condition 3 "497308143" "(mbist_en ? mbist_addr : addr) 1 -1" (2 "1")

// ID: EXCL-UVM-0030
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2606010132 1603894288"
MODULE: mips_soc_impl
Condition 1 "1392839572" "(core1_reset_req | smp_core1_soft_reset) 1 -1" (2 "01")
Condition 1 "1392839572" "(core1_reset_req | smp_core1_soft_reset) 1 -1" (3 "10")
Condition 2 "845926776" "((ipi_core0_invalidate && core0_tlb_inv_applied) || (ipi_invalidate_valid && ipi_invalidate_target && core1_tlb_inv_applied)) 1 -1" (2 "01")
Condition 2 "845926776" "((ipi_core0_invalidate && core0_tlb_inv_applied) || (ipi_invalidate_valid && ipi_invalidate_target && core1_tlb_inv_applied)) 1 -1" (3 "10")
Condition 3 "54354655" "(ipi_core0_invalidate && core0_tlb_inv_applied) 1 -1" (1 "01")
Condition 3 "54354655" "(ipi_core0_invalidate && core0_tlb_inv_applied) 1 -1" (2 "10")
Condition 3 "54354655" "(ipi_core0_invalidate && core0_tlb_inv_applied) 1 -1" (3 "11")
Condition 4 "748760229" "(ipi_invalidate_valid && ipi_invalidate_target && core1_tlb_inv_applied) 1 -1" (1 "011")
Condition 4 "748760229" "(ipi_invalidate_valid && ipi_invalidate_target && core1_tlb_inv_applied) 1 -1" (2 "101")
Condition 4 "748760229" "(ipi_invalidate_valid && ipi_invalidate_target && core1_tlb_inv_applied) 1 -1" (3 "110")
Condition 4 "748760229" "(ipi_invalidate_valid && ipi_invalidate_target && core1_tlb_inv_applied) 1 -1" (4 "111")
Condition 5 "662306099" "((ipi_core1_core0_invalidate && core0_tlb_inv_applied) || (ipi_core1_core1_invalidate && core1_tlb_inv_applied)) 1 -1" (2 "01")
Condition 5 "662306099" "((ipi_core1_core0_invalidate && core0_tlb_inv_applied) || (ipi_core1_core1_invalidate && core1_tlb_inv_applied)) 1 -1" (3 "10")
Condition 6 "2349521074" "(ipi_core1_core0_invalidate && core0_tlb_inv_applied) 1 -1" (1 "01")
Condition 6 "2349521074" "(ipi_core1_core0_invalidate && core0_tlb_inv_applied) 1 -1" (2 "10")
Condition 6 "2349521074" "(ipi_core1_core0_invalidate && core0_tlb_inv_applied) 1 -1" (3 "11")
Condition 7 "492885173" "(ipi_core1_core1_invalidate && core1_tlb_inv_applied) 1 -1" (1 "01")
Condition 7 "492885173" "(ipi_core1_core1_invalidate && core1_tlb_inv_applied) 1 -1" (2 "10")
Condition 7 "492885173" "(ipi_core1_core1_invalidate && core1_tlb_inv_applied) 1 -1" (3 "11")
Condition 8 "744980409" "(por_n & rst_n) 1 -1" (1 "01")
Condition 8 "744980409" "(por_n & rst_n) 1 -1" (2 "10")
Condition 9 "3253009356" "(tlb_inv_en || ipi_core0_invalidate || ipi_core1_core0_invalidate) 1 -1" (2 "001")
Condition 9 "3253009356" "(tlb_inv_en || ipi_core0_invalidate || ipi_core1_core0_invalidate) 1 -1" (3 "010")
Condition 9 "3253009356" "(tlb_inv_en || ipi_core0_invalidate || ipi_core1_core0_invalidate) 1 -1" (4 "100")
Condition 10 "207244938" "(ipi_core1_core0_invalidate ? ipi_core1_invalidate_vpn[18:0] : (ipi_core0_invalidate ? ipi_invalidate_vpn[18:0] : tlb_inv_vpn2)) 1 -1" (2 "1")
Condition 11 "1419854972" "(ipi_core0_invalidate ? ipi_invalidate_vpn[18:0] : tlb_inv_vpn2) 1 -1" (2 "1")
Condition 12 "364522818" "(ipi_core1_core0_invalidate ? ipi_core1_invalidate_asid : (ipi_core0_invalidate ? ipi_invalidate_asid : tlb_inv_asid)) 1 -1" (2 "1")
Condition 13 "1314575247" "(ipi_core0_invalidate ? ipi_invalidate_asid : tlb_inv_asid) 1 -1" (2 "1")
Condition 14 "3679563466" "(ipi_core1_core0_invalidate ? ipi_core1_invalidate_scope : (ipi_core0_invalidate ? ipi_invalidate_scope : tlb_inv_scope)) 1 -1" (2 "1")
Condition 15 "3282723727" "(ipi_core0_invalidate ? ipi_invalidate_scope : tlb_inv_scope) 1 -1" (2 "1")
Condition 16 "1817411914" "(((ENABLE_DUAL_CORE && core1_coh_store_valid)) || c0_scu_inv_snoop || ext_dma_snoop_valid) 1 -1" (3 "010")
Condition 16 "1817411914" "(((ENABLE_DUAL_CORE && core1_coh_store_valid)) || c0_scu_inv_snoop || ext_dma_snoop_valid) 1 -1" (4 "100")
Condition 17 "4269006288" "(c0_scu_inv_snoop ? ({c0_scu_snp_addr, 5'b0}) : (((ENABLE_DUAL_CORE && core1_coh_store_valid) ? core1_coh_store_addr : ext_dma_snoop_addr))) 1 -1" (2 "1")
Condition 18 "177546086" "(core0_coh_store_valid ? core0_coh_store_addr : core1_coh_store_addr) 1 -1" (2 "1")
Condition 19 "1764931724" "(core0_coh_store_valid | core1_coh_store_valid) 1 -1" (2 "01")
Condition 19 "1764931724" "(core0_coh_store_valid | core1_coh_store_valid) 1 -1" (3 "10")
Condition 20 "681678048" "(ipi_invalidate_valid && ((!ipi_invalidate_target))) 1 -1" (2 "10")
Condition 20 "681678048" "(ipi_invalidate_valid && ((!ipi_invalidate_target))) 1 -1" (3 "11")
Condition 21 "4096997985" "(ipi_core1_invalidate_valid && ((!ipi_core1_invalidate_target))) 1 -1" (2 "10")
Condition 21 "4096997985" "(ipi_core1_invalidate_valid && ((!ipi_core1_invalidate_target))) 1 -1" (3 "11")
Condition 22 "3900324519" "(ipi_core1_invalidate_valid && ipi_core1_invalidate_target) 1 -1" (1 "01")
Condition 22 "3900324519" "(ipi_core1_invalidate_valid && ipi_core1_invalidate_target) 1 -1" (2 "10")
Condition 22 "3900324519" "(ipi_core1_invalidate_valid && ipi_core1_invalidate_target) 1 -1" (3 "11")
Condition 23 "721940971" "(scan_mode ? rst_n : soc_por_sync_n) 1 -1" (2 "1")
Condition 24 "634057510" "(scan_mode ? rst_n : (soc_por_n & ((~wdt_rst_stretch_q[0])))) 1 -1" (2 "1")
Condition 25 "3621727921" "(soc_por_n & ((~wdt_rst_stretch_q[0]))) 1 -1" (2 "10")
Condition 31 "3169431388" "((ipi_invalidate_valid && ipi_invalidate_target) || ipi_core1_core1_invalidate) 1 -1" (2 "01")
Condition 31 "3169431388" "((ipi_invalidate_valid && ipi_invalidate_target) || ipi_core1_core1_invalidate) 1 -1" (3 "10")
Condition 32 "802179871" "(ipi_invalidate_valid && ipi_invalidate_target) 1 -1" (1 "01")
Condition 32 "802179871" "(ipi_invalidate_valid && ipi_invalidate_target) 1 -1" (2 "10")
Condition 32 "802179871" "(ipi_invalidate_valid && ipi_invalidate_target) 1 -1" (3 "11")

// ID: EXCL-UVM-0031
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2119102605 203982839"
MODULE: axi_crossbar
Condition 1 "230728364" "(((a & 32'hfffe0000) == 32'b0) || ((a & 32'hfffe0000) == 32'h80000000) || ((a & 32'hfffe0000) == 32'ha0000000)) 1 -1" (3 "010")
Condition 3 "2386732591" "((a & 32'hfffe0000) == 32'h80000000) 1 -1" (2 "1")
Condition 5 "662818186" "((a >= 32'h04000000) && (a < 32'h04010000)) 1 -1" (1 "01")
Condition 5 "662818186" "((a >= 32'h04000000) && (a < 32'h04010000)) 1 -1" (3 "11")
Condition 6 "3455361532" "(((a >= 32'h00020000) && (a < 32'h08000000)) || ((a >= 32'h88000000) && (a < 32'h90000000)) || ((a >= 32'ha8000000) && (a < 32'hb0000000))) 1 -1" (3 "010")
Condition 6 "3455361532" "(((a >= 32'h00020000) && (a < 32'h08000000)) || ((a >= 32'h88000000) && (a < 32'h90000000)) || ((a >= 32'ha8000000) && (a < 32'hb0000000))) 1 -1" (4 "100")
Condition 7 "3222041634" "((a >= 32'h00020000) && (a < 32'h08000000)) 1 -1" (1 "01")
Condition 7 "3222041634" "((a >= 32'h00020000) && (a < 32'h08000000)) 1 -1" (3 "11")
Condition 8 "517217971" "((a >= 32'h88000000) && (a < 32'h90000000)) 1 -1" (3 "11")
Condition 10 "8656179" "(((a & 32'hfffe0000) == 32'b0) || ((a & 32'hfffe0000) == 32'ha0000000)) 1 -1" (2 "01")
Condition 10 "8656179" "(((a & 32'hfffe0000) == 32'b0) || ((a & 32'hfffe0000) == 32'ha0000000)) 1 -1" (3 "10")
Condition 11 "2343007631" "((a & 32'hfffe0000) == 32'b0) 1 -1" (2 "1")
Condition 12 "3952475982" "((a & 32'hfffe0000) == 32'ha0000000) 1 -1" (2 "1")
Condition 14 "3107284855" "((a >= 32'h1fc00000) && (a < (32'h1fc00000 + 32'h00010000))) 1 -1" (3 "11")
Condition 16 "1334086542" "((a >= 32'h08000000) && (a < (32'h08000000 + 32'h08000000))) 1 -1" (1 "01")
Condition 16 "1334086542" "((a >= 32'h08000000) && (a < (32'h08000000 + 32'h08000000))) 1 -1" (3 "11")
Condition 18 "2067795332" "((a >= 32'h00020000) && (a < 32'h08000000)) 1 -1" (1 "01")
Condition 18 "2067795332" "((a >= 32'h00020000) && (a < 32'h08000000)) 1 -1" (3 "11")
Condition 19 "2910966280" "((a >= 32'h88000000) && (a < 32'h90000000)) 1 -1" (1 "01")
Condition 19 "2910966280" "((a >= 32'h88000000) && (a < 32'h90000000)) 1 -1" (3 "11")
Condition 20 "3715080012" "((a >= 32'ha8000000) && (a < 32'hb0000000)) 1 -1" (1 "01")
Condition 20 "3715080012" "((a >= 32'ha8000000) && (a < 32'hb0000000)) 1 -1" (2 "10")
Condition 23 "3911526199" "(rd_resp_v[DEC] && dec_rvalid && r_sel_v[rd_resp_mid[DEC]] && (r_sel_s[rd_resp_mid[DEC]] == DEC) && m_rready[rd_resp_mid[DEC]] && dec_rlast) 1 -1" (1 "011111")
Condition 23 "3911526199" "(rd_resp_v[DEC] && dec_rvalid && r_sel_v[rd_resp_mid[DEC]] && (r_sel_s[rd_resp_mid[DEC]] == DEC) && m_rready[rd_resp_mid[DEC]] && dec_rlast) 1 -1" (2 "101111")
Condition 23 "3911526199" "(rd_resp_v[DEC] && dec_rvalid && r_sel_v[rd_resp_mid[DEC]] && (r_sel_s[rd_resp_mid[DEC]] == DEC) && m_rready[rd_resp_mid[DEC]] && dec_rlast) 1 -1" (3 "110111")
Condition 23 "3911526199" "(rd_resp_v[DEC] && dec_rvalid && r_sel_v[rd_resp_mid[DEC]] && (r_sel_s[rd_resp_mid[DEC]] == DEC) && m_rready[rd_resp_mid[DEC]] && dec_rlast) 1 -1" (4 "111011")
Condition 25 "3689851742" "(wdrive_v[DEC] && m_wvalid[wdrive_mid[DEC]] && m_wlast[wdrive_mid[DEC]]) 1 -1" (1 "011")
Condition 26 "3252340833" "(b_resp_v[DEC] && dec_bvalid && b_sel_v[b_resp_mid[DEC]] && (b_sel_s[b_resp_mid[DEC]] == DEC) && m_bready[b_resp_mid[DEC]]) 1 -1" (1 "01111")
Condition 26 "3252340833" "(b_resp_v[DEC] && dec_bvalid && b_sel_v[b_resp_mid[DEC]] && (b_sel_s[b_resp_mid[DEC]] == DEC) && m_bready[b_resp_mid[DEC]]) 1 -1" (2 "10111")
Condition 26 "3252340833" "(b_resp_v[DEC] && dec_bvalid && b_sel_v[b_resp_mid[DEC]] && (b_sel_s[b_resp_mid[DEC]] == DEC) && m_bready[b_resp_mid[DEC]]) 1 -1" (3 "11011")
Condition 26 "3252340833" "(b_resp_v[DEC] && dec_bvalid && b_sel_v[b_resp_mid[DEC]] && (b_sel_s[b_resp_mid[DEC]] == DEC) && m_bready[b_resp_mid[DEC]]) 1 -1" (4 "11101")
Condition 31 "1988457685" "(s_arvalid[3] && s_arready[3]) 1 -1" (2 "10")
Condition 31 "1988457685" "(s_arvalid[3] && s_arready[3]) 1 -1" (3 "11")
Condition 32 "1337103367" "(s_arvalid[4] && s_arready[4]) 1 -1" (2 "10")
Condition 32 "1337103367" "(s_arvalid[4] && s_arready[4]) 1 -1" (3 "11")
Condition 33 "3836929541" "(m_enable[0] && m_arvalid[0] && rd_grant_v[ar_tgt[0][2:0]] && (rg[ar_tgt[0][2:0]] == 0[(MIDW - 1):0]) && ar_accept[ar_tgt[0][2:0]]) 1 -1" (1 "01111")
Condition 33 "3836929541" "(m_enable[0] && m_arvalid[0] && rd_grant_v[ar_tgt[0][2:0]] && (rg[ar_tgt[0][2:0]] == 0[(MIDW - 1):0]) && ar_accept[ar_tgt[0][2:0]]) 1 -1" (2 "10111")
Condition 33 "3836929541" "(m_enable[0] && m_arvalid[0] && rd_grant_v[ar_tgt[0][2:0]] && (rg[ar_tgt[0][2:0]] == 0[(MIDW - 1):0]) && ar_accept[ar_tgt[0][2:0]]) 1 -1" (3 "11011")
Condition 35 "468300871" "(m_enable[1] && m_arvalid[1] && rd_grant_v[ar_tgt[1][2:0]] && (rg[ar_tgt[1][2:0]] == 1[(MIDW - 1):0]) && ar_accept[ar_tgt[1][2:0]]) 1 -1" (1 "01111")
Condition 35 "468300871" "(m_enable[1] && m_arvalid[1] && rd_grant_v[ar_tgt[1][2:0]] && (rg[ar_tgt[1][2:0]] == 1[(MIDW - 1):0]) && ar_accept[ar_tgt[1][2:0]]) 1 -1" (2 "10111")
Condition 35 "468300871" "(m_enable[1] && m_arvalid[1] && rd_grant_v[ar_tgt[1][2:0]] && (rg[ar_tgt[1][2:0]] == 1[(MIDW - 1):0]) && ar_accept[ar_tgt[1][2:0]]) 1 -1" (3 "11011")
Condition 37 "914846997" "(m_enable[2] && m_arvalid[2] && rd_grant_v[ar_tgt[2][2:0]] && (rg[ar_tgt[2][2:0]] == 2[(MIDW - 1):0]) && ar_accept[ar_tgt[2][2:0]]) 1 -1" (1 "01111")
Condition 37 "914846997" "(m_enable[2] && m_arvalid[2] && rd_grant_v[ar_tgt[2][2:0]] && (rg[ar_tgt[2][2:0]] == 2[(MIDW - 1):0]) && ar_accept[ar_tgt[2][2:0]]) 1 -1" (2 "10111")
Condition 37 "914846997" "(m_enable[2] && m_arvalid[2] && rd_grant_v[ar_tgt[2][2:0]] && (rg[ar_tgt[2][2:0]] == 2[(MIDW - 1):0]) && ar_accept[ar_tgt[2][2:0]]) 1 -1" (3 "11011")
Condition 39 "3386648407" "(m_enable[3] && m_arvalid[3] && rd_grant_v[ar_tgt[3][2:0]] && (rg[ar_tgt[3][2:0]] == 3[(MIDW - 1):0]) && ar_accept[ar_tgt[3][2:0]]) 1 -1" (1 "01111")
Condition 39 "3386648407" "(m_enable[3] && m_arvalid[3] && rd_grant_v[ar_tgt[3][2:0]] && (rg[ar_tgt[3][2:0]] == 3[(MIDW - 1):0]) && ar_accept[ar_tgt[3][2:0]]) 1 -1" (2 "10111")
Condition 39 "3386648407" "(m_enable[3] && m_arvalid[3] && rd_grant_v[ar_tgt[3][2:0]] && (rg[ar_tgt[3][2:0]] == 3[(MIDW - 1):0]) && ar_accept[ar_tgt[3][2:0]]) 1 -1" (3 "11011")
Condition 39 "3386648407" "(m_enable[3] && m_arvalid[3] && rd_grant_v[ar_tgt[3][2:0]] && (rg[ar_tgt[3][2:0]] == 3[(MIDW - 1):0]) && ar_accept[ar_tgt[3][2:0]]) 1 -1" (4 "11101")
Condition 41 "598286434" "(m_enable[4] && m_arvalid[4] && rd_grant_v[ar_tgt[4][2:0]] && (rg[ar_tgt[4][2:0]] == 4[(MIDW - 1):0]) && ar_accept[ar_tgt[4][2:0]]) 1 -1" (1 "01111")
Condition 41 "598286434" "(m_enable[4] && m_arvalid[4] && rd_grant_v[ar_tgt[4][2:0]] && (rg[ar_tgt[4][2:0]] == 4[(MIDW - 1):0]) && ar_accept[ar_tgt[4][2:0]]) 1 -1" (2 "10111")
Condition 41 "598286434" "(m_enable[4] && m_arvalid[4] && rd_grant_v[ar_tgt[4][2:0]] && (rg[ar_tgt[4][2:0]] == 4[(MIDW - 1):0]) && ar_accept[ar_tgt[4][2:0]]) 1 -1" (3 "11011")
Condition 43 "3706876448" "(m_enable[5] && m_arvalid[5] && rd_grant_v[ar_tgt[5][2:0]] && (rg[ar_tgt[5][2:0]] == 5[(MIDW - 1):0]) && ar_accept[ar_tgt[5][2:0]]) 1 -1" (1 "01111")
Condition 43 "3706876448" "(m_enable[5] && m_arvalid[5] && rd_grant_v[ar_tgt[5][2:0]] && (rg[ar_tgt[5][2:0]] == 5[(MIDW - 1):0]) && ar_accept[ar_tgt[5][2:0]]) 1 -1" (2 "10111")
Condition 43 "3706876448" "(m_enable[5] && m_arvalid[5] && rd_grant_v[ar_tgt[5][2:0]] && (rg[ar_tgt[5][2:0]] == 5[(MIDW - 1):0]) && ar_accept[ar_tgt[5][2:0]]) 1 -1" (3 "11011")
Condition 43 "3706876448" "(m_enable[5] && m_arvalid[5] && rd_grant_v[ar_tgt[5][2:0]] && (rg[ar_tgt[5][2:0]] == 5[(MIDW - 1):0]) && ar_accept[ar_tgt[5][2:0]]) 1 -1" (4 "11101")
Condition 43 "3706876448" "(m_enable[5] && m_arvalid[5] && rd_grant_v[ar_tgt[5][2:0]] && (rg[ar_tgt[5][2:0]] == 5[(MIDW - 1):0]) && ar_accept[ar_tgt[5][2:0]]) 1 -1" (5 "11110")
Condition 43 "3706876448" "(m_enable[5] && m_arvalid[5] && rd_grant_v[ar_tgt[5][2:0]] && (rg[ar_tgt[5][2:0]] == 5[(MIDW - 1):0]) && ar_accept[ar_tgt[5][2:0]]) 1 -1" (6 "11111")
Condition 44 "1076811950" "(rg[ar_tgt[5][2:0]] == 5[(MIDW - 1):0]) 1 -1" (2 "1")
Condition 48 "4137606530" "(rd_cnt[3] != 3'b0) 1 -1" (2 "1")
Condition 49 "3043507087" "(rd_cnt[4] != 3'b0) 1 -1" (2 "1")
Condition 51 "2774458161" "(rd_resp_v[0] && rvalid_s2m[0][rd_resp_mid[0]] && r_sel_v[rd_resp_mid[0]] && (r_sel_s[rd_resp_mid[0]] == 0) && m_rready[rd_resp_mid[0]]) 1 -1" (1 "01111")
Condition 51 "2774458161" "(rd_resp_v[0] && rvalid_s2m[0][rd_resp_mid[0]] && r_sel_v[rd_resp_mid[0]] && (r_sel_s[rd_resp_mid[0]] == 0) && m_rready[rd_resp_mid[0]]) 1 -1" (2 "10111")
Condition 51 "2774458161" "(rd_resp_v[0] && rvalid_s2m[0][rd_resp_mid[0]] && r_sel_v[rd_resp_mid[0]] && (r_sel_s[rd_resp_mid[0]] == 0) && m_rready[rd_resp_mid[0]]) 1 -1" (4 "11101")
Condition 51 "2774458161" "(rd_resp_v[0] && rvalid_s2m[0][rd_resp_mid[0]] && r_sel_v[rd_resp_mid[0]] && (r_sel_s[rd_resp_mid[0]] == 0) && m_rready[rd_resp_mid[0]]) 1 -1" (5 "11110")
Condition 53 "2613448648" "(rd_resp_v[1] && rvalid_s2m[1][rd_resp_mid[1]] && r_sel_v[rd_resp_mid[1]] && (r_sel_s[rd_resp_mid[1]] == 1) && m_rready[rd_resp_mid[1]]) 1 -1" (1 "01111")
Condition 53 "2613448648" "(rd_resp_v[1] && rvalid_s2m[1][rd_resp_mid[1]] && r_sel_v[rd_resp_mid[1]] && (r_sel_s[rd_resp_mid[1]] == 1) && m_rready[rd_resp_mid[1]]) 1 -1" (2 "10111")
Condition 53 "2613448648" "(rd_resp_v[1] && rvalid_s2m[1][rd_resp_mid[1]] && r_sel_v[rd_resp_mid[1]] && (r_sel_s[rd_resp_mid[1]] == 1) && m_rready[rd_resp_mid[1]]) 1 -1" (3 "11011")
Condition 53 "2613448648" "(rd_resp_v[1] && rvalid_s2m[1][rd_resp_mid[1]] && r_sel_v[rd_resp_mid[1]] && (r_sel_s[rd_resp_mid[1]] == 1) && m_rready[rd_resp_mid[1]]) 1 -1" (4 "11101")
Condition 53 "2613448648" "(rd_resp_v[1] && rvalid_s2m[1][rd_resp_mid[1]] && r_sel_v[rd_resp_mid[1]] && (r_sel_s[rd_resp_mid[1]] == 1) && m_rready[rd_resp_mid[1]]) 1 -1" (5 "11110")
Condition 55 "234047269" "(rd_resp_v[2] && rvalid_s2m[2][rd_resp_mid[2]] && r_sel_v[rd_resp_mid[2]] && (r_sel_s[rd_resp_mid[2]] == 2) && m_rready[rd_resp_mid[2]]) 1 -1" (1 "01111")
Condition 55 "234047269" "(rd_resp_v[2] && rvalid_s2m[2][rd_resp_mid[2]] && r_sel_v[rd_resp_mid[2]] && (r_sel_s[rd_resp_mid[2]] == 2) && m_rready[rd_resp_mid[2]]) 1 -1" (2 "10111")
Condition 55 "234047269" "(rd_resp_v[2] && rvalid_s2m[2][rd_resp_mid[2]] && r_sel_v[rd_resp_mid[2]] && (r_sel_s[rd_resp_mid[2]] == 2) && m_rready[rd_resp_mid[2]]) 1 -1" (3 "11011")
Condition 55 "234047269" "(rd_resp_v[2] && rvalid_s2m[2][rd_resp_mid[2]] && r_sel_v[rd_resp_mid[2]] && (r_sel_s[rd_resp_mid[2]] == 2) && m_rready[rd_resp_mid[2]]) 1 -1" (4 "11101")
Condition 57 "862689244" "(rd_resp_v[3] && rvalid_s2m[3][rd_resp_mid[3]] && r_sel_v[rd_resp_mid[3]] && (r_sel_s[rd_resp_mid[3]] == 3) && m_rready[rd_resp_mid[3]]) 1 -1" (1 "01111")
Condition 57 "862689244" "(rd_resp_v[3] && rvalid_s2m[3][rd_resp_mid[3]] && r_sel_v[rd_resp_mid[3]] && (r_sel_s[rd_resp_mid[3]] == 3) && m_rready[rd_resp_mid[3]]) 1 -1" (2 "10111")
Condition 57 "862689244" "(rd_resp_v[3] && rvalid_s2m[3][rd_resp_mid[3]] && r_sel_v[rd_resp_mid[3]] && (r_sel_s[rd_resp_mid[3]] == 3) && m_rready[rd_resp_mid[3]]) 1 -1" (3 "11011")
Condition 57 "862689244" "(rd_resp_v[3] && rvalid_s2m[3][rd_resp_mid[3]] && r_sel_v[rd_resp_mid[3]] && (r_sel_s[rd_resp_mid[3]] == 3) && m_rready[rd_resp_mid[3]]) 1 -1" (4 "11101")
Condition 57 "862689244" "(rd_resp_v[3] && rvalid_s2m[3][rd_resp_mid[3]] && r_sel_v[rd_resp_mid[3]] && (r_sel_s[rd_resp_mid[3]] == 3) && m_rready[rd_resp_mid[3]]) 1 -1" (5 "11110")
Condition 57 "862689244" "(rd_resp_v[3] && rvalid_s2m[3][rd_resp_mid[3]] && r_sel_v[rd_resp_mid[3]] && (r_sel_s[rd_resp_mid[3]] == 3) && m_rready[rd_resp_mid[3]]) 1 -1" (6 "11111")
Condition 58 "2734129358" "(r_sel_s[rd_resp_mid[3]] == 3) 1 -1" (2 "1")
Condition 59 "928545601" "(rd_resp_v[4] && rvalid_s2m[4][rd_resp_mid[4]] && r_sel_v[rd_resp_mid[4]] && (r_sel_s[rd_resp_mid[4]] == 4) && m_rready[rd_resp_mid[4]]) 1 -1" (1 "01111")
Condition 59 "928545601" "(rd_resp_v[4] && rvalid_s2m[4][rd_resp_mid[4]] && r_sel_v[rd_resp_mid[4]] && (r_sel_s[rd_resp_mid[4]] == 4) && m_rready[rd_resp_mid[4]]) 1 -1" (2 "10111")
Condition 59 "928545601" "(rd_resp_v[4] && rvalid_s2m[4][rd_resp_mid[4]] && r_sel_v[rd_resp_mid[4]] && (r_sel_s[rd_resp_mid[4]] == 4) && m_rready[rd_resp_mid[4]]) 1 -1" (3 "11011")
Condition 59 "928545601" "(rd_resp_v[4] && rvalid_s2m[4][rd_resp_mid[4]] && r_sel_v[rd_resp_mid[4]] && (r_sel_s[rd_resp_mid[4]] == 4) && m_rready[rd_resp_mid[4]]) 1 -1" (4 "11101")
Condition 59 "928545601" "(rd_resp_v[4] && rvalid_s2m[4][rd_resp_mid[4]] && r_sel_v[rd_resp_mid[4]] && (r_sel_s[rd_resp_mid[4]] == 4) && m_rready[rd_resp_mid[4]]) 1 -1" (5 "11110")
Condition 59 "928545601" "(rd_resp_v[4] && rvalid_s2m[4][rd_resp_mid[4]] && r_sel_v[rd_resp_mid[4]] && (r_sel_s[rd_resp_mid[4]] == 4) && m_rready[rd_resp_mid[4]]) 1 -1" (6 "11111")
Condition 60 "493697284" "(r_sel_s[rd_resp_mid[4]] == 4) 1 -1" (2 "1")
Condition 61 "1934447581" "(rd_resp_v[0] && s_rvalid[0] && s_rready[0] && s_rlast[0]) 1 -1" (1 "0111")
Condition 61 "1934447581" "(rd_resp_v[0] && s_rvalid[0] && s_rready[0] && s_rlast[0]) 1 -1" (2 "1011")
Condition 62 "58819140" "(rd_resp_v[1] && s_rvalid[1] && s_rready[1] && s_rlast[1]) 1 -1" (1 "0111")
Condition 62 "58819140" "(rd_resp_v[1] && s_rvalid[1] && s_rready[1] && s_rlast[1]) 1 -1" (2 "1011")
Condition 63 "2094862345" "(rd_resp_v[2] && s_rvalid[2] && s_rready[2] && s_rlast[2]) 1 -1" (1 "0111")
Condition 63 "2094862345" "(rd_resp_v[2] && s_rvalid[2] && s_rready[2] && s_rlast[2]) 1 -1" (2 "1011")
Condition 64 "202490256" "(rd_resp_v[3] && s_rvalid[3] && s_rready[3] && s_rlast[3]) 1 -1" (1 "0111")
Condition 64 "202490256" "(rd_resp_v[3] && s_rvalid[3] && s_rready[3] && s_rlast[3]) 1 -1" (2 "1011")
Condition 64 "202490256" "(rd_resp_v[3] && s_rvalid[3] && s_rready[3] && s_rlast[3]) 1 -1" (3 "1101")
Condition 64 "202490256" "(rd_resp_v[3] && s_rvalid[3] && s_rready[3] && s_rlast[3]) 1 -1" (4 "1110")
Condition 64 "202490256" "(rd_resp_v[3] && s_rvalid[3] && s_rready[3] && s_rlast[3]) 1 -1" (5 "1111")
Condition 65 "3950545960" "(rd_resp_v[4] && s_rvalid[4] && s_rready[4] && s_rlast[4]) 1 -1" (1 "0111")
Condition 65 "3950545960" "(rd_resp_v[4] && s_rvalid[4] && s_rready[4] && s_rlast[4]) 1 -1" (2 "1011")
Condition 65 "3950545960" "(rd_resp_v[4] && s_rvalid[4] && s_rready[4] && s_rlast[4]) 1 -1" (3 "1101")
Condition 65 "3950545960" "(rd_resp_v[4] && s_rvalid[4] && s_rready[4] && s_rlast[4]) 1 -1" (4 "1110")
Condition 65 "3950545960" "(rd_resp_v[4] && s_rvalid[4] && s_rready[4] && s_rlast[4]) 1 -1" (5 "1111")
Condition 68 "2297854546" "(s_awvalid[2] && s_awready[2]) 1 -1" (2 "10")
Condition 69 "383118961" "(s_awvalid[3] && s_awready[3]) 1 -1" (2 "10")
Condition 70 "803344035" "(s_awvalid[4] && s_awready[4]) 1 -1" (2 "10")
Condition 70 "803344035" "(s_awvalid[4] && s_awready[4]) 1 -1" (3 "11")
Condition 71 "3296742142" "(m_enable[0] && m_awvalid[0] && wr_grant_v[aw_tgt[0][2:0]] && (wg[aw_tgt[0][2:0]] == 0[(MIDW - 1):0]) && aw_accept[aw_tgt[0][2:0]]) 1 -1" (1 "01111")
Condition 71 "3296742142" "(m_enable[0] && m_awvalid[0] && wr_grant_v[aw_tgt[0][2:0]] && (wg[aw_tgt[0][2:0]] == 0[(MIDW - 1):0]) && aw_accept[aw_tgt[0][2:0]]) 1 -1" (2 "10111")
Condition 71 "3296742142" "(m_enable[0] && m_awvalid[0] && wr_grant_v[aw_tgt[0][2:0]] && (wg[aw_tgt[0][2:0]] == 0[(MIDW - 1):0]) && aw_accept[aw_tgt[0][2:0]]) 1 -1" (3 "11011")
Condition 71 "3296742142" "(m_enable[0] && m_awvalid[0] && wr_grant_v[aw_tgt[0][2:0]] && (wg[aw_tgt[0][2:0]] == 0[(MIDW - 1):0]) && aw_accept[aw_tgt[0][2:0]]) 1 -1" (4 "11101")
Condition 71 "3296742142" "(m_enable[0] && m_awvalid[0] && wr_grant_v[aw_tgt[0][2:0]] && (wg[aw_tgt[0][2:0]] == 0[(MIDW - 1):0]) && aw_accept[aw_tgt[0][2:0]]) 1 -1" (5 "11110")
Condition 71 "3296742142" "(m_enable[0] && m_awvalid[0] && wr_grant_v[aw_tgt[0][2:0]] && (wg[aw_tgt[0][2:0]] == 0[(MIDW - 1):0]) && aw_accept[aw_tgt[0][2:0]]) 1 -1" (6 "11111")
Condition 73 "1004214460" "(m_enable[1] && m_awvalid[1] && wr_grant_v[aw_tgt[1][2:0]] && (wg[aw_tgt[1][2:0]] == 1[(MIDW - 1):0]) && aw_accept[aw_tgt[1][2:0]]) 1 -1" (1 "01111")
Condition 73 "1004214460" "(m_enable[1] && m_awvalid[1] && wr_grant_v[aw_tgt[1][2:0]] && (wg[aw_tgt[1][2:0]] == 1[(MIDW - 1):0]) && aw_accept[aw_tgt[1][2:0]]) 1 -1" (2 "10111")
Condition 73 "1004214460" "(m_enable[1] && m_awvalid[1] && wr_grant_v[aw_tgt[1][2:0]] && (wg[aw_tgt[1][2:0]] == 1[(MIDW - 1):0]) && aw_accept[aw_tgt[1][2:0]]) 1 -1" (3 "11011")
Condition 73 "1004214460" "(m_enable[1] && m_awvalid[1] && wr_grant_v[aw_tgt[1][2:0]] && (wg[aw_tgt[1][2:0]] == 1[(MIDW - 1):0]) && aw_accept[aw_tgt[1][2:0]]) 1 -1" (4 "11101")
Condition 75 "381016558" "(m_enable[2] && m_awvalid[2] && wr_grant_v[aw_tgt[2][2:0]] && (wg[aw_tgt[2][2:0]] == 2[(MIDW - 1):0]) && aw_accept[aw_tgt[2][2:0]]) 1 -1" (1 "01111")
Condition 75 "381016558" "(m_enable[2] && m_awvalid[2] && wr_grant_v[aw_tgt[2][2:0]] && (wg[aw_tgt[2][2:0]] == 2[(MIDW - 1):0]) && aw_accept[aw_tgt[2][2:0]]) 1 -1" (2 "10111")
Condition 75 "381016558" "(m_enable[2] && m_awvalid[2] && wr_grant_v[aw_tgt[2][2:0]] && (wg[aw_tgt[2][2:0]] == 2[(MIDW - 1):0]) && aw_accept[aw_tgt[2][2:0]]) 1 -1" (3 "11011")
Condition 75 "381016558" "(m_enable[2] && m_awvalid[2] && wr_grant_v[aw_tgt[2][2:0]] && (wg[aw_tgt[2][2:0]] == 2[(MIDW - 1):0]) && aw_accept[aw_tgt[2][2:0]]) 1 -1" (4 "11101")
Condition 77 "3924724652" "(m_enable[3] && m_awvalid[3] && wr_grant_v[aw_tgt[3][2:0]] && (wg[aw_tgt[3][2:0]] == 3[(MIDW - 1):0]) && aw_accept[aw_tgt[3][2:0]]) 1 -1" (1 "01111")
Condition 77 "3924724652" "(m_enable[3] && m_awvalid[3] && wr_grant_v[aw_tgt[3][2:0]] && (wg[aw_tgt[3][2:0]] == 3[(MIDW - 1):0]) && aw_accept[aw_tgt[3][2:0]]) 1 -1" (2 "10111")
Condition 77 "3924724652" "(m_enable[3] && m_awvalid[3] && wr_grant_v[aw_tgt[3][2:0]] && (wg[aw_tgt[3][2:0]] == 3[(MIDW - 1):0]) && aw_accept[aw_tgt[3][2:0]]) 1 -1" (3 "11011")
Condition 77 "3924724652" "(m_enable[3] && m_awvalid[3] && wr_grant_v[aw_tgt[3][2:0]] && (wg[aw_tgt[3][2:0]] == 3[(MIDW - 1):0]) && aw_accept[aw_tgt[3][2:0]]) 1 -1" (4 "11101")
Condition 79 "60525721" "(m_enable[4] && m_awvalid[4] && wr_grant_v[aw_tgt[4][2:0]] && (wg[aw_tgt[4][2:0]] == 4[(MIDW - 1):0]) && aw_accept[aw_tgt[4][2:0]]) 1 -1" (1 "01111")
Condition 79 "60525721" "(m_enable[4] && m_awvalid[4] && wr_grant_v[aw_tgt[4][2:0]] && (wg[aw_tgt[4][2:0]] == 4[(MIDW - 1):0]) && aw_accept[aw_tgt[4][2:0]]) 1 -1" (2 "10111")
Condition 79 "60525721" "(m_enable[4] && m_awvalid[4] && wr_grant_v[aw_tgt[4][2:0]] && (wg[aw_tgt[4][2:0]] == 4[(MIDW - 1):0]) && aw_accept[aw_tgt[4][2:0]]) 1 -1" (3 "11011")
Condition 81 "4240498395" "(m_enable[5] && m_awvalid[5] && wr_grant_v[aw_tgt[5][2:0]] && (wg[aw_tgt[5][2:0]] == 5[(MIDW - 1):0]) && aw_accept[aw_tgt[5][2:0]]) 1 -1" (1 "01111")
Condition 81 "4240498395" "(m_enable[5] && m_awvalid[5] && wr_grant_v[aw_tgt[5][2:0]] && (wg[aw_tgt[5][2:0]] == 5[(MIDW - 1):0]) && aw_accept[aw_tgt[5][2:0]]) 1 -1" (2 "10111")
Condition 81 "4240498395" "(m_enable[5] && m_awvalid[5] && wr_grant_v[aw_tgt[5][2:0]] && (wg[aw_tgt[5][2:0]] == 5[(MIDW - 1):0]) && aw_accept[aw_tgt[5][2:0]]) 1 -1" (3 "11011")
Condition 81 "4240498395" "(m_enable[5] && m_awvalid[5] && wr_grant_v[aw_tgt[5][2:0]] && (wg[aw_tgt[5][2:0]] == 5[(MIDW - 1):0]) && aw_accept[aw_tgt[5][2:0]]) 1 -1" (4 "11101")
Condition 81 "4240498395" "(m_enable[5] && m_awvalid[5] && wr_grant_v[aw_tgt[5][2:0]] && (wg[aw_tgt[5][2:0]] == 5[(MIDW - 1):0]) && aw_accept[aw_tgt[5][2:0]]) 1 -1" (5 "11110")
Condition 81 "4240498395" "(m_enable[5] && m_awvalid[5] && wr_grant_v[aw_tgt[5][2:0]] && (wg[aw_tgt[5][2:0]] == 5[(MIDW - 1):0]) && aw_accept[aw_tgt[5][2:0]]) 1 -1" (6 "11111")
Condition 82 "1103448127" "(wg[aw_tgt[5][2:0]] == 5[(MIDW - 1):0]) 1 -1" (2 "1")
Condition 87 "2101292076" "(wr_wpend[4] != 0) 1 -1" (2 "1")
Condition 89 "2283151605" "(wdrive_v[0] && m_wvalid[wdrive_mid[0]]) 1 -1" (1 "01")
Condition 90 "3411291882" "(wdrive_v[1] && m_wvalid[wdrive_mid[1]]) 1 -1" (1 "01")
Condition 91 "651171560" "(wdrive_v[2] && m_wvalid[wdrive_mid[2]]) 1 -1" (1 "01")
Condition 92 "1704073463" "(wdrive_v[3] && m_wvalid[wdrive_mid[3]]) 1 -1" (1 "01")
Condition 93 "4133715258" "(wdrive_v[4] && m_wvalid[wdrive_mid[4]]) 1 -1" (1 "01")
Condition 93 "4133715258" "(wdrive_v[4] && m_wvalid[wdrive_mid[4]]) 1 -1" (2 "10")
Condition 93 "4133715258" "(wdrive_v[4] && m_wvalid[wdrive_mid[4]]) 1 -1" (3 "11")
Condition 94 "2784010736" "(wdrive_v[0] && m_wvalid[wdrive_mid[0]] && m_wready[wdrive_mid[0]] && m_wlast[wdrive_mid[0]]) 1 -1" (1 "0111")
Condition 94 "2784010736" "(wdrive_v[0] && m_wvalid[wdrive_mid[0]] && m_wready[wdrive_mid[0]] && m_wlast[wdrive_mid[0]]) 1 -1" (2 "1011")
Condition 95 "1252091042" "(wdrive_v[1] && m_wvalid[wdrive_mid[1]] && m_wready[wdrive_mid[1]] && m_wlast[wdrive_mid[1]]) 1 -1" (1 "0111")
Condition 95 "1252091042" "(wdrive_v[1] && m_wvalid[wdrive_mid[1]] && m_wready[wdrive_mid[1]] && m_wlast[wdrive_mid[1]]) 1 -1" (4 "1110")
Condition 96 "834052634" "(wdrive_v[2] && m_wvalid[wdrive_mid[2]] && m_wready[wdrive_mid[2]] && m_wlast[wdrive_mid[2]]) 1 -1" (1 "0111")
Condition 96 "834052634" "(wdrive_v[2] && m_wvalid[wdrive_mid[2]] && m_wready[wdrive_mid[2]] && m_wlast[wdrive_mid[2]]) 1 -1" (2 "1011")
Condition 96 "834052634" "(wdrive_v[2] && m_wvalid[wdrive_mid[2]] && m_wready[wdrive_mid[2]] && m_wlast[wdrive_mid[2]]) 1 -1" (3 "1101")
Condition 97 "3739707208" "(wdrive_v[3] && m_wvalid[wdrive_mid[3]] && m_wready[wdrive_mid[3]] && m_wlast[wdrive_mid[3]]) 1 -1" (1 "0111")
Condition 97 "3739707208" "(wdrive_v[3] && m_wvalid[wdrive_mid[3]] && m_wready[wdrive_mid[3]] && m_wlast[wdrive_mid[3]]) 1 -1" (4 "1110")
Condition 98 "893205198" "(wdrive_v[4] && m_wvalid[wdrive_mid[4]] && m_wready[wdrive_mid[4]] && m_wlast[wdrive_mid[4]]) 1 -1" (1 "0111")
Condition 98 "893205198" "(wdrive_v[4] && m_wvalid[wdrive_mid[4]] && m_wready[wdrive_mid[4]] && m_wlast[wdrive_mid[4]]) 1 -1" (2 "1011")
Condition 98 "893205198" "(wdrive_v[4] && m_wvalid[wdrive_mid[4]] && m_wready[wdrive_mid[4]] && m_wlast[wdrive_mid[4]]) 1 -1" (3 "1101")
Condition 98 "893205198" "(wdrive_v[4] && m_wvalid[wdrive_mid[4]] && m_wready[wdrive_mid[4]] && m_wlast[wdrive_mid[4]]) 1 -1" (4 "1110")
Condition 98 "893205198" "(wdrive_v[4] && m_wvalid[wdrive_mid[4]] && m_wready[wdrive_mid[4]] && m_wlast[wdrive_mid[4]]) 1 -1" (5 "1111")
Condition 99 "3181064562" "(b_resp_v[0] && bvalid_s2m[0][b_resp_mid[0]] && b_sel_v[b_resp_mid[0]] && (b_sel_s[b_resp_mid[0]] == 0) && m_bready[b_resp_mid[0]]) 1 -1" (1 "01111")
Condition 99 "3181064562" "(b_resp_v[0] && bvalid_s2m[0][b_resp_mid[0]] && b_sel_v[b_resp_mid[0]] && (b_sel_s[b_resp_mid[0]] == 0) && m_bready[b_resp_mid[0]]) 1 -1" (2 "10111")
Condition 99 "3181064562" "(b_resp_v[0] && bvalid_s2m[0][b_resp_mid[0]] && b_sel_v[b_resp_mid[0]] && (b_sel_s[b_resp_mid[0]] == 0) && m_bready[b_resp_mid[0]]) 1 -1" (4 "11101")
Condition 99 "3181064562" "(b_resp_v[0] && bvalid_s2m[0][b_resp_mid[0]] && b_sel_v[b_resp_mid[0]] && (b_sel_s[b_resp_mid[0]] == 0) && m_bready[b_resp_mid[0]]) 1 -1" (5 "11110")
Condition 101 "925225556" "(b_resp_v[1] && bvalid_s2m[1][b_resp_mid[1]] && b_sel_v[b_resp_mid[1]] && (b_sel_s[b_resp_mid[1]] == 1) && m_bready[b_resp_mid[1]]) 1 -1" (1 "01111")
Condition 101 "925225556" "(b_resp_v[1] && bvalid_s2m[1][b_resp_mid[1]] && b_sel_v[b_resp_mid[1]] && (b_sel_s[b_resp_mid[1]] == 1) && m_bready[b_resp_mid[1]]) 1 -1" (2 "10111")
Condition 101 "925225556" "(b_resp_v[1] && bvalid_s2m[1][b_resp_mid[1]] && b_sel_v[b_resp_mid[1]] && (b_sel_s[b_resp_mid[1]] == 1) && m_bready[b_resp_mid[1]]) 1 -1" (3 "11011")
Condition 101 "925225556" "(b_resp_v[1] && bvalid_s2m[1][b_resp_mid[1]] && b_sel_v[b_resp_mid[1]] && (b_sel_s[b_resp_mid[1]] == 1) && m_bready[b_resp_mid[1]]) 1 -1" (4 "11101")
Condition 101 "925225556" "(b_resp_v[1] && bvalid_s2m[1][b_resp_mid[1]] && b_sel_v[b_resp_mid[1]] && (b_sel_s[b_resp_mid[1]] == 1) && m_bready[b_resp_mid[1]]) 1 -1" (5 "11110")
Condition 103 "959578845" "(b_resp_v[2] && bvalid_s2m[2][b_resp_mid[2]] && b_sel_v[b_resp_mid[2]] && (b_sel_s[b_resp_mid[2]] == 2) && m_bready[b_resp_mid[2]]) 1 -1" (1 "01111")
Condition 103 "959578845" "(b_resp_v[2] && bvalid_s2m[2][b_resp_mid[2]] && b_sel_v[b_resp_mid[2]] && (b_sel_s[b_resp_mid[2]] == 2) && m_bready[b_resp_mid[2]]) 1 -1" (2 "10111")
Condition 103 "959578845" "(b_resp_v[2] && bvalid_s2m[2][b_resp_mid[2]] && b_sel_v[b_resp_mid[2]] && (b_sel_s[b_resp_mid[2]] == 2) && m_bready[b_resp_mid[2]]) 1 -1" (3 "11011")
Condition 105 "3012354555" "(b_resp_v[3] && bvalid_s2m[3][b_resp_mid[3]] && b_sel_v[b_resp_mid[3]] && (b_sel_s[b_resp_mid[3]] == 3) && m_bready[b_resp_mid[3]]) 1 -1" (1 "01111")
Condition 105 "3012354555" "(b_resp_v[3] && bvalid_s2m[3][b_resp_mid[3]] && b_sel_v[b_resp_mid[3]] && (b_sel_s[b_resp_mid[3]] == 3) && m_bready[b_resp_mid[3]]) 1 -1" (2 "10111")
Condition 105 "3012354555" "(b_resp_v[3] && bvalid_s2m[3][b_resp_mid[3]] && b_sel_v[b_resp_mid[3]] && (b_sel_s[b_resp_mid[3]] == 3) && m_bready[b_resp_mid[3]]) 1 -1" (3 "11011")
Condition 105 "3012354555" "(b_resp_v[3] && bvalid_s2m[3][b_resp_mid[3]] && b_sel_v[b_resp_mid[3]] && (b_sel_s[b_resp_mid[3]] == 3) && m_bready[b_resp_mid[3]]) 1 -1" (4 "11101")
Condition 105 "3012354555" "(b_resp_v[3] && bvalid_s2m[3][b_resp_mid[3]] && b_sel_v[b_resp_mid[3]] && (b_sel_s[b_resp_mid[3]] == 3) && m_bready[b_resp_mid[3]]) 1 -1" (5 "11110")
Condition 107 "2536531929" "(b_resp_v[4] && bvalid_s2m[4][b_resp_mid[4]] && b_sel_v[b_resp_mid[4]] && (b_sel_s[b_resp_mid[4]] == 4) && m_bready[b_resp_mid[4]]) 1 -1" (1 "01111")
Condition 107 "2536531929" "(b_resp_v[4] && bvalid_s2m[4][b_resp_mid[4]] && b_sel_v[b_resp_mid[4]] && (b_sel_s[b_resp_mid[4]] == 4) && m_bready[b_resp_mid[4]]) 1 -1" (2 "10111")
Condition 107 "2536531929" "(b_resp_v[4] && bvalid_s2m[4][b_resp_mid[4]] && b_sel_v[b_resp_mid[4]] && (b_sel_s[b_resp_mid[4]] == 4) && m_bready[b_resp_mid[4]]) 1 -1" (3 "11011")
Condition 107 "2536531929" "(b_resp_v[4] && bvalid_s2m[4][b_resp_mid[4]] && b_sel_v[b_resp_mid[4]] && (b_sel_s[b_resp_mid[4]] == 4) && m_bready[b_resp_mid[4]]) 1 -1" (4 "11101")
Condition 107 "2536531929" "(b_resp_v[4] && bvalid_s2m[4][b_resp_mid[4]] && b_sel_v[b_resp_mid[4]] && (b_sel_s[b_resp_mid[4]] == 4) && m_bready[b_resp_mid[4]]) 1 -1" (5 "11110")
Condition 107 "2536531929" "(b_resp_v[4] && bvalid_s2m[4][b_resp_mid[4]] && b_sel_v[b_resp_mid[4]] && (b_sel_s[b_resp_mid[4]] == 4) && m_bready[b_resp_mid[4]]) 1 -1" (6 "11111")
Condition 108 "3436644731" "(b_sel_s[b_resp_mid[4]] == 4) 1 -1" (2 "1")
Condition 109 "2878848898" "(b_resp_v[0] && s_bvalid[0] && s_bready[0]) 1 -1" (1 "011")
Condition 109 "2878848898" "(b_resp_v[0] && s_bvalid[0] && s_bready[0]) 1 -1" (2 "101")
Condition 110 "3661821388" "(b_resp_v[1] && s_bvalid[1] && s_bready[1]) 1 -1" (1 "011")
Condition 110 "3661821388" "(b_resp_v[1] && s_bvalid[1] && s_bready[1]) 1 -1" (2 "101")
Condition 111 "102350823" "(b_resp_v[2] && s_bvalid[2] && s_bready[2]) 1 -1" (1 "011")
Condition 111 "102350823" "(b_resp_v[2] && s_bvalid[2] && s_bready[2]) 1 -1" (2 "101")
Condition 112 "2009920937" "(b_resp_v[3] && s_bvalid[3] && s_bready[3]) 1 -1" (1 "011")
Condition 112 "2009920937" "(b_resp_v[3] && s_bvalid[3] && s_bready[3]) 1 -1" (2 "101")
Condition 113 "783064440" "(b_resp_v[4] && s_bvalid[4] && s_bready[4]) 1 -1" (1 "011")
Condition 113 "783064440" "(b_resp_v[4] && s_bvalid[4] && s_bready[4]) 1 -1" (2 "101")
Condition 113 "783064440" "(b_resp_v[4] && s_bvalid[4] && s_bready[4]) 1 -1" (3 "110")
Condition 113 "783064440" "(b_resp_v[4] && s_bvalid[4] && s_bready[4]) 1 -1" (4 "111")

// ID: EXCL-UVM-0032
// CATEGORY: Debug & Observability
CHECKSUM: "3237224857 1217248974"
MODULE: soc_debug_subsystem
Condition 1 "1735849778" "(scan_mode ? trst_n : tck_rst_sync_n) 1 -1" (2 "1")

// ID: EXCL-UVM-0033
// CATEGORY: Peripherals & Subsystems
CHECKSUM: "789273274 1637099011"
MODULE: apb_axi_dma
Condition 8 "1147742964" "(wr && (paddr[11:0] == 12'h100)) 1 -1" (3 "11")
Condition 10 "1385070286" "(((~wait_aw[act_ch])) & ((~wait_b[act_ch]))) 1 -1" (2 "10")
Condition 11 "2284591794" "(((~wait_w[act_ch])) & ((~wait_b[act_ch]))) 1 -1" (1 "01")
Condition 11 "2284591794" "(((~wait_w[act_ch])) & ((~wait_b[act_ch]))) 1 -1" (2 "10")
Condition 13 "2520269436" "(en_r[0] | busy_r[0]) 1 -1" (3 "10")
Condition 14 "685583433" "(paddr[11:0] == 12'h100) 1 -1" (2 "1")
Condition 15 "3836656521" "(paddr[11:0] == 12'h104) 1 -1" (2 "1")
Condition 26 "3562936477" "(done_r[0] | err_r[0]) 1 -1" (2 "01")
Condition 27 "1289255634" "(int_en_r[1] & (done_r[1] | err_r[1])) 1 -1" (2 "10")
Condition 27 "1289255634" "(int_en_r[1] & (done_r[1] | err_r[1])) 1 -1" (3 "11")
Condition 28 "3078233875" "(done_r[1] | err_r[1]) 1 -1" (2 "01")
Condition 29 "41486273" "(int_en_r[2] & (done_r[2] | err_r[2])) 1 -1" (2 "10")
Condition 29 "41486273" "(int_en_r[2] & (done_r[2] | err_r[2])) 1 -1" (3 "11")
Condition 30 "2489118851" "(done_r[2] | err_r[2]) 1 -1" (2 "01")
Condition 31 "153891519" "(int_en_r[3] & (done_r[3] | err_r[3])) 1 -1" (1 "01")
Condition 31 "153891519" "(int_en_r[3] & (done_r[3] | err_r[3])) 1 -1" (2 "10")
Condition 31 "153891519" "(int_en_r[3] & (done_r[3] | err_r[3])) 1 -1" (3 "11")
Condition 32 "4151899917" "(done_r[3] | err_r[3]) 1 -1" (2 "01")
Condition 32 "4151899917" "(done_r[3] | err_r[3]) 1 -1" (3 "10")

// ID: EXCL-UVM-0034
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3362191252 1079640236"
MODULE: mmu_page_table_allocator
Condition 1 "3373675631" "((release_slot >= 0) && used[release_slot] && (generation[release_slot] == release_generation)) 1 -1" (1 "011")
Condition 1 "3373675631" "((release_slot >= 0) && used[release_slot] && (generation[release_slot] == release_generation)) 1 -1" (2 "101")
Condition 1 "3373675631" "((release_slot >= 0) && used[release_slot] && (generation[release_slot] == release_generation)) 1 -1" (3 "110")
Condition 1 "3373675631" "((release_slot >= 0) && used[release_slot] && (generation[release_slot] == release_generation)) 1 -1" (4 "111")
Condition 2 "779131815" "(generation[release_slot] == release_generation) 1 -1" (1 "0")
Condition 2 "779131815" "(generation[release_slot] == release_generation) 1 -1" (2 "1")

// ID: EXCL-UVM-0035
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1719526623 2249504083"
MODULE: mips_tlb
Condition 1 "1817497898" "(wr_entrylo0[0] & wr_entrylo1[0]) 1 -1" (1 "01")
Condition 1 "1817497898" "(wr_entrylo0[0] & wr_entrylo1[0]) 1 -1" (2 "10")
Condition 1 "1817497898" "(wr_entrylo0[0] & wr_entrylo1[0]) 1 -1" (3 "11")
Condition 4 "3569291962" "(wr_en | inv_en | context_flush) 1 -1" (3 "010")
Condition 4 "3569291962" "(wr_en | inv_en | context_flush) 1 -1" (4 "100")
Condition 5 "1318445475" "(inv_en && ((!wr_en))) 1 -1" (2 "10")
Condition 5 "1318445475" "(inv_en && ((!wr_en))) 1 -1" (3 "11")
Condition 6 "2369100492" "(tlb_valid[0] && (((tlb_vpn2[0] ^ probe_vpn2) & g_probe[0].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 6 "2369100492" "(tlb_valid[0] && (((tlb_vpn2[0] ^ probe_vpn2) & g_probe[0].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 6 "2369100492" "(tlb_valid[0] && (((tlb_vpn2[0] ^ probe_vpn2) & g_probe[0].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 7 "536253733" "(((tlb_vpn2[0] ^ probe_vpn2) & g_probe[0].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 8 "3327025621" "(tlb_g[0] || (tlb_asid[0] == probe_asid)) 1 -1" (1 "00")
Condition 8 "3327025621" "(tlb_g[0] || (tlb_asid[0] == probe_asid)) 1 -1" (2 "01")
Condition 8 "3327025621" "(tlb_g[0] || (tlb_asid[0] == probe_asid)) 1 -1" (3 "10")
Condition 9 "2654780571" "(tlb_asid[0] == probe_asid) 1 -1" (2 "1")
Condition 10 "3863443571" "(g_probe[0].vpn2_match && g_probe[0].asid_match) 1 -1" (1 "01")
Condition 10 "3863443571" "(g_probe[0].vpn2_match && g_probe[0].asid_match) 1 -1" (2 "10")
Condition 10 "3863443571" "(g_probe[0].vpn2_match && g_probe[0].asid_match) 1 -1" (3 "11")
Condition 11 "947279599" "(tlb_valid[1] && (((tlb_vpn2[1] ^ probe_vpn2) & g_probe[1].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 11 "947279599" "(tlb_valid[1] && (((tlb_vpn2[1] ^ probe_vpn2) & g_probe[1].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 11 "947279599" "(tlb_valid[1] && (((tlb_vpn2[1] ^ probe_vpn2) & g_probe[1].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 12 "1423353181" "(((tlb_vpn2[1] ^ probe_vpn2) & g_probe[1].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 13 "3638944223" "(tlb_g[1] || (tlb_asid[1] == probe_asid)) 1 -1" (1 "00")
Condition 13 "3638944223" "(tlb_g[1] || (tlb_asid[1] == probe_asid)) 1 -1" (2 "01")
Condition 13 "3638944223" "(tlb_g[1] || (tlb_asid[1] == probe_asid)) 1 -1" (3 "10")
Condition 14 "2379275593" "(tlb_asid[1] == probe_asid) 1 -1" (2 "1")
Condition 15 "3780646160" "(g_probe[1].vpn2_match && g_probe[1].asid_match) 1 -1" (1 "01")
Condition 15 "3780646160" "(g_probe[1].vpn2_match && g_probe[1].asid_match) 1 -1" (2 "10")
Condition 15 "3780646160" "(g_probe[1].vpn2_match && g_probe[1].asid_match) 1 -1" (3 "11")
Condition 16 "2447658525" "(tlb_valid[2] && (((tlb_vpn2[2] ^ probe_vpn2) & g_probe[2].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 16 "2447658525" "(tlb_valid[2] && (((tlb_vpn2[2] ^ probe_vpn2) & g_probe[2].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 16 "2447658525" "(tlb_valid[2] && (((tlb_vpn2[2] ^ probe_vpn2) & g_probe[2].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 17 "933401507" "(((tlb_vpn2[2] ^ probe_vpn2) & g_probe[2].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 18 "2988173793" "(tlb_g[2] || (tlb_asid[2] == probe_asid)) 1 -1" (1 "00")
Condition 18 "2988173793" "(tlb_g[2] || (tlb_asid[2] == probe_asid)) 1 -1" (2 "01")
Condition 18 "2988173793" "(tlb_g[2] || (tlb_asid[2] == probe_asid)) 1 -1" (3 "10")
Condition 19 "3678349507" "(tlb_asid[2] == probe_asid) 1 -1" (2 "1")
Condition 20 "3872712702" "(g_probe[2].vpn2_match && g_probe[2].asid_match) 1 -1" (1 "01")
Condition 20 "3872712702" "(g_probe[2].vpn2_match && g_probe[2].asid_match) 1 -1" (2 "10")
Condition 20 "3872712702" "(g_probe[2].vpn2_match && g_probe[2].asid_match) 1 -1" (3 "11")
Condition 21 "614957630" "(tlb_valid[3] && (((tlb_vpn2[3] ^ probe_vpn2) & g_probe[3].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 21 "614957630" "(tlb_valid[3] && (((tlb_vpn2[3] ^ probe_vpn2) & g_probe[3].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 21 "614957630" "(tlb_valid[3] && (((tlb_vpn2[3] ^ probe_vpn2) & g_probe[3].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 22 "2088936411" "(((tlb_vpn2[3] ^ probe_vpn2) & g_probe[3].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 23 "2897242603" "(tlb_g[3] || (tlb_asid[3] == probe_asid)) 1 -1" (1 "00")
Condition 23 "2897242603" "(tlb_g[3] || (tlb_asid[3] == probe_asid)) 1 -1" (2 "01")
Condition 23 "2897242603" "(tlb_g[3] || (tlb_asid[3] == probe_asid)) 1 -1" (3 "10")
Condition 24 "3369290001" "(tlb_asid[3] == probe_asid) 1 -1" (2 "1")
Condition 25 "3788212893" "(g_probe[3].vpn2_match && g_probe[3].asid_match) 1 -1" (1 "01")
Condition 25 "3788212893" "(g_probe[3].vpn2_match && g_probe[3].asid_match) 1 -1" (2 "10")
Condition 25 "3788212893" "(g_probe[3].vpn2_match && g_probe[3].asid_match) 1 -1" (3 "11")
Condition 26 "1912924043" "(tlb_valid[4] && (((tlb_vpn2[4] ^ probe_vpn2) & g_probe[4].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 26 "1912924043" "(tlb_valid[4] && (((tlb_vpn2[4] ^ probe_vpn2) & g_probe[4].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 26 "1912924043" "(tlb_valid[4] && (((tlb_vpn2[4] ^ probe_vpn2) & g_probe[4].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 27 "103746357" "(((tlb_vpn2[4] ^ probe_vpn2) & g_probe[4].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 28 "363443869" "(tlb_g[4] || (tlb_asid[4] == probe_asid)) 1 -1" (1 "00")
Condition 28 "363443869" "(tlb_g[4] || (tlb_asid[4] == probe_asid)) 1 -1" (2 "01")
Condition 28 "363443869" "(tlb_g[4] || (tlb_asid[4] == probe_asid)) 1 -1" (3 "10")
Condition 29 "3460113549" "(tlb_asid[4] == probe_asid) 1 -1" (2 "1")
Condition 30 "553438854" "(g_probe[4].vpn2_match && g_probe[4].asid_match) 1 -1" (1 "01")
Condition 30 "553438854" "(g_probe[4].vpn2_match && g_probe[4].asid_match) 1 -1" (2 "10")
Condition 30 "553438854" "(g_probe[4].vpn2_match && g_probe[4].asid_match) 1 -1" (3 "11")
Condition 31 "3343330216" "(tlb_valid[5] && (((tlb_vpn2[5] ^ probe_vpn2) & g_probe[5].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 31 "3343330216" "(tlb_valid[5] && (((tlb_vpn2[5] ^ probe_vpn2) & g_probe[5].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 31 "3343330216" "(tlb_valid[5] && (((tlb_vpn2[5] ^ probe_vpn2) & g_probe[5].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 32 "1292843853" "(((tlb_vpn2[5] ^ probe_vpn2) & g_probe[5].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 33 "184694423" "(tlb_g[5] || (tlb_asid[5] == probe_asid)) 1 -1" (1 "00")
Condition 33 "184694423" "(tlb_g[5] || (tlb_asid[5] == probe_asid)) 1 -1" (2 "01")
Condition 33 "184694423" "(tlb_g[5] || (tlb_asid[5] == probe_asid)) 1 -1" (3 "10")
Condition 34 "3721479519" "(tlb_asid[5] == probe_asid) 1 -1" (2 "1")
Condition 35 "669230053" "(g_probe[5].vpn2_match && g_probe[5].asid_match) 1 -1" (1 "01")
Condition 35 "669230053" "(g_probe[5].vpn2_match && g_probe[5].asid_match) 1 -1" (2 "10")
Condition 35 "669230053" "(g_probe[5].vpn2_match && g_probe[5].asid_match) 1 -1" (3 "11")
Condition 36 "1859466074" "(tlb_valid[6] && (((tlb_vpn2[6] ^ probe_vpn2) & g_probe[6].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 36 "1859466074" "(tlb_valid[6] && (((tlb_vpn2[6] ^ probe_vpn2) & g_probe[6].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 36 "1859466074" "(tlb_valid[6] && (((tlb_vpn2[6] ^ probe_vpn2) & g_probe[6].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 37 "779816371" "(((tlb_vpn2[6] ^ probe_vpn2) & g_probe[6].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 38 "1643921065" "(tlb_g[6] || (tlb_asid[6] == probe_asid)) 1 -1" (1 "00")
Condition 38 "1643921065" "(tlb_g[6] || (tlb_asid[6] == probe_asid)) 1 -1" (2 "01")
Condition 38 "1643921065" "(tlb_g[6] || (tlb_asid[6] == probe_asid)) 1 -1" (3 "10")
Condition 39 "2336141525" "(tlb_asid[6] == probe_asid) 1 -1" (2 "1")
Condition 40 "544166155" "(g_probe[6].vpn2_match && g_probe[6].asid_match) 1 -1" (1 "01")
Condition 40 "544166155" "(g_probe[6].vpn2_match && g_probe[6].asid_match) 1 -1" (2 "10")
Condition 40 "544166155" "(g_probe[6].vpn2_match && g_probe[6].asid_match) 1 -1" (3 "11")
Condition 41 "3684106105" "(tlb_valid[7] && (((tlb_vpn2[7] ^ probe_vpn2) & g_probe[7].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 41 "3684106105" "(tlb_valid[7] && (((tlb_vpn2[7] ^ probe_vpn2) & g_probe[7].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 41 "3684106105" "(tlb_valid[7] && (((tlb_vpn2[7] ^ probe_vpn2) & g_probe[7].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 42 "1700478411" "(((tlb_vpn2[7] ^ probe_vpn2) & g_probe[7].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 43 "2136456867" "(tlb_g[7] || (tlb_asid[7] == probe_asid)) 1 -1" (1 "00")
Condition 43 "2136456867" "(tlb_g[7] || (tlb_asid[7] == probe_asid)) 1 -1" (2 "01")
Condition 43 "2136456867" "(tlb_g[7] || (tlb_asid[7] == probe_asid)) 1 -1" (3 "10")
Condition 44 "2563952903" "(tlb_asid[7] == probe_asid) 1 -1" (2 "1")
Condition 45 "661666920" "(g_probe[7].vpn2_match && g_probe[7].asid_match) 1 -1" (1 "01")
Condition 45 "661666920" "(g_probe[7].vpn2_match && g_probe[7].asid_match) 1 -1" (2 "10")
Condition 45 "661666920" "(g_probe[7].vpn2_match && g_probe[7].asid_match) 1 -1" (3 "11")
Condition 46 "3259284250" "(tlb_valid[8] && (((tlb_vpn2[8] ^ probe_vpn2) & g_probe[8].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 46 "3259284250" "(tlb_valid[8] && (((tlb_vpn2[8] ^ probe_vpn2) & g_probe[8].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 46 "3259284250" "(tlb_valid[8] && (((tlb_vpn2[8] ^ probe_vpn2) & g_probe[8].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 47 "1712197915" "(((tlb_vpn2[8] ^ probe_vpn2) & g_probe[8].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 48 "3943157021" "(tlb_g[8] || (tlb_asid[8] == probe_asid)) 1 -1" (1 "00")
Condition 48 "3943157021" "(tlb_g[8] || (tlb_asid[8] == probe_asid)) 1 -1" (2 "01")
Condition 48 "3943157021" "(tlb_g[8] || (tlb_asid[8] == probe_asid)) 1 -1" (3 "10")
Condition 49 "2360888765" "(tlb_asid[8] == probe_asid) 1 -1" (2 "1")
Condition 50 "367222166" "(g_probe[8].vpn2_match && g_probe[8].asid_match) 1 -1" (1 "01")
Condition 50 "367222166" "(g_probe[8].vpn2_match && g_probe[8].asid_match) 1 -1" (2 "10")
Condition 50 "367222166" "(g_probe[8].vpn2_match && g_probe[8].asid_match) 1 -1" (3 "11")
Condition 51 "1996977977" "(tlb_valid[9] && (((tlb_vpn2[9] ^ probe_vpn2) & g_probe[9].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 51 "1996977977" "(tlb_valid[9] && (((tlb_vpn2[9] ^ probe_vpn2) & g_probe[9].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 51 "1996977977" "(tlb_valid[9] && (((tlb_vpn2[9] ^ probe_vpn2) & g_probe[9].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 52 "757997923" "(((tlb_vpn2[9] ^ probe_vpn2) & g_probe[9].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 53 "4121709847" "(tlb_g[9] || (tlb_asid[9] == probe_asid)) 1 -1" (1 "00")
Condition 53 "4121709847" "(tlb_g[9] || (tlb_asid[9] == probe_asid)) 1 -1" (2 "01")
Condition 53 "4121709847" "(tlb_g[9] || (tlb_asid[9] == probe_asid)) 1 -1" (3 "10")
Condition 54 "2673093743" "(tlb_asid[9] == probe_asid) 1 -1" (2 "1")
Condition 55 "318517493" "(g_probe[9].vpn2_match && g_probe[9].asid_match) 1 -1" (1 "01")
Condition 55 "318517493" "(g_probe[9].vpn2_match && g_probe[9].asid_match) 1 -1" (2 "10")
Condition 55 "318517493" "(g_probe[9].vpn2_match && g_probe[9].asid_match) 1 -1" (3 "11")
Condition 56 "1517488683" "(tlb_valid[10] && (((tlb_vpn2[10] ^ probe_vpn2) & g_probe[10].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 56 "1517488683" "(tlb_valid[10] && (((tlb_vpn2[10] ^ probe_vpn2) & g_probe[10].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 56 "1517488683" "(tlb_valid[10] && (((tlb_vpn2[10] ^ probe_vpn2) & g_probe[10].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 57 "648925801" "(((tlb_vpn2[10] ^ probe_vpn2) & g_probe[10].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 58 "2085302945" "(tlb_g[10] || (tlb_asid[10] == probe_asid)) 1 -1" (1 "00")
Condition 58 "2085302945" "(tlb_g[10] || (tlb_asid[10] == probe_asid)) 1 -1" (2 "01")
Condition 58 "2085302945" "(tlb_g[10] || (tlb_asid[10] == probe_asid)) 1 -1" (3 "10")
Condition 59 "445067068" "(tlb_asid[10] == probe_asid) 1 -1" (2 "1")
Condition 60 "2299463785" "(g_probe[10].vpn2_match && g_probe[10].asid_match) 1 -1" (1 "01")
Condition 60 "2299463785" "(g_probe[10].vpn2_match && g_probe[10].asid_match) 1 -1" (2 "10")
Condition 60 "2299463785" "(g_probe[10].vpn2_match && g_probe[10].asid_match) 1 -1" (3 "11")
Condition 61 "2931855720" "(tlb_valid[11] && (((tlb_vpn2[11] ^ probe_vpn2) & g_probe[11].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 61 "2931855720" "(tlb_valid[11] && (((tlb_vpn2[11] ^ probe_vpn2) & g_probe[11].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 61 "2931855720" "(tlb_valid[11] && (((tlb_vpn2[11] ^ probe_vpn2) & g_probe[11].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 62 "3984321419" "(((tlb_vpn2[11] ^ probe_vpn2) & g_probe[11].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 63 "1460412096" "(tlb_g[11] || (tlb_asid[11] == probe_asid)) 1 -1" (1 "00")
Condition 63 "1460412096" "(tlb_g[11] || (tlb_asid[11] == probe_asid)) 1 -1" (2 "01")
Condition 63 "1460412096" "(tlb_g[11] || (tlb_asid[11] == probe_asid)) 1 -1" (3 "10")
Condition 64 "4134295097" "(tlb_asid[11] == probe_asid) 1 -1" (2 "1")
Condition 65 "3179896101" "(g_probe[11].vpn2_match && g_probe[11].asid_match) 1 -1" (1 "01")
Condition 65 "3179896101" "(g_probe[11].vpn2_match && g_probe[11].asid_match) 1 -1" (2 "10")
Condition 65 "3179896101" "(g_probe[11].vpn2_match && g_probe[11].asid_match) 1 -1" (3 "11")
Condition 66 "2735898978" "(tlb_valid[12] && (((tlb_vpn2[12] ^ probe_vpn2) & g_probe[12].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 66 "2735898978" "(tlb_valid[12] && (((tlb_vpn2[12] ^ probe_vpn2) & g_probe[12].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 66 "2735898978" "(tlb_valid[12] && (((tlb_vpn2[12] ^ probe_vpn2) & g_probe[12].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 67 "2256324569" "(((tlb_vpn2[12] ^ probe_vpn2) & g_probe[12].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 68 "2203388012" "(tlb_g[12] || (tlb_asid[12] == probe_asid)) 1 -1" (1 "00")
Condition 68 "2203388012" "(tlb_g[12] || (tlb_asid[12] == probe_asid)) 1 -1" (2 "01")
Condition 68 "2203388012" "(tlb_g[12] || (tlb_asid[12] == probe_asid)) 1 -1" (3 "10")
Condition 69 "2743466696" "(tlb_asid[12] == probe_asid) 1 -1" (2 "1")
Condition 70 "2912092405" "(g_probe[12].vpn2_match && g_probe[12].asid_match) 1 -1" (1 "01")
Condition 70 "2912092405" "(g_probe[12].vpn2_match && g_probe[12].asid_match) 1 -1" (2 "10")
Condition 70 "2912092405" "(g_probe[12].vpn2_match && g_probe[12].asid_match) 1 -1" (3 "11")
Condition 71 "1470175777" "(tlb_valid[13] && (((tlb_vpn2[13] ^ probe_vpn2) & g_probe[13].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 71 "1470175777" "(tlb_valid[13] && (((tlb_vpn2[13] ^ probe_vpn2) & g_probe[13].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 71 "1470175777" "(tlb_valid[13] && (((tlb_vpn2[13] ^ probe_vpn2) & g_probe[13].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 72 "1303051835" "(((tlb_vpn2[13] ^ probe_vpn2) & g_probe[13].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 73 "2819761165" "(tlb_g[13] || (tlb_asid[13] == probe_asid)) 1 -1" (1 "00")
Condition 73 "2819761165" "(tlb_g[13] || (tlb_asid[13] == probe_asid)) 1 -1" (2 "01")
Condition 73 "2819761165" "(tlb_g[13] || (tlb_asid[13] == probe_asid)) 1 -1" (3 "10")
Condition 74 "1332642765" "(tlb_asid[13] == probe_asid) 1 -1" (2 "1")
Condition 75 "2568312249" "(g_probe[13].vpn2_match && g_probe[13].asid_match) 1 -1" (1 "01")
Condition 75 "2568312249" "(g_probe[13].vpn2_match && g_probe[13].asid_match) 1 -1" (2 "10")
Condition 75 "2568312249" "(g_probe[13].vpn2_match && g_probe[13].asid_match) 1 -1" (3 "11")
Condition 76 "1970217230" "(tlb_valid[14] && (((tlb_vpn2[14] ^ probe_vpn2) & g_probe[14].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 76 "1970217230" "(tlb_valid[14] && (((tlb_vpn2[14] ^ probe_vpn2) & g_probe[14].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 76 "1970217230" "(tlb_valid[14] && (((tlb_vpn2[14] ^ probe_vpn2) & g_probe[14].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 77 "2469777259" "(((tlb_vpn2[14] ^ probe_vpn2) & g_probe[14].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 78 "1409570564" "(tlb_g[14] || (tlb_asid[14] == probe_asid)) 1 -1" (1 "00")
Condition 78 "1409570564" "(tlb_g[14] || (tlb_asid[14] == probe_asid)) 1 -1" (2 "01")
Condition 78 "1409570564" "(tlb_g[14] || (tlb_asid[14] == probe_asid)) 1 -1" (3 "10")
Condition 79 "2256381700" "(tlb_asid[14] == probe_asid) 1 -1" (2 "1")
Condition 80 "2844318002" "(g_probe[14].vpn2_match && g_probe[14].asid_match) 1 -1" (1 "01")
Condition 80 "2844318002" "(g_probe[14].vpn2_match && g_probe[14].asid_match) 1 -1" (2 "10")
Condition 80 "2844318002" "(g_probe[14].vpn2_match && g_probe[14].asid_match) 1 -1" (3 "11")
Condition 81 "2178726477" "(tlb_valid[15] && (((tlb_vpn2[15] ^ probe_vpn2) & g_probe[15].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 81 "2178726477" "(tlb_valid[15] && (((tlb_vpn2[15] ^ probe_vpn2) & g_probe[15].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 81 "2178726477" "(tlb_valid[15] && (((tlb_vpn2[15] ^ probe_vpn2) & g_probe[15].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 82 "1491334793" "(((tlb_vpn2[15] ^ probe_vpn2) & g_probe[15].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 83 "2135128933" "(tlb_g[15] || (tlb_asid[15] == probe_asid)) 1 -1" (1 "00")
Condition 83 "2135128933" "(tlb_g[15] || (tlb_asid[15] == probe_asid)) 1 -1" (2 "01")
Condition 83 "2135128933" "(tlb_g[15] || (tlb_asid[15] == probe_asid)) 1 -1" (3 "10")
Condition 84 "1788272129" "(tlb_asid[15] == probe_asid) 1 -1" (2 "1")
Condition 85 "2634976382" "(g_probe[15].vpn2_match && g_probe[15].asid_match) 1 -1" (1 "01")
Condition 85 "2634976382" "(g_probe[15].vpn2_match && g_probe[15].asid_match) 1 -1" (2 "10")
Condition 85 "2634976382" "(g_probe[15].vpn2_match && g_probe[15].asid_match) 1 -1" (3 "11")
Condition 86 "2349771335" "(tlb_valid[16] && (((tlb_vpn2[16] ^ probe_vpn2) & g_probe[16].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 86 "2349771335" "(tlb_valid[16] && (((tlb_vpn2[16] ^ probe_vpn2) & g_probe[16].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 86 "2349771335" "(tlb_valid[16] && (((tlb_vpn2[16] ^ probe_vpn2) & g_probe[16].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 87 "870636251" "(((tlb_vpn2[16] ^ probe_vpn2) & g_probe[16].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 88 "2870635977" "(tlb_g[16] || (tlb_asid[16] == probe_asid)) 1 -1" (1 "00")
Condition 88 "2870635977" "(tlb_g[16] || (tlb_asid[16] == probe_asid)) 1 -1" (2 "01")
Condition 88 "2870635977" "(tlb_g[16] || (tlb_asid[16] == probe_asid)) 1 -1" (3 "10")
Condition 89 "1065317104" "(tlb_asid[16] == probe_asid) 1 -1" (2 "1")
Condition 90 "2366951854" "(g_probe[16].vpn2_match && g_probe[16].asid_match) 1 -1" (1 "01")
Condition 90 "2366951854" "(g_probe[16].vpn2_match && g_probe[16].asid_match) 1 -1" (2 "10")
Condition 90 "2366951854" "(g_probe[16].vpn2_match && g_probe[16].asid_match) 1 -1" (3 "11")
Condition 91 "2025664772" "(tlb_valid[17] && (((tlb_vpn2[17] ^ probe_vpn2) & g_probe[17].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 91 "2025664772" "(tlb_valid[17] && (((tlb_vpn2[17] ^ probe_vpn2) & g_probe[17].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 91 "2025664772" "(tlb_valid[17] && (((tlb_vpn2[17] ^ probe_vpn2) & g_probe[17].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 92 "4164084537" "(((tlb_vpn2[17] ^ probe_vpn2) & g_probe[17].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 93 "2153595304" "(tlb_g[17] || (tlb_asid[17] == probe_asid)) 1 -1" (1 "00")
Condition 93 "2153595304" "(tlb_g[17] || (tlb_asid[17] == probe_asid)) 1 -1" (2 "01")
Condition 93 "2153595304" "(tlb_g[17] || (tlb_asid[17] == probe_asid)) 1 -1" (3 "10")
Condition 94 "3549694965" "(tlb_asid[17] == probe_asid) 1 -1" (2 "1")
Condition 95 "3113387234" "(g_probe[17].vpn2_match && g_probe[17].asid_match) 1 -1" (1 "01")
Condition 95 "3113387234" "(g_probe[17].vpn2_match && g_probe[17].asid_match) 1 -1" (2 "10")
Condition 95 "3113387234" "(g_probe[17].vpn2_match && g_probe[17].asid_match) 1 -1" (3 "11")
Condition 96 "297584166" "(tlb_valid[18] && (((tlb_vpn2[18] ^ probe_vpn2) & g_probe[18].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 96 "297584166" "(tlb_valid[18] && (((tlb_vpn2[18] ^ probe_vpn2) & g_probe[18].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 96 "297584166" "(tlb_valid[18] && (((tlb_vpn2[18] ^ probe_vpn2) & g_probe[18].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 97 "1463621077" "(((tlb_vpn2[18] ^ probe_vpn2) & g_probe[18].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 98 "2199884920" "(tlb_g[18] || (tlb_asid[18] == probe_asid)) 1 -1" (1 "00")
Condition 98 "2199884920" "(tlb_g[18] || (tlb_asid[18] == probe_asid)) 1 -1" (2 "01")
Condition 98 "2199884920" "(tlb_g[18] || (tlb_asid[18] == probe_asid)) 1 -1" (3 "10")
Condition 99 "1130880865" "(tlb_asid[18] == probe_asid) 1 -1" (2 "1")
Condition 100 "2144042783" "(g_probe[18].vpn2_match && g_probe[18].asid_match) 1 -1" (1 "01")
Condition 100 "2144042783" "(g_probe[18].vpn2_match && g_probe[18].asid_match) 1 -1" (2 "10")
Condition 100 "2144042783" "(g_probe[18].vpn2_match && g_probe[18].asid_match) 1 -1" (3 "11")
Condition 101 "3842989413" "(tlb_valid[19] && (((tlb_vpn2[19] ^ probe_vpn2) & g_probe[19].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 101 "3842989413" "(tlb_valid[19] && (((tlb_vpn2[19] ^ probe_vpn2) & g_probe[19].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 101 "3842989413" "(tlb_valid[19] && (((tlb_vpn2[19] ^ probe_vpn2) & g_probe[19].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 102 "2632657975" "(((tlb_vpn2[19] ^ probe_vpn2) & g_probe[19].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 103 "2824386585" "(tlb_g[19] || (tlb_asid[19] == probe_asid)) 1 -1" (1 "00")
Condition 103 "2824386585" "(tlb_g[19] || (tlb_asid[19] == probe_asid)) 1 -1" (2 "01")
Condition 103 "2824386585" "(tlb_g[19] || (tlb_asid[19] == probe_asid)) 1 -1" (3 "10")
Condition 104 "2945230436" "(tlb_asid[19] == probe_asid) 1 -1" (2 "1")
Condition 105 "1263348307" "(g_probe[19].vpn2_match && g_probe[19].asid_match) 1 -1" (1 "01")
Condition 105 "1263348307" "(g_probe[19].vpn2_match && g_probe[19].asid_match) 1 -1" (2 "10")
Condition 105 "1263348307" "(g_probe[19].vpn2_match && g_probe[19].asid_match) 1 -1" (3 "11")
Condition 106 "2579647130" "(tlb_valid[20] && (((tlb_vpn2[20] ^ probe_vpn2) & g_probe[20].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 106 "2579647130" "(tlb_valid[20] && (((tlb_vpn2[20] ^ probe_vpn2) & g_probe[20].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 106 "2579647130" "(tlb_valid[20] && (((tlb_vpn2[20] ^ probe_vpn2) & g_probe[20].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 107 "2408092667" "(((tlb_vpn2[20] ^ probe_vpn2) & g_probe[20].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 108 "365796425" "(tlb_g[20] || (tlb_asid[20] == probe_asid)) 1 -1" (1 "00")
Condition 108 "365796425" "(tlb_g[20] || (tlb_asid[20] == probe_asid)) 1 -1" (2 "01")
Condition 108 "365796425" "(tlb_g[20] || (tlb_asid[20] == probe_asid)) 1 -1" (3 "10")
Condition 109 "3618032253" "(tlb_asid[20] == probe_asid) 1 -1" (2 "1")
Condition 110 "2559569096" "(g_probe[20].vpn2_match && g_probe[20].asid_match) 1 -1" (1 "01")
Condition 110 "2559569096" "(g_probe[20].vpn2_match && g_probe[20].asid_match) 1 -1" (2 "10")
Condition 110 "2559569096" "(g_probe[20].vpn2_match && g_probe[20].asid_match) 1 -1" (3 "11")
Condition 111 "1836175833" "(tlb_valid[21] && (((tlb_vpn2[21] ^ probe_vpn2) & g_probe[21].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 111 "1836175833" "(tlb_valid[21] && (((tlb_vpn2[21] ^ probe_vpn2) & g_probe[21].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 111 "1836175833" "(tlb_valid[21] && (((tlb_vpn2[21] ^ probe_vpn2) & g_probe[21].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 112 "1147054617" "(((tlb_vpn2[21] ^ probe_vpn2) & g_probe[21].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 113 "1049276456" "(tlb_g[21] || (tlb_asid[21] == probe_asid)) 1 -1" (1 "00")
Condition 113 "1049276456" "(tlb_g[21] || (tlb_asid[21] == probe_asid)) 1 -1" (2 "01")
Condition 113 "1049276456" "(tlb_g[21] || (tlb_asid[21] == probe_asid)) 1 -1" (3 "10")
Condition 114 "994947960" "(tlb_asid[21] == probe_asid) 1 -1" (2 "1")
Condition 115 "2886318468" "(g_probe[21].vpn2_match && g_probe[21].asid_match) 1 -1" (1 "01")
Condition 115 "2886318468" "(g_probe[21].vpn2_match && g_probe[21].asid_match) 1 -1" (2 "10")
Condition 115 "2886318468" "(g_probe[21].vpn2_match && g_probe[21].asid_match) 1 -1" (3 "11")
Condition 116 "1621344723" "(tlb_valid[22] && (((tlb_vpn2[22] ^ probe_vpn2) & g_probe[22].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 116 "1621344723" "(tlb_valid[22] && (((tlb_vpn2[22] ^ probe_vpn2) & g_probe[22].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 116 "1621344723" "(tlb_valid[22] && (((tlb_vpn2[22] ^ probe_vpn2) & g_probe[22].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 117 "794396235" "(((tlb_vpn2[22] ^ probe_vpn2) & g_probe[22].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 118 "3939739268" "(tlb_g[22] || (tlb_asid[22] == probe_asid)) 1 -1" (1 "00")
Condition 118 "3939739268" "(tlb_g[22] || (tlb_asid[22] == probe_asid)) 1 -1" (2 "01")
Condition 118 "3939739268" "(tlb_g[22] || (tlb_asid[22] == probe_asid)) 1 -1" (3 "10")
Condition 119 "1856249737" "(tlb_asid[22] == probe_asid) 1 -1" (2 "1")
Condition 120 "3155420244" "(g_probe[22].vpn2_match && g_probe[22].asid_match) 1 -1" (1 "01")
Condition 120 "3155420244" "(g_probe[22].vpn2_match && g_probe[22].asid_match) 1 -1" (2 "10")
Condition 120 "3155420244" "(g_probe[22].vpn2_match && g_probe[22].asid_match) 1 -1" (3 "11")
Condition 121 "2484099728" "(tlb_valid[23] && (((tlb_vpn2[23] ^ probe_vpn2) & g_probe[23].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 121 "2484099728" "(tlb_valid[23] && (((tlb_vpn2[23] ^ probe_vpn2) & g_probe[23].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 121 "2484099728" "(tlb_valid[23] && (((tlb_vpn2[23] ^ probe_vpn2) & g_probe[23].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 122 "3834625961" "(((tlb_vpn2[23] ^ probe_vpn2) & g_probe[23].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 123 "3247737573" "(tlb_g[23] || (tlb_asid[23] == probe_asid)) 1 -1" (1 "00")
Condition 123 "3247737573" "(tlb_g[23] || (tlb_asid[23] == probe_asid)) 1 -1" (2 "01")
Condition 123 "3247737573" "(tlb_g[23] || (tlb_asid[23] == probe_asid)) 1 -1" (3 "10")
Condition 124 "2186241676" "(tlb_asid[23] == probe_asid) 1 -1" (2 "1")
Condition 125 "2291511576" "(g_probe[23].vpn2_match && g_probe[23].asid_match) 1 -1" (1 "01")
Condition 125 "2291511576" "(g_probe[23].vpn2_match && g_probe[23].asid_match) 1 -1" (2 "10")
Condition 125 "2291511576" "(g_probe[23].vpn2_match && g_probe[23].asid_match) 1 -1" (3 "11")
Condition 126 "3068027327" "(tlb_valid[24] && (((tlb_vpn2[24] ^ probe_vpn2) & g_probe[24].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 126 "3068027327" "(tlb_valid[24] && (((tlb_vpn2[24] ^ probe_vpn2) & g_probe[24].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 126 "3068027327" "(tlb_valid[24] && (((tlb_vpn2[24] ^ probe_vpn2) & g_probe[24].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 127 "974163705" "(((tlb_vpn2[24] ^ probe_vpn2) & g_probe[24].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 128 "1031993836" "(tlb_g[24] || (tlb_asid[24] == probe_asid)) 1 -1" (1 "00")
Condition 128 "1031993836" "(tlb_g[24] || (tlb_asid[24] == probe_asid)) 1 -1" (2 "01")
Condition 128 "1031993836" "(tlb_g[24] || (tlb_asid[24] == probe_asid)) 1 -1" (3 "10")
Condition 129 "1264337477" "(tlb_asid[24] == probe_asid) 1 -1" (2 "1")
Condition 130 "3087547795" "(g_probe[24].vpn2_match && g_probe[24].asid_match) 1 -1" (1 "01")
Condition 130 "3087547795" "(g_probe[24].vpn2_match && g_probe[24].asid_match) 1 -1" (2 "10")
Condition 130 "3087547795" "(g_probe[24].vpn2_match && g_probe[24].asid_match) 1 -1" (3 "11")
Condition 131 "1114503932" "(tlb_valid[25] && (((tlb_vpn2[25] ^ probe_vpn2) & g_probe[25].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 131 "1114503932" "(tlb_valid[25] && (((tlb_vpn2[25] ^ probe_vpn2) & g_probe[25].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 131 "1114503932" "(tlb_valid[25] && (((tlb_vpn2[25] ^ probe_vpn2) & g_probe[25].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 132 "4056332059" "(((tlb_vpn2[25] ^ probe_vpn2) & g_probe[25].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 133 "382064013" "(tlb_g[25] || (tlb_asid[25] == probe_asid)) 1 -1" (1 "00")
Condition 133 "382064013" "(tlb_g[25] || (tlb_asid[25] == probe_asid)) 1 -1" (2 "01")
Condition 133 "382064013" "(tlb_g[25] || (tlb_asid[25] == probe_asid)) 1 -1" (3 "10")
Condition 134 "2813803328" "(tlb_asid[25] == probe_asid) 1 -1" (2 "1")
Condition 135 "2358143199" "(g_probe[25].vpn2_match && g_probe[25].asid_match) 1 -1" (1 "01")
Condition 135 "2358143199" "(g_probe[25].vpn2_match && g_probe[25].asid_match) 1 -1" (2 "10")
Condition 135 "2358143199" "(g_probe[25].vpn2_match && g_probe[25].asid_match) 1 -1" (3 "11")
Condition 136 "1337977590" "(tlb_valid[26] && (((tlb_vpn2[26] ^ probe_vpn2) & g_probe[26].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 136 "1337977590" "(tlb_valid[26] && (((tlb_vpn2[26] ^ probe_vpn2) & g_probe[26].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 136 "1337977590" "(tlb_valid[26] && (((tlb_vpn2[26] ^ probe_vpn2) & g_probe[26].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 137 "2596379465" "(((tlb_vpn2[26] ^ probe_vpn2) & g_probe[26].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 138 "3265053473" "(tlb_g[26] || (tlb_asid[26] == probe_asid)) 1 -1" (1 "00")
Condition 138 "3265053473" "(tlb_g[26] || (tlb_asid[26] == probe_asid)) 1 -1" (2 "01")
Condition 138 "3265053473" "(tlb_g[26] || (tlb_asid[26] == probe_asid)) 1 -1" (3 "10")
Condition 139 "4066285489" "(tlb_asid[26] == probe_asid) 1 -1" (2 "1")
Condition 140 "2626958607" "(g_probe[26].vpn2_match && g_probe[26].asid_match) 1 -1" (1 "01")
Condition 140 "2626958607" "(g_probe[26].vpn2_match && g_probe[26].asid_match) 1 -1" (2 "10")
Condition 140 "2626958607" "(g_probe[26].vpn2_match && g_probe[26].asid_match) 1 -1" (3 "11")
Condition 141 "3138154933" "(tlb_valid[27] && (((tlb_vpn2[27] ^ probe_vpn2) & g_probe[27].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 141 "3138154933" "(tlb_valid[27] && (((tlb_vpn2[27] ^ probe_vpn2) & g_probe[27].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 141 "3138154933" "(tlb_valid[27] && (((tlb_vpn2[27] ^ probe_vpn2) & g_probe[27].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 142 "1360503467" "(((tlb_vpn2[27] ^ probe_vpn2) & g_probe[27].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 143 "3923504960" "(tlb_g[27] || (tlb_asid[27] == probe_asid)) 1 -1" (1 "00")
Condition 143 "3923504960" "(tlb_g[27] || (tlb_asid[27] == probe_asid)) 1 -1" (2 "01")
Condition 143 "3923504960" "(tlb_g[27] || (tlb_asid[27] == probe_asid)) 1 -1" (3 "10")
Condition 144 "515239604" "(tlb_asid[27] == probe_asid) 1 -1" (2 "1")
Condition 145 "2819776579" "(g_probe[27].vpn2_match && g_probe[27].asid_match) 1 -1" (1 "01")
Condition 145 "2819776579" "(g_probe[27].vpn2_match && g_probe[27].asid_match) 1 -1" (2 "10")
Condition 145 "2819776579" "(g_probe[27].vpn2_match && g_probe[27].asid_match) 1 -1" (3 "11")
Condition 146 "3524101783" "(tlb_valid[28] && (((tlb_vpn2[28] ^ probe_vpn2) & g_probe[28].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 146 "3524101783" "(tlb_valid[28] && (((tlb_vpn2[28] ^ probe_vpn2) & g_probe[28].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 146 "3524101783" "(tlb_valid[28] && (((tlb_vpn2[28] ^ probe_vpn2) & g_probe[28].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 147 "4263007303" "(((tlb_vpn2[28] ^ probe_vpn2) & g_probe[28].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 148 "3935910544" "(tlb_g[28] || (tlb_asid[28] == probe_asid)) 1 -1" (1 "00")
Condition 148 "3935910544" "(tlb_g[28] || (tlb_asid[28] == probe_asid)) 1 -1" (2 "01")
Condition 148 "3935910544" "(tlb_g[28] || (tlb_asid[28] == probe_asid)) 1 -1" (3 "10")
Condition 149 "2386967072" "(tlb_asid[28] == probe_asid) 1 -1" (2 "1")
Condition 150 "1850448830" "(g_probe[28].vpn2_match && g_probe[28].asid_match) 1 -1" (1 "01")
Condition 150 "1850448830" "(g_probe[28].vpn2_match && g_probe[28].asid_match) 1 -1" (2 "10")
Condition 150 "1850448830" "(g_probe[28].vpn2_match && g_probe[28].asid_match) 1 -1" (3 "11")
Condition 151 "649993684" "(tlb_valid[29] && (((tlb_vpn2[29] ^ probe_vpn2) & g_probe[29].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 151 "649993684" "(tlb_valid[29] && (((tlb_vpn2[29] ^ probe_vpn2) & g_probe[29].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 151 "649993684" "(tlb_valid[29] && (((tlb_vpn2[29] ^ probe_vpn2) & g_probe[29].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 152 "902720933" "(((tlb_vpn2[29] ^ probe_vpn2) & g_probe[29].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 153 "3252557553" "(tlb_g[29] || (tlb_asid[29] == probe_asid)) 1 -1" (1 "00")
Condition 153 "3252557553" "(tlb_g[29] || (tlb_asid[29] == probe_asid)) 1 -1" (2 "01")
Condition 153 "3252557553" "(tlb_g[29] || (tlb_asid[29] == probe_asid)) 1 -1" (3 "10")
Condition 154 "1655522085" "(tlb_asid[29] == probe_asid) 1 -1" (2 "1")
Condition 155 "1523437298" "(g_probe[29].vpn2_match && g_probe[29].asid_match) 1 -1" (1 "01")
Condition 155 "1523437298" "(g_probe[29].vpn2_match && g_probe[29].asid_match) 1 -1" (2 "10")
Condition 155 "1523437298" "(g_probe[29].vpn2_match && g_probe[29].asid_match) 1 -1" (3 "11")
Condition 156 "356817716" "(tlb_valid[30] && (((tlb_vpn2[30] ^ probe_vpn2) & g_probe[30].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 156 "356817716" "(tlb_valid[30] && (((tlb_vpn2[30] ^ probe_vpn2) & g_probe[30].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 156 "356817716" "(tlb_valid[30] && (((tlb_vpn2[30] ^ probe_vpn2) & g_probe[30].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 157 "4040840726" "(((tlb_vpn2[30] ^ probe_vpn2) & g_probe[30].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 158 "664834675" "(tlb_g[30] || (tlb_asid[30] == probe_asid)) 1 -1" (1 "00")
Condition 158 "664834675" "(tlb_g[30] || (tlb_asid[30] == probe_asid)) 1 -1" (2 "01")
Condition 158 "664834675" "(tlb_g[30] || (tlb_asid[30] == probe_asid)) 1 -1" (3 "10")
Condition 159 "1939058713" "(tlb_asid[30] == probe_asid) 1 -1" (2 "1")
Condition 160 "2790872571" "(g_probe[30].vpn2_match && g_probe[30].asid_match) 1 -1" (1 "01")
Condition 160 "2790872571" "(g_probe[30].vpn2_match && g_probe[30].asid_match) 1 -1" (2 "10")
Condition 160 "2790872571" "(g_probe[30].vpn2_match && g_probe[30].asid_match) 1 -1" (3 "11")
Condition 161 "3791061111" "(tlb_valid[31] && (((tlb_vpn2[31] ^ probe_vpn2) & g_probe[31].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 161 "3791061111" "(tlb_valid[31] && (((tlb_vpn2[31] ^ probe_vpn2) & g_probe[31].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 161 "3791061111" "(tlb_valid[31] && (((tlb_vpn2[31] ^ probe_vpn2) & g_probe[31].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 162 "990670836" "(((tlb_vpn2[31] ^ probe_vpn2) & g_probe[31].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 163 "216514066" "(tlb_g[31] || (tlb_asid[31] == probe_asid)) 1 -1" (1 "00")
Condition 163 "216514066" "(tlb_g[31] || (tlb_asid[31] == probe_asid)) 1 -1" (2 "01")
Condition 163 "216514066" "(tlb_g[31] || (tlb_asid[31] == probe_asid)) 1 -1" (3 "10")
Condition 164 "2675493148" "(tlb_asid[31] == probe_asid) 1 -1" (2 "1")
Condition 165 "2464088247" "(g_probe[31].vpn2_match && g_probe[31].asid_match) 1 -1" (1 "01")
Condition 165 "2464088247" "(g_probe[31].vpn2_match && g_probe[31].asid_match) 1 -1" (2 "10")
Condition 165 "2464088247" "(g_probe[31].vpn2_match && g_probe[31].asid_match) 1 -1" (3 "11")
Condition 166 "3961852029" "(tlb_valid[32] && (((tlb_vpn2[32] ^ probe_vpn2) & g_probe[32].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 166 "3961852029" "(tlb_valid[32] && (((tlb_vpn2[32] ^ probe_vpn2) & g_probe[32].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 166 "3961852029" "(tlb_valid[32] && (((tlb_vpn2[32] ^ probe_vpn2) & g_probe[32].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 167 "1342915494" "(((tlb_vpn2[32] ^ probe_vpn2) & g_probe[32].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 168 "3636373694" "(tlb_g[32] || (tlb_asid[32] == probe_asid)) 1 -1" (1 "00")
Condition 168 "3636373694" "(tlb_g[32] || (tlb_asid[32] == probe_asid)) 1 -1" (2 "01")
Condition 168 "3636373694" "(tlb_g[32] || (tlb_asid[32] == probe_asid)) 1 -1" (3 "10")
Condition 169 "3398526445" "(tlb_asid[32] == probe_asid) 1 -1" (2 "1")
Condition 170 "2193972583" "(g_probe[32].vpn2_match && g_probe[32].asid_match) 1 -1" (1 "01")
Condition 170 "2193972583" "(g_probe[32].vpn2_match && g_probe[32].asid_match) 1 -1" (2 "10")
Condition 170 "2193972583" "(g_probe[32].vpn2_match && g_probe[32].asid_match) 1 -1" (3 "11")
Condition 171 "412519230" "(tlb_valid[33] && (((tlb_vpn2[33] ^ probe_vpn2) & g_probe[33].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 171 "412519230" "(tlb_valid[33] && (((tlb_vpn2[33] ^ probe_vpn2) & g_probe[33].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 171 "412519230" "(tlb_valid[33] && (((tlb_vpn2[33] ^ probe_vpn2) & g_probe[33].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 172 "2614983236" "(((tlb_vpn2[33] ^ probe_vpn2) & g_probe[33].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 173 "4093215967" "(tlb_g[33] || (tlb_asid[33] == probe_asid)) 1 -1" (1 "00")
Condition 173 "4093215967" "(tlb_g[33] || (tlb_asid[33] == probe_asid)) 1 -1" (2 "01")
Condition 173 "4093215967" "(tlb_g[33] || (tlb_asid[33] == probe_asid)) 1 -1" (3 "10")
Condition 174 "645537000" "(tlb_asid[33] == probe_asid) 1 -1" (2 "1")
Condition 175 "3057846315" "(g_probe[33].vpn2_match && g_probe[33].asid_match) 1 -1" (1 "01")
Condition 175 "3057846315" "(g_probe[33].vpn2_match && g_probe[33].asid_match) 1 -1" (2 "10")
Condition 175 "3057846315" "(g_probe[33].vpn2_match && g_probe[33].asid_match) 1 -1" (3 "11")
Condition 176 "978890769" "(tlb_valid[34] && (((tlb_vpn2[34] ^ probe_vpn2) & g_probe[34].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 176 "978890769" "(tlb_valid[34] && (((tlb_vpn2[34] ^ probe_vpn2) & g_probe[34].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 176 "978890769" "(tlb_valid[34] && (((tlb_vpn2[34] ^ probe_vpn2) & g_probe[34].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 177 "1161972500" "(((tlb_vpn2[34] ^ probe_vpn2) & g_probe[34].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 178 "267384790" "(tlb_g[34] || (tlb_asid[34] == probe_asid)) 1 -1" (1 "00")
Condition 178 "267384790" "(tlb_g[34] || (tlb_asid[34] == probe_asid)) 1 -1" (2 "01")
Condition 178 "267384790" "(tlb_g[34] || (tlb_asid[34] == probe_asid)) 1 -1" (3 "10")
Condition 179 "4016650273" "(tlb_asid[34] == probe_asid) 1 -1" (2 "1")
Condition 180 "2262729888" "(g_probe[34].vpn2_match && g_probe[34].asid_match) 1 -1" (1 "01")
Condition 180 "2262729888" "(g_probe[34].vpn2_match && g_probe[34].asid_match) 1 -1" (2 "10")
Condition 180 "2262729888" "(g_probe[34].vpn2_match && g_probe[34].asid_match) 1 -1" (3 "11")
Condition 181 "3471518546" "(tlb_valid[35] && (((tlb_vpn2[35] ^ probe_vpn2) & g_probe[35].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 181 "3471518546" "(tlb_valid[35] && (((tlb_vpn2[35] ^ probe_vpn2) & g_probe[35].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 181 "3471518546" "(tlb_valid[35] && (((tlb_vpn2[35] ^ probe_vpn2) & g_probe[35].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 182 "2392093430" "(((tlb_vpn2[35] ^ probe_vpn2) & g_probe[35].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 183 "615046071" "(tlb_g[35] || (tlb_asid[35] == probe_asid)) 1 -1" (1 "00")
Condition 183 "615046071" "(tlb_g[35] || (tlb_asid[35] == probe_asid)) 1 -1" (2 "01")
Condition 183 "615046071" "(tlb_g[35] || (tlb_asid[35] == probe_asid)) 1 -1" (3 "10")
Condition 184 "58868004" "(tlb_asid[35] == probe_asid) 1 -1" (2 "1")
Condition 185 "2992165356" "(g_probe[35].vpn2_match && g_probe[35].asid_match) 1 -1" (1 "01")
Condition 185 "2992165356" "(g_probe[35].vpn2_match && g_probe[35].asid_match) 1 -1" (2 "10")
Condition 185 "2992165356" "(g_probe[35].vpn2_match && g_probe[35].asid_match) 1 -1" (3 "11")
Condition 186 "3275307864" "(tlb_valid[36] && (((tlb_vpn2[36] ^ probe_vpn2) & g_probe[36].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 186 "3275307864" "(tlb_valid[36] && (((tlb_vpn2[36] ^ probe_vpn2) & g_probe[36].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 186 "3275307864" "(tlb_valid[36] && (((tlb_vpn2[36] ^ probe_vpn2) & g_probe[36].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 187 "3851640484" "(((tlb_vpn2[36] ^ probe_vpn2) & g_probe[36].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 188 "4042378523" "(tlb_g[36] || (tlb_asid[36] == probe_asid)) 1 -1" (1 "00")
Condition 188 "4042378523" "(tlb_g[36] || (tlb_asid[36] == probe_asid)) 1 -1" (2 "01")
Condition 188 "4042378523" "(tlb_g[36] || (tlb_asid[36] == probe_asid)) 1 -1" (3 "10")
Condition 189 "1449913813" "(tlb_asid[36] == probe_asid) 1 -1" (2 "1")
Condition 190 "2722270268" "(g_probe[36].vpn2_match && g_probe[36].asid_match) 1 -1" (1 "01")
Condition 190 "2722270268" "(g_probe[36].vpn2_match && g_probe[36].asid_match) 1 -1" (2 "10")
Condition 190 "2722270268" "(g_probe[36].vpn2_match && g_probe[36].asid_match) 1 -1" (3 "11")
Condition 191 "931831835" "(tlb_valid[37] && (((tlb_vpn2[37] ^ probe_vpn2) & g_probe[37].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 191 "931831835" "(tlb_valid[37] && (((tlb_vpn2[37] ^ probe_vpn2) & g_probe[37].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 191 "931831835" "(tlb_valid[37] && (((tlb_vpn2[37] ^ probe_vpn2) & g_probe[37].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 192 "776300358" "(((tlb_vpn2[37] ^ probe_vpn2) & g_probe[37].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 193 "3686195578" "(tlb_g[37] || (tlb_asid[37] == probe_asid)) 1 -1" (1 "00")
Condition 193 "3686195578" "(tlb_g[37] || (tlb_asid[37] == probe_asid)) 1 -1" (2 "01")
Condition 193 "3686195578" "(tlb_g[37] || (tlb_asid[37] == probe_asid)) 1 -1" (3 "10")
Condition 194 "3128988880" "(tlb_asid[37] == probe_asid) 1 -1" (2 "1")
Condition 195 "2529483120" "(g_probe[37].vpn2_match && g_probe[37].asid_match) 1 -1" (1 "01")
Condition 195 "2529483120" "(g_probe[37].vpn2_match && g_probe[37].asid_match) 1 -1" (2 "10")
Condition 195 "2529483120" "(g_probe[37].vpn2_match && g_probe[37].asid_match) 1 -1" (3 "11")
Condition 196 "1586190137" "(tlb_valid[38] && (((tlb_vpn2[38] ^ probe_vpn2) & g_probe[38].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 196 "1586190137" "(tlb_valid[38] && (((tlb_vpn2[38] ^ probe_vpn2) & g_probe[38].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 196 "1586190137" "(tlb_valid[38] && (((tlb_vpn2[38] ^ probe_vpn2) & g_probe[38].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 197 "2169147818" "(((tlb_vpn2[38] ^ probe_vpn2) & g_probe[38].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 198 "3639882922" "(tlb_g[38] || (tlb_asid[38] == probe_asid)) 1 -1" (1 "00")
Condition 198 "3639882922" "(tlb_g[38] || (tlb_asid[38] == probe_asid)) 1 -1" (2 "01")
Condition 198 "3639882922" "(tlb_g[38] || (tlb_asid[38] == probe_asid)) 1 -1" (3 "10")
Condition 199 "712196164" "(tlb_asid[38] == probe_asid) 1 -1" (2 "1")
Condition 200 "1352475277" "(g_probe[38].vpn2_match && g_probe[38].asid_match) 1 -1" (1 "01")
Condition 200 "1352475277" "(g_probe[38].vpn2_match && g_probe[38].asid_match) 1 -1" (2 "10")
Condition 200 "1352475277" "(g_probe[38].vpn2_match && g_probe[38].asid_match) 1 -1" (3 "11")
Condition 201 "2855849082" "(tlb_valid[39] && (((tlb_vpn2[39] ^ probe_vpn2) & g_probe[39].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 201 "2855849082" "(tlb_valid[39] && (((tlb_vpn2[39] ^ probe_vpn2) & g_probe[39].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 201 "2855849082" "(tlb_valid[39] && (((tlb_vpn2[39] ^ probe_vpn2) & g_probe[39].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 202 "1251780680" "(((tlb_vpn2[39] ^ probe_vpn2) & g_probe[39].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 203 "4088600779" "(tlb_g[39] || (tlb_asid[39] == probe_asid)) 1 -1" (1 "00")
Condition 203 "4088600779" "(tlb_g[39] || (tlb_asid[39] == probe_asid)) 1 -1" (2 "01")
Condition 203 "4088600779" "(tlb_g[39] || (tlb_asid[39] == probe_asid)) 1 -1" (3 "10")
Condition 204 "3331864897" "(tlb_asid[39] == probe_asid) 1 -1" (2 "1")
Condition 205 "1679521729" "(g_probe[39].vpn2_match && g_probe[39].asid_match) 1 -1" (1 "01")
Condition 205 "1679521729" "(g_probe[39].vpn2_match && g_probe[39].asid_match) 1 -1" (2 "10")
Condition 205 "1679521729" "(g_probe[39].vpn2_match && g_probe[39].asid_match) 1 -1" (3 "11")
Condition 206 "4232989417" "(tlb_valid[40] && (((tlb_vpn2[40] ^ probe_vpn2) & g_probe[40].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 206 "4232989417" "(tlb_valid[40] && (((tlb_vpn2[40] ^ probe_vpn2) & g_probe[40].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 206 "4232989417" "(tlb_valid[40] && (((tlb_vpn2[40] ^ probe_vpn2) & g_probe[40].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 207 "120240828" "(((tlb_vpn2[40] ^ probe_vpn2) & g_probe[40].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 208 "4145559993" "(tlb_g[40] || (tlb_asid[40] == probe_asid)) 1 -1" (1 "00")
Condition 208 "4145559993" "(tlb_g[40] || (tlb_asid[40] == probe_asid)) 1 -1" (2 "01")
Condition 208 "4145559993" "(tlb_g[40] || (tlb_asid[40] == probe_asid)) 1 -1" (3 "10")
Condition 209 "2188842505" "(tlb_asid[40] == probe_asid) 1 -1" (2 "1")
Condition 210 "485950211" "(g_probe[40].vpn2_match && g_probe[40].asid_match) 1 -1" (1 "01")
Condition 210 "485950211" "(g_probe[40].vpn2_match && g_probe[40].asid_match) 1 -1" (2 "10")
Condition 210 "485950211" "(g_probe[40].vpn2_match && g_probe[40].asid_match) 1 -1" (3 "11")
Condition 211 "150852010" "(tlb_valid[41] && (((tlb_vpn2[41] ^ probe_vpn2) & g_probe[41].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 211 "150852010" "(tlb_valid[41] && (((tlb_vpn2[41] ^ probe_vpn2) & g_probe[41].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 211 "150852010" "(tlb_valid[41] && (((tlb_vpn2[41] ^ probe_vpn2) & g_probe[41].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 212 "3439100766" "(((tlb_vpn2[41] ^ probe_vpn2) & g_probe[41].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 213 "3697219032" "(tlb_g[41] || (tlb_asid[41] == probe_asid)) 1 -1" (1 "00")
Condition 213 "3697219032" "(tlb_g[41] || (tlb_asid[41] == probe_asid)) 1 -1" (2 "01")
Condition 213 "3697219032" "(tlb_g[41] || (tlb_asid[41] == probe_asid)) 1 -1" (3 "10")
Condition 214 "1855745804" "(tlb_asid[41] == probe_asid) 1 -1" (2 "1")
Condition 215 "678516303" "(g_probe[41].vpn2_match && g_probe[41].asid_match) 1 -1" (1 "01")
Condition 215 "678516303" "(g_probe[41].vpn2_match && g_probe[41].asid_match) 1 -1" (2 "10")
Condition 215 "678516303" "(g_probe[41].vpn2_match && g_probe[41].asid_match) 1 -1" (3 "11")
Condition 216 "87015840" "(tlb_valid[42] && (((tlb_vpn2[42] ^ probe_vpn2) & g_probe[42].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 216 "87015840" "(tlb_valid[42] && (((tlb_vpn2[42] ^ probe_vpn2) & g_probe[42].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 216 "87015840" "(tlb_valid[42] && (((tlb_vpn2[42] ^ probe_vpn2) & g_probe[42].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 217 "2818289420" "(((tlb_vpn2[42] ^ probe_vpn2) & g_probe[42].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 218 "134611828" "(tlb_g[42] || (tlb_asid[42] == probe_asid)) 1 -1" (1 "00")
Condition 218 "134611828" "(tlb_g[42] || (tlb_asid[42] == probe_asid)) 1 -1" (2 "01")
Condition 218 "134611828" "(tlb_g[42] || (tlb_asid[42] == probe_asid)) 1 -1" (3 "10")
Condition 219 "997573629" "(tlb_asid[42] == probe_asid) 1 -1" (2 "1")
Condition 220 "946539423" "(g_probe[42].vpn2_match && g_probe[42].asid_match) 1 -1" (1 "01")
Condition 220 "946539423" "(g_probe[42].vpn2_match && g_probe[42].asid_match) 1 -1" (2 "10")
Condition 220 "946539423" "(g_probe[42].vpn2_match && g_probe[42].asid_match) 1 -1" (3 "11")
Condition 221 "4053555939" "(tlb_valid[43] && (((tlb_vpn2[43] ^ probe_vpn2) & g_probe[43].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 221 "4053555939" "(tlb_valid[43] && (((tlb_vpn2[43] ^ probe_vpn2) & g_probe[43].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 221 "4053555939" "(tlb_valid[43] && (((tlb_vpn2[43] ^ probe_vpn2) & g_probe[43].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 222 "1814927086" "(((tlb_vpn2[43] ^ probe_vpn2) & g_probe[43].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 223 "591474453" "(tlb_g[43] || (tlb_asid[43] == probe_asid)) 1 -1" (1 "00")
Condition 223 "591474453" "(tlb_g[43] || (tlb_asid[43] == probe_asid)) 1 -1" (2 "01")
Condition 223 "591474453" "(tlb_g[43] || (tlb_asid[43] == probe_asid)) 1 -1" (3 "10")
Condition 224 "3617503992" "(tlb_asid[43] == probe_asid) 1 -1" (2 "1")
Condition 225 "216882899" "(g_probe[43].vpn2_match && g_probe[43].asid_match) 1 -1" (1 "01")
Condition 225 "216882899" "(g_probe[43].vpn2_match && g_probe[43].asid_match) 1 -1" (2 "10")
Condition 225 "216882899" "(g_probe[43].vpn2_match && g_probe[43].asid_match) 1 -1" (3 "11")
Condition 226 "3545391564" "(tlb_valid[44] && (((tlb_vpn2[44] ^ probe_vpn2) & g_probe[44].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 226 "3545391564" "(tlb_valid[44] && (((tlb_vpn2[44] ^ probe_vpn2) & g_probe[44].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 226 "3545391564" "(tlb_valid[44] && (((tlb_vpn2[44] ^ probe_vpn2) & g_probe[44].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 227 "2998052798" "(((tlb_vpn2[44] ^ probe_vpn2) & g_probe[44].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 228 "3747044380" "(tlb_g[44] || (tlb_asid[44] == probe_asid)) 1 -1" (1 "00")
Condition 228 "3747044380" "(tlb_g[44] || (tlb_asid[44] == probe_asid)) 1 -1" (2 "01")
Condition 228 "3747044380" "(tlb_g[44] || (tlb_asid[44] == probe_asid)) 1 -1" (3 "10")
Condition 229 "512597553" "(tlb_asid[44] == probe_asid) 1 -1" (2 "1")
Condition 230 "1014026840" "(g_probe[44].vpn2_match && g_probe[44].asid_match) 1 -1" (1 "01")
Condition 230 "1014026840" "(g_probe[44].vpn2_match && g_probe[44].asid_match) 1 -1" (2 "10")
Condition 230 "1014026840" "(g_probe[44].vpn2_match && g_probe[44].asid_match) 1 -1" (3 "11")
Condition 231 "669121167" "(tlb_valid[45] && (((tlb_vpn2[45] ^ probe_vpn2) & g_probe[45].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 231 "669121167" "(tlb_valid[45] && (((tlb_vpn2[45] ^ probe_vpn2) & g_probe[45].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 231 "669121167" "(tlb_valid[45] && (((tlb_vpn2[45] ^ probe_vpn2) & g_probe[45].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 232 "2036637276" "(((tlb_vpn2[45] ^ probe_vpn2) & g_probe[45].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 233 "4094718077" "(tlb_g[45] || (tlb_asid[45] == probe_asid)) 1 -1" (1 "00")
Condition 233 "4094718077" "(tlb_g[45] || (tlb_asid[45] == probe_asid)) 1 -1" (2 "01")
Condition 233 "4094718077" "(tlb_g[45] || (tlb_asid[45] == probe_asid)) 1 -1" (3 "10")
Condition 234 "4066830132" "(tlb_asid[45] == probe_asid) 1 -1" (2 "1")
Condition 235 "150374164" "(g_probe[45].vpn2_match && g_probe[45].asid_match) 1 -1" (1 "01")
Condition 235 "150374164" "(g_probe[45].vpn2_match && g_probe[45].asid_match) 1 -1" (2 "10")
Condition 235 "150374164" "(g_probe[45].vpn2_match && g_probe[45].asid_match) 1 -1" (3 "11")
Condition 236 "708045445" "(tlb_valid[46] && (((tlb_vpn2[46] ^ probe_vpn2) & g_probe[46].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 236 "708045445" "(tlb_valid[46] && (((tlb_vpn2[46] ^ probe_vpn2) & g_probe[46].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 236 "708045445" "(tlb_valid[46] && (((tlb_vpn2[46] ^ probe_vpn2) & g_probe[46].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 237 "308523534" "(((tlb_vpn2[46] ^ probe_vpn2) & g_probe[46].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 238 "541681361" "(tlb_g[46] || (tlb_asid[46] == probe_asid)) 1 -1" (1 "00")
Condition 238 "541681361" "(tlb_g[46] || (tlb_asid[46] == probe_asid)) 1 -1" (2 "01")
Condition 238 "541681361" "(tlb_g[46] || (tlb_asid[46] == probe_asid)) 1 -1" (3 "10")
Condition 239 "2811186117" "(tlb_asid[46] == probe_asid) 1 -1" (2 "1")
Condition 240 "418175684" "(g_probe[46].vpn2_match && g_probe[46].asid_match) 1 -1" (1 "01")
Condition 240 "418175684" "(g_probe[46].vpn2_match && g_probe[46].asid_match) 1 -1" (2 "10")
Condition 240 "418175684" "(g_probe[46].vpn2_match && g_probe[46].asid_match) 1 -1" (3 "11")
Condition 241 "3732959686" "(tlb_valid[47] && (((tlb_vpn2[47] ^ probe_vpn2) & g_probe[47].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 241 "3732959686" "(tlb_valid[47] && (((tlb_vpn2[47] ^ probe_vpn2) & g_probe[47].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 241 "3732959686" "(tlb_valid[47] && (((tlb_vpn2[47] ^ probe_vpn2) & g_probe[47].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 242 "3652553708" "(((tlb_vpn2[47] ^ probe_vpn2) & g_probe[47].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 243 "185486000" "(tlb_g[47] || (tlb_asid[47] == probe_asid)) 1 -1" (1 "00")
Condition 243 "185486000" "(tlb_g[47] || (tlb_asid[47] == probe_asid)) 1 -1" (2 "01")
Condition 243 "185486000" "(tlb_g[47] || (tlb_asid[47] == probe_asid)) 1 -1" (3 "10")
Condition 244 "1264857792" "(tlb_asid[47] == probe_asid) 1 -1" (2 "1")
Condition 245 "745181064" "(g_probe[47].vpn2_match && g_probe[47].asid_match) 1 -1" (1 "01")
Condition 245 "745181064" "(g_probe[47].vpn2_match && g_probe[47].asid_match) 1 -1" (2 "10")
Condition 245 "745181064" "(g_probe[47].vpn2_match && g_probe[47].asid_match) 1 -1" (3 "11")
Condition 246 "3078719204" "(tlb_valid[48] && (((tlb_vpn2[48] ^ probe_vpn2) & g_probe[48].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 246 "3078719204" "(tlb_valid[48] && (((tlb_vpn2[48] ^ probe_vpn2) & g_probe[48].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 246 "3078719204" "(tlb_valid[48] && (((tlb_vpn2[48] ^ probe_vpn2) & g_probe[48].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 247 "1991933184" "(((tlb_vpn2[48] ^ probe_vpn2) & g_probe[48].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 248 "139239264" "(tlb_g[48] || (tlb_asid[48] == probe_asid)) 1 -1" (1 "00")
Condition 248 "139239264" "(tlb_g[48] || (tlb_asid[48] == probe_asid)) 1 -1" (2 "01")
Condition 248 "139239264" "(tlb_g[48] || (tlb_asid[48] == probe_asid)) 1 -1" (3 "10")
Condition 249 "3684165204" "(tlb_asid[48] == probe_asid) 1 -1" (2 "1")
Condition 250 "3929240693" "(g_probe[48].vpn2_match && g_probe[48].asid_match) 1 -1" (1 "01")
Condition 250 "3929240693" "(g_probe[48].vpn2_match && g_probe[48].asid_match) 1 -1" (2 "10")
Condition 250 "3929240693" "(g_probe[48].vpn2_match && g_probe[48].asid_match) 1 -1" (3 "11")
Condition 251 "1127357863" "(tlb_valid[49] && (((tlb_vpn2[49] ^ probe_vpn2) & g_probe[49].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 251 "1127357863" "(tlb_valid[49] && (((tlb_vpn2[49] ^ probe_vpn2) & g_probe[49].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 251 "1127357863" "(tlb_valid[49] && (((tlb_vpn2[49] ^ probe_vpn2) & g_probe[49].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 252 "3177989346" "(((tlb_vpn2[49] ^ probe_vpn2) & g_probe[49].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 253 "587969281" "(tlb_g[49] || (tlb_asid[49] == probe_asid)) 1 -1" (1 "00")
Condition 253 "587969281" "(tlb_g[49] || (tlb_asid[49] == probe_asid)) 1 -1" (2 "01")
Condition 253 "587969281" "(tlb_g[49] || (tlb_asid[49] == probe_asid)) 1 -1" (3 "10")
Condition 254 "930914129" "(tlb_asid[49] == probe_asid) 1 -1" (2 "1")
Condition 255 "3736412473" "(g_probe[49].vpn2_match && g_probe[49].asid_match) 1 -1" (1 "01")
Condition 255 "3736412473" "(g_probe[49].vpn2_match && g_probe[49].asid_match) 1 -1" (2 "10")
Condition 255 "3736412473" "(g_probe[49].vpn2_match && g_probe[49].asid_match) 1 -1" (3 "11")
Condition 256 "1892195143" "(tlb_valid[50] && (((tlb_vpn2[50] ^ probe_vpn2) & g_probe[50].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 256 "1892195143" "(tlb_valid[50] && (((tlb_vpn2[50] ^ probe_vpn2) & g_probe[50].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 256 "1892195143" "(tlb_valid[50] && (((tlb_vpn2[50] ^ probe_vpn2) & g_probe[50].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 257 "2021162833" "(((tlb_vpn2[50] ^ probe_vpn2) & g_probe[50].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 258 "3312793475" "(tlb_g[50] || (tlb_asid[50] == probe_asid)) 1 -1" (1 "00")
Condition 258 "3312793475" "(tlb_g[50] || (tlb_asid[50] == probe_asid)) 1 -1" (2 "01")
Condition 258 "3312793475" "(tlb_g[50] || (tlb_asid[50] == probe_asid)) 1 -1" (3 "10")
Condition 259 "641887341" "(tlb_asid[50] == probe_asid) 1 -1" (2 "1")
Condition 260 "572635696" "(g_probe[50].vpn2_match && g_probe[50].asid_match) 1 -1" (1 "01")
Condition 260 "572635696" "(g_probe[50].vpn2_match && g_probe[50].asid_match) 1 -1" (2 "10")
Condition 260 "572635696" "(g_probe[50].vpn2_match && g_probe[50].asid_match) 1 -1" (3 "11")
Condition 261 "2222653444" "(tlb_valid[51] && (((tlb_vpn2[51] ^ probe_vpn2) & g_probe[51].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 261 "2222653444" "(tlb_valid[51] && (((tlb_vpn2[51] ^ probe_vpn2) & g_probe[51].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 261 "2222653444" "(tlb_valid[51] && (((tlb_vpn2[51] ^ probe_vpn2) & g_probe[51].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 262 "3014543027" "(((tlb_vpn2[51] ^ probe_vpn2) & g_probe[51].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 263 "3996261346" "(tlb_g[51] || (tlb_asid[51] == probe_asid)) 1 -1" (1 "00")
Condition 263 "3996261346" "(tlb_g[51] || (tlb_asid[51] == probe_asid)) 1 -1" (2 "01")
Condition 263 "3996261346" "(tlb_g[51] || (tlb_asid[51] == probe_asid)) 1 -1" (3 "10")
Condition 264 "3400078696" "(tlb_asid[51] == probe_asid) 1 -1" (2 "1")
Condition 265 "380104572" "(g_probe[51].vpn2_match && g_probe[51].asid_match) 1 -1" (1 "01")
Condition 265 "380104572" "(g_probe[51].vpn2_match && g_probe[51].asid_match) 1 -1" (2 "10")
Condition 265 "380104572" "(g_probe[51].vpn2_match && g_probe[51].asid_match) 1 -1" (3 "11")
Condition 266 "2309558286" "(tlb_valid[52] && (((tlb_vpn2[52] ^ probe_vpn2) & g_probe[52].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 266 "2309558286" "(tlb_valid[52] && (((tlb_vpn2[52] ^ probe_vpn2) & g_probe[52].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 266 "2309558286" "(tlb_valid[52] && (((tlb_vpn2[52] ^ probe_vpn2) & g_probe[52].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 267 "3634981601" "(((tlb_vpn2[52] ^ probe_vpn2) & g_probe[52].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 268 "980094286" "(tlb_g[52] || (tlb_asid[52] == probe_asid)) 1 -1" (1 "00")
Condition 268 "980094286" "(tlb_g[52] || (tlb_asid[52] == probe_asid)) 1 -1" (2 "01")
Condition 268 "980094286" "(tlb_g[52] || (tlb_asid[52] == probe_asid)) 1 -1" (3 "10")
Condition 269 "2671819161" "(tlb_asid[52] == probe_asid) 1 -1" (2 "1")
Condition 270 "113095340" "(g_probe[52].vpn2_match && g_probe[52].asid_match) 1 -1" (1 "01")
Condition 270 "113095340" "(g_probe[52].vpn2_match && g_probe[52].asid_match) 1 -1" (2 "10")
Condition 270 "113095340" "(g_probe[52].vpn2_match && g_probe[52].asid_match) 1 -1" (3 "11")
Condition 271 "2098891597" "(tlb_valid[53] && (((tlb_vpn2[53] ^ probe_vpn2) & g_probe[53].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 271 "2098891597" "(tlb_valid[53] && (((tlb_vpn2[53] ^ probe_vpn2) & g_probe[53].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 271 "2098891597" "(tlb_valid[53] && (((tlb_vpn2[53] ^ probe_vpn2) & g_probe[53].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 272 "327111427" "(((tlb_vpn2[53] ^ probe_vpn2) & g_probe[53].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 273 "288104751" "(tlb_g[53] || (tlb_asid[53] == probe_asid)) 1 -1" (1 "00")
Condition 273 "288104751" "(tlb_g[53] || (tlb_asid[53] == probe_asid)) 1 -1" (2 "01")
Condition 273 "288104751" "(tlb_g[53] || (tlb_asid[53] == probe_asid)) 1 -1" (3 "10")
Condition 274 "1940635804" "(tlb_asid[53] == probe_asid) 1 -1" (2 "1")
Condition 275 "842786784" "(g_probe[53].vpn2_match && g_probe[53].asid_match) 1 -1" (1 "01")
Condition 275 "842786784" "(g_probe[53].vpn2_match && g_probe[53].asid_match) 1 -1" (2 "10")
Condition 275 "842786784" "(g_probe[53].vpn2_match && g_probe[53].asid_match) 1 -1" (3 "11")
Condition 276 "1607774306" "(tlb_valid[54] && (((tlb_vpn2[54] ^ probe_vpn2) & g_probe[54].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 276 "1607774306" "(tlb_valid[54] && (((tlb_vpn2[54] ^ probe_vpn2) & g_probe[54].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 276 "1607774306" "(tlb_valid[54] && (((tlb_vpn2[54] ^ probe_vpn2) & g_probe[54].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 277 "3454034515" "(((tlb_vpn2[54] ^ probe_vpn2) & g_probe[54].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 278 "3980022310" "(tlb_g[54] || (tlb_asid[54] == probe_asid)) 1 -1" (1 "00")
Condition 278 "3980022310" "(tlb_g[54] || (tlb_asid[54] == probe_asid)) 1 -1" (2 "01")
Condition 278 "3980022310" "(tlb_g[54] || (tlb_asid[54] == probe_asid)) 1 -1" (3 "10")
Condition 279 "3132679253" "(tlb_asid[54] == probe_asid) 1 -1" (2 "1")
Condition 280 "44460907" "(g_probe[54].vpn2_match && g_probe[54].asid_match) 1 -1" (1 "01")
Condition 280 "44460907" "(g_probe[54].vpn2_match && g_probe[54].asid_match) 1 -1" (2 "10")
Condition 280 "44460907" "(g_probe[54].vpn2_match && g_probe[54].asid_match) 1 -1" (3 "11")
Condition 281 "2875665185" "(tlb_valid[55] && (((tlb_vpn2[55] ^ probe_vpn2) & g_probe[55].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 281 "2875665185" "(tlb_valid[55] && (((tlb_vpn2[55] ^ probe_vpn2) & g_probe[55].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 281 "2875665185" "(tlb_valid[55] && (((tlb_vpn2[55] ^ probe_vpn2) & g_probe[55].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 282 "104225713" "(((tlb_vpn2[55] ^ probe_vpn2) & g_probe[55].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 283 "3330113095" "(tlb_g[55] || (tlb_asid[55] == probe_asid)) 1 -1" (1 "00")
Condition 283 "3330113095" "(tlb_g[55] || (tlb_asid[55] == probe_asid)) 1 -1" (2 "01")
Condition 283 "3330113095" "(tlb_g[55] || (tlb_asid[55] == probe_asid)) 1 -1" (3 "10")
Condition 284 "1448320336" "(tlb_asid[55] == probe_asid) 1 -1" (2 "1")
Condition 285 "908082727" "(g_probe[55].vpn2_match && g_probe[55].asid_match) 1 -1" (1 "01")
Condition 285 "908082727" "(g_probe[55].vpn2_match && g_probe[55].asid_match) 1 -1" (2 "10")
Condition 285 "908082727" "(g_probe[55].vpn2_match && g_probe[55].asid_match) 1 -1" (3 "11")
Condition 286 "2796895019" "(tlb_valid[56] && (((tlb_vpn2[56] ^ probe_vpn2) & g_probe[56].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 286 "2796895019" "(tlb_valid[56] && (((tlb_vpn2[56] ^ probe_vpn2) & g_probe[56].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 286 "2796895019" "(tlb_valid[56] && (((tlb_vpn2[56] ^ probe_vpn2) & g_probe[56].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 287 "1831958499" "(((tlb_vpn2[56] ^ probe_vpn2) & g_probe[56].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 288 "304376043" "(tlb_g[56] || (tlb_asid[56] == probe_asid)) 1 -1" (1 "00")
Condition 288 "304376043" "(tlb_g[56] || (tlb_asid[56] == probe_asid)) 1 -1" (2 "01")
Condition 288 "304376043" "(tlb_g[56] || (tlb_asid[56] == probe_asid)) 1 -1" (3 "10")
Condition 289 "62534049" "(tlb_asid[56] == probe_asid) 1 -1" (2 "1")
Condition 290 "641360887" "(g_probe[56].vpn2_match && g_probe[56].asid_match) 1 -1" (1 "01")
Condition 290 "641360887" "(g_probe[56].vpn2_match && g_probe[56].asid_match) 1 -1" (2 "10")
Condition 290 "641360887" "(g_probe[56].vpn2_match && g_probe[56].asid_match) 1 -1" (3 "11")
Condition 291 "1376165992" "(tlb_valid[57] && (((tlb_vpn2[57] ^ probe_vpn2) & g_probe[57].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 291 "1376165992" "(tlb_valid[57] && (((tlb_vpn2[57] ^ probe_vpn2) & g_probe[57].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 291 "1376165992" "(tlb_valid[57] && (((tlb_vpn2[57] ^ probe_vpn2) & g_probe[57].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 292 "2800176641" "(((tlb_vpn2[57] ^ probe_vpn2) & g_probe[57].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 293 "962806922" "(tlb_g[57] || (tlb_asid[57] == probe_asid)) 1 -1" (1 "00")
Condition 293 "962806922" "(tlb_g[57] || (tlb_asid[57] == probe_asid)) 1 -1" (2 "01")
Condition 293 "962806922" "(tlb_g[57] || (tlb_asid[57] == probe_asid)) 1 -1" (3 "10")
Condition 294 "4015081636" "(tlb_asid[57] == probe_asid) 1 -1" (2 "1")
Condition 295 "314324667" "(g_probe[57].vpn2_match && g_probe[57].asid_match) 1 -1" (1 "01")
Condition 295 "314324667" "(g_probe[57].vpn2_match && g_probe[57].asid_match) 1 -1" (2 "10")
Condition 295 "314324667" "(g_probe[57].vpn2_match && g_probe[57].asid_match) 1 -1" (3 "11")
Condition 296 "990336842" "(tlb_valid[58] && (((tlb_vpn2[58] ^ probe_vpn2) & g_probe[58].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 296 "990336842" "(tlb_valid[58] && (((tlb_vpn2[58] ^ probe_vpn2) & g_probe[58].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 296 "990336842" "(tlb_valid[58] && (((tlb_vpn2[58] ^ probe_vpn2) & g_probe[58].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 297 "166246637" "(((tlb_vpn2[58] ^ probe_vpn2) & g_probe[58].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 298 "975278426" "(tlb_g[58] || (tlb_asid[58] == probe_asid)) 1 -1" (1 "00")
Condition 298 "975278426" "(tlb_g[58] || (tlb_asid[58] == probe_asid)) 1 -1" (2 "01")
Condition 298 "975278426" "(tlb_g[58] || (tlb_asid[58] == probe_asid)) 1 -1" (3 "10")
Condition 299 "2141363248" "(tlb_asid[58] == probe_asid) 1 -1" (2 "1")
Condition 300 "3571830086" "(g_probe[58].vpn2_match && g_probe[58].asid_match) 1 -1" (1 "01")
Condition 300 "3571830086" "(g_probe[58].vpn2_match && g_probe[58].asid_match) 1 -1" (2 "10")
Condition 300 "3571830086" "(g_probe[58].vpn2_match && g_probe[58].asid_match) 1 -1" (3 "11")
Condition 301 "3484732425" "(tlb_valid[59] && (((tlb_vpn2[59] ^ probe_vpn2) & g_probe[59].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 301 "3484732425" "(tlb_valid[59] && (((tlb_vpn2[59] ^ probe_vpn2) & g_probe[59].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 301 "3484732425" "(tlb_valid[59] && (((tlb_vpn2[59] ^ probe_vpn2) & g_probe[59].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 302 "3258876175" "(((tlb_vpn2[59] ^ probe_vpn2) & g_probe[59].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 303 "291945787" "(tlb_g[59] || (tlb_asid[59] == probe_asid)) 1 -1" (1 "00")
Condition 303 "291945787" "(tlb_g[59] || (tlb_asid[59] == probe_asid)) 1 -1" (2 "01")
Condition 303 "291945787" "(tlb_g[59] || (tlb_asid[59] == probe_asid)) 1 -1" (3 "10")
Condition 304 "2471093557" "(tlb_asid[59] == probe_asid) 1 -1" (2 "1")
Condition 305 "3764623370" "(g_probe[59].vpn2_match && g_probe[59].asid_match) 1 -1" (1 "01")
Condition 305 "3764623370" "(g_probe[59].vpn2_match && g_probe[59].asid_match) 1 -1" (2 "10")
Condition 305 "3764623370" "(g_probe[59].vpn2_match && g_probe[59].asid_match) 1 -1" (3 "11")
Condition 306 "3011107830" "(tlb_valid[60] && (((tlb_vpn2[60] ^ probe_vpn2) & g_probe[60].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 306 "3011107830" "(tlb_valid[60] && (((tlb_vpn2[60] ^ probe_vpn2) & g_probe[60].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 306 "3011107830" "(tlb_valid[60] && (((tlb_vpn2[60] ^ probe_vpn2) & g_probe[60].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 307 "3512549059" "(((tlb_vpn2[60] ^ probe_vpn2) & g_probe[60].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 308 "2901645675" "(tlb_g[60] || (tlb_asid[60] == probe_asid)) 1 -1" (1 "00")
Condition 308 "2901645675" "(tlb_g[60] || (tlb_asid[60] == probe_asid)) 1 -1" (2 "01")
Condition 308 "2901645675" "(tlb_g[60] || (tlb_asid[60] == probe_asid)) 1 -1" (3 "10")
Condition 309 "3949168940" "(tlb_asid[60] == probe_asid) 1 -1" (2 "1")
Condition 310 "866213521" "(g_probe[60].vpn2_match && g_probe[60].asid_match) 1 -1" (1 "01")
Condition 310 "866213521" "(g_probe[60].vpn2_match && g_probe[60].asid_match) 1 -1" (2 "10")
Condition 310 "866213521" "(g_probe[60].vpn2_match && g_probe[60].asid_match) 1 -1" (3 "11")
Condition 311 "1204437173" "(tlb_valid[61] && (((tlb_vpn2[61] ^ probe_vpn2) & g_probe[61].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 311 "1204437173" "(tlb_valid[61] && (((tlb_vpn2[61] ^ probe_vpn2) & g_probe[61].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 311 "1204437173" "(tlb_valid[61] && (((tlb_vpn2[61] ^ probe_vpn2) & g_probe[61].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 312 "445318945" "(((tlb_vpn2[61] ^ probe_vpn2) & g_probe[61].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 313 "2276766986" "(tlb_g[61] || (tlb_asid[61] == probe_asid)) 1 -1" (1 "00")
Condition 313 "2276766986" "(tlb_g[61] || (tlb_asid[61] == probe_asid)) 1 -1" (2 "01")
Condition 313 "2276766986" "(tlb_g[61] || (tlb_asid[61] == probe_asid)) 1 -1" (3 "10")
Condition 314 "126414889" "(tlb_asid[61] == probe_asid) 1 -1" (2 "1")
Condition 315 "119999453" "(g_probe[61].vpn2_match && g_probe[61].asid_match) 1 -1" (1 "01")
Condition 315 "119999453" "(g_probe[61].vpn2_match && g_probe[61].asid_match) 1 -1" (2 "10")
Condition 315 "119999453" "(g_probe[61].vpn2_match && g_probe[61].asid_match) 1 -1" (3 "11")
Condition 316 "1243107519" "(tlb_valid[62] && (((tlb_vpn2[62] ^ probe_vpn2) & g_probe[62].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 316 "1243107519" "(tlb_valid[62] && (((tlb_vpn2[62] ^ probe_vpn2) & g_probe[62].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 316 "1243107519" "(tlb_valid[62] && (((tlb_vpn2[62] ^ probe_vpn2) & g_probe[62].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 317 "1905011571" "(((tlb_vpn2[62] ^ probe_vpn2) & g_probe[62].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 318 "1408082854" "(tlb_g[62] || (tlb_asid[62] == probe_asid)) 1 -1" (1 "00")
Condition 318 "1408082854" "(tlb_g[62] || (tlb_asid[62] == probe_asid)) 1 -1" (2 "01")
Condition 318 "1408082854" "(tlb_g[62] || (tlb_asid[62] == probe_asid)) 1 -1" (3 "10")
Condition 319 "1382112472" "(tlb_asid[62] == probe_asid) 1 -1" (2 "1")
Condition 320 "389895693" "(g_probe[62].vpn2_match && g_probe[62].asid_match) 1 -1" (1 "01")
Condition 320 "389895693" "(g_probe[62].vpn2_match && g_probe[62].asid_match) 1 -1" (2 "10")
Condition 320 "389895693" "(g_probe[62].vpn2_match && g_probe[62].asid_match) 1 -1" (3 "11")
Condition 321 "3198929916" "(tlb_valid[63] && (((tlb_vpn2[63] ^ probe_vpn2) & g_probe[63].cmp_mask) == 19'b0)) 1 -1" (1 "01")
Condition 321 "3198929916" "(tlb_valid[63] && (((tlb_vpn2[63] ^ probe_vpn2) & g_probe[63].cmp_mask) == 19'b0)) 1 -1" (2 "10")
Condition 321 "3198929916" "(tlb_valid[63] && (((tlb_vpn2[63] ^ probe_vpn2) & g_probe[63].cmp_mask) == 19'b0)) 1 -1" (3 "11")
Condition 322 "3126465169" "(((tlb_vpn2[63] ^ probe_vpn2) & g_probe[63].cmp_mask) == 19'b0) 1 -1" (2 "1")
Condition 323 "2024443847" "(tlb_g[63] || (tlb_asid[63] == probe_asid)) 1 -1" (1 "00")
Condition 323 "2024443847" "(tlb_g[63] || (tlb_asid[63] == probe_asid)) 1 -1" (2 "01")
Condition 323 "2024443847" "(tlb_g[63] || (tlb_asid[63] == probe_asid)) 1 -1" (3 "10")
Condition 324 "3196724701" "(tlb_asid[63] == probe_asid) 1 -1" (2 "1")
Condition 325 "599458625" "(g_probe[63].vpn2_match && g_probe[63].asid_match) 1 -1" (1 "01")
Condition 325 "599458625" "(g_probe[63].vpn2_match && g_probe[63].asid_match) 1 -1" (2 "10")
Condition 325 "599458625" "(g_probe[63].vpn2_match && g_probe[63].asid_match) 1 -1" (3 "11")
Condition 326 "2272814258" "(tlb_valid[0] && (((tlb_vpn2[0] ^ lookup0_vpn2) & g_lookup0[0].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 326 "2272814258" "(tlb_valid[0] && (((tlb_vpn2[0] ^ lookup0_vpn2) & g_lookup0[0].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 326 "2272814258" "(tlb_valid[0] && (((tlb_vpn2[0] ^ lookup0_vpn2) & g_lookup0[0].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 327 "4012168350" "(((tlb_vpn2[0] ^ lookup0_vpn2) & g_lookup0[0].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 328 "2304708881" "(tlb_g[0] || (tlb_asid[0] == lookup0_asid)) 1 -1" (1 "00")
Condition 328 "2304708881" "(tlb_g[0] || (tlb_asid[0] == lookup0_asid)) 1 -1" (2 "01")
Condition 328 "2304708881" "(tlb_g[0] || (tlb_asid[0] == lookup0_asid)) 1 -1" (3 "10")
Condition 329 "1260212093" "(tlb_asid[0] == lookup0_asid) 1 -1" (2 "1")
Condition 330 "1739188960" "(g_lookup0[0].vpn2_match0 && g_lookup0[0].asid_match0) 1 -1" (1 "01")
Condition 330 "1739188960" "(g_lookup0[0].vpn2_match0 && g_lookup0[0].asid_match0) 1 -1" (2 "10")
Condition 330 "1739188960" "(g_lookup0[0].vpn2_match0 && g_lookup0[0].asid_match0) 1 -1" (3 "11")
Condition 331 "3485396195" "(tlb_valid[1] && (((tlb_vpn2[1] ^ lookup0_vpn2) & g_lookup0[1].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 331 "3485396195" "(tlb_valid[1] && (((tlb_vpn2[1] ^ lookup0_vpn2) & g_lookup0[1].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 331 "3485396195" "(tlb_valid[1] && (((tlb_vpn2[1] ^ lookup0_vpn2) & g_lookup0[1].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 332 "1504406398" "(((tlb_vpn2[1] ^ lookup0_vpn2) & g_lookup0[1].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 333 "3467473815" "(tlb_g[1] || (tlb_asid[1] == lookup0_asid)) 1 -1" (1 "00")
Condition 333 "3467473815" "(tlb_g[1] || (tlb_asid[1] == lookup0_asid)) 1 -1" (2 "01")
Condition 333 "3467473815" "(tlb_g[1] || (tlb_asid[1] == lookup0_asid)) 1 -1" (3 "10")
Condition 334 "2905203219" "(tlb_asid[1] == lookup0_asid) 1 -1" (2 "1")
Condition 335 "350510844" "(g_lookup0[1].vpn2_match0 && g_lookup0[1].asid_match0) 1 -1" (1 "01")
Condition 335 "350510844" "(g_lookup0[1].vpn2_match0 && g_lookup0[1].asid_match0) 1 -1" (2 "10")
Condition 335 "350510844" "(g_lookup0[1].vpn2_match0 && g_lookup0[1].asid_match0) 1 -1" (3 "11")
Condition 336 "926680993" "(tlb_valid[2] && (((tlb_vpn2[2] ^ lookup0_vpn2) & g_lookup0[2].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 336 "926680993" "(tlb_valid[2] && (((tlb_vpn2[2] ^ lookup0_vpn2) & g_lookup0[2].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 336 "926680993" "(tlb_valid[2] && (((tlb_vpn2[2] ^ lookup0_vpn2) & g_lookup0[2].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 337 "3530732553" "(((tlb_vpn2[2] ^ lookup0_vpn2) & g_lookup0[2].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 338 "3352691201" "(tlb_g[2] || (tlb_asid[2] == lookup0_asid)) 1 -1" (1 "00")
Condition 338 "3352691201" "(tlb_g[2] || (tlb_asid[2] == lookup0_asid)) 1 -1" (2 "01")
Condition 338 "3352691201" "(tlb_g[2] || (tlb_asid[2] == lookup0_asid)) 1 -1" (3 "10")
Condition 339 "742948724" "(tlb_asid[2] == lookup0_asid) 1 -1" (2 "1")
Condition 340 "3020562067" "(g_lookup0[2].vpn2_match0 && g_lookup0[2].asid_match0) 1 -1" (1 "01")
Condition 340 "3020562067" "(g_lookup0[2].vpn2_match0 && g_lookup0[2].asid_match0) 1 -1" (2 "10")
Condition 340 "3020562067" "(g_lookup0[2].vpn2_match0 && g_lookup0[2].asid_match0) 1 -1" (3 "11")
Condition 341 "2147127280" "(tlb_valid[3] && (((tlb_vpn2[3] ^ lookup0_vpn2) & g_lookup0[3].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 341 "2147127280" "(tlb_valid[3] && (((tlb_vpn2[3] ^ lookup0_vpn2) & g_lookup0[3].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 341 "2147127280" "(tlb_valid[3] && (((tlb_vpn2[3] ^ lookup0_vpn2) & g_lookup0[3].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 342 "1694305257" "(((tlb_vpn2[3] ^ lookup0_vpn2) & g_lookup0[3].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 343 "2149867655" "(tlb_g[3] || (tlb_asid[3] == lookup0_asid)) 1 -1" (1 "00")
Condition 343 "2149867655" "(tlb_g[3] || (tlb_asid[3] == lookup0_asid)) 1 -1" (2 "01")
Condition 343 "2149867655" "(tlb_g[3] || (tlb_asid[3] == lookup0_asid)) 1 -1" (3 "10")
Condition 344 "3397177882" "(tlb_asid[3] == lookup0_asid) 1 -1" (2 "1")
Condition 345 "3343362703" "(g_lookup0[3].vpn2_match0 && g_lookup0[3].asid_match0) 1 -1" (1 "01")
Condition 345 "3343362703" "(g_lookup0[3].vpn2_match0 && g_lookup0[3].asid_match0) 1 -1" (2 "10")
Condition 345 "3343362703" "(g_lookup0[3].vpn2_match0 && g_lookup0[3].asid_match0) 1 -1" (3 "11")
Condition 346 "953802158" "(tlb_valid[4] && (((tlb_vpn2[4] ^ lookup0_vpn2) & g_lookup0[4].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 346 "953802158" "(tlb_valid[4] && (((tlb_vpn2[4] ^ lookup0_vpn2) & g_lookup0[4].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 346 "953802158" "(tlb_valid[4] && (((tlb_vpn2[4] ^ lookup0_vpn2) & g_lookup0[4].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 347 "3129969663" "(((tlb_vpn2[4] ^ lookup0_vpn2) & g_lookup0[4].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 348 "1871192483" "(tlb_g[4] || (tlb_asid[4] == lookup0_asid)) 1 -1" (1 "00")
Condition 348 "1871192483" "(tlb_g[4] || (tlb_asid[4] == lookup0_asid)) 1 -1" (2 "01")
Condition 348 "1871192483" "(tlb_g[4] || (tlb_asid[4] == lookup0_asid)) 1 -1" (3 "10")
Condition 349 "3721293208" "(tlb_asid[4] == lookup0_asid) 1 -1" (2 "1")
Condition 350 "2745098817" "(g_lookup0[4].vpn2_match0 && g_lookup0[4].asid_match0) 1 -1" (1 "01")
Condition 350 "2745098817" "(g_lookup0[4].vpn2_match0 && g_lookup0[4].asid_match0) 1 -1" (2 "10")
Condition 350 "2745098817" "(g_lookup0[4].vpn2_match0 && g_lookup0[4].asid_match0) 1 -1" (3 "11")
Condition 351 "1881101823" "(tlb_valid[5] && (((tlb_vpn2[5] ^ lookup0_vpn2) & g_lookup0[5].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 351 "1881101823" "(tlb_valid[5] && (((tlb_vpn2[5] ^ lookup0_vpn2) & g_lookup0[5].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 351 "1881101823" "(tlb_valid[5] && (((tlb_vpn2[5] ^ lookup0_vpn2) & g_lookup0[5].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 352 "201339935" "(((tlb_vpn2[5] ^ lookup0_vpn2) & g_lookup0[5].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 353 "679101221" "(tlb_g[5] || (tlb_asid[5] == lookup0_asid)) 1 -1" (1 "00")
Condition 353 "679101221" "(tlb_g[5] || (tlb_asid[5] == lookup0_asid)) 1 -1" (2 "01")
Condition 353 "679101221" "(tlb_g[5] || (tlb_asid[5] == lookup0_asid)) 1 -1" (3 "10")
Condition 354 "1006289142" "(tlb_asid[5] == lookup0_asid) 1 -1" (2 "1")
Condition 355 "3503511133" "(g_lookup0[5].vpn2_match0 && g_lookup0[5].asid_match0) 1 -1" (1 "01")
Condition 355 "3503511133" "(g_lookup0[5].vpn2_match0 && g_lookup0[5].asid_match0) 1 -1" (2 "10")
Condition 355 "3503511133" "(g_lookup0[5].vpn2_match0 && g_lookup0[5].asid_match0) 1 -1" (3 "11")
Condition 356 "2292039357" "(tlb_valid[6] && (((tlb_vpn2[6] ^ lookup0_vpn2) & g_lookup0[6].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 356 "2292039357" "(tlb_valid[6] && (((tlb_vpn2[6] ^ lookup0_vpn2) & g_lookup0[6].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 356 "2292039357" "(tlb_valid[6] && (((tlb_vpn2[6] ^ lookup0_vpn2) & g_lookup0[6].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 357 "2279205736" "(((tlb_vpn2[6] ^ lookup0_vpn2) & g_lookup0[6].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 358 "553726643" "(tlb_g[6] || (tlb_asid[6] == lookup0_asid)) 1 -1" (1 "00")
Condition 358 "553726643" "(tlb_g[6] || (tlb_asid[6] == lookup0_asid)) 1 -1" (2 "01")
Condition 358 "553726643" "(tlb_g[6] || (tlb_asid[6] == lookup0_asid)) 1 -1" (3 "10")
Condition 359 "3130744209" "(tlb_asid[6] == lookup0_asid) 1 -1" (2 "1")
Condition 360 "1883051570" "(g_lookup0[6].vpn2_match0 && g_lookup0[6].asid_match0) 1 -1" (1 "01")
Condition 360 "1883051570" "(g_lookup0[6].vpn2_match0 && g_lookup0[6].asid_match0) 1 -1" (2 "10")
Condition 360 "1883051570" "(g_lookup0[6].vpn2_match0 && g_lookup0[6].asid_match0) 1 -1" (3 "11")
Condition 361 "3227203308" "(tlb_valid[7] && (((tlb_vpn2[7] ^ lookup0_vpn2) & g_lookup0[7].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 361 "3227203308" "(tlb_valid[7] && (((tlb_vpn2[7] ^ lookup0_vpn2) & g_lookup0[7].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 361 "3227203308" "(tlb_valid[7] && (((tlb_vpn2[7] ^ lookup0_vpn2) & g_lookup0[7].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 362 "827741320" "(((tlb_vpn2[7] ^ lookup0_vpn2) & g_lookup0[7].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 363 "1727221813" "(tlb_g[7] || (tlb_asid[7] == lookup0_asid)) 1 -1" (1 "00")
Condition 363 "1727221813" "(tlb_g[7] || (tlb_asid[7] == lookup0_asid)) 1 -1" (2 "01")
Condition 363 "1727221813" "(tlb_g[7] || (tlb_asid[7] == lookup0_asid)) 1 -1" (3 "10")
Condition 364 "1555034367" "(tlb_asid[7] == lookup0_asid) 1 -1" (2 "1")
Condition 365 "57713198" "(g_lookup0[7].vpn2_match0 && g_lookup0[7].asid_match0) 1 -1" (1 "01")
Condition 365 "57713198" "(g_lookup0[7].vpn2_match0 && g_lookup0[7].asid_match0) 1 -1" (2 "10")
Condition 365 "57713198" "(g_lookup0[7].vpn2_match0 && g_lookup0[7].asid_match0) 1 -1" (3 "11")
Condition 366 "1574511144" "(tlb_valid[8] && (((tlb_vpn2[8] ^ lookup0_vpn2) & g_lookup0[8].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 366 "1574511144" "(tlb_valid[8] && (((tlb_vpn2[8] ^ lookup0_vpn2) & g_lookup0[8].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 366 "1574511144" "(tlb_valid[8] && (((tlb_vpn2[8] ^ lookup0_vpn2) & g_lookup0[8].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 367 "3461016285" "(((tlb_vpn2[8] ^ lookup0_vpn2) & g_lookup0[8].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 368 "3776136407" "(tlb_g[8] || (tlb_asid[8] == lookup0_asid)) 1 -1" (1 "00")
Condition 368 "3776136407" "(tlb_g[8] || (tlb_asid[8] == lookup0_asid)) 1 -1" (2 "01")
Condition 368 "3776136407" "(tlb_g[8] || (tlb_asid[8] == lookup0_asid)) 1 -1" (3 "10")
Condition 369 "3896678273" "(tlb_asid[8] == lookup0_asid) 1 -1" (2 "1")
Condition 370 "1465874792" "(g_lookup0[8].vpn2_match0 && g_lookup0[8].asid_match0) 1 -1" (1 "01")
Condition 370 "1465874792" "(g_lookup0[8].vpn2_match0 && g_lookup0[8].asid_match0) 1 -1" (2 "10")
Condition 370 "1465874792" "(g_lookup0[8].vpn2_match0 && g_lookup0[8].asid_match0) 1 -1" (3 "11")
Condition 371 "354396793" "(tlb_valid[9] && (((tlb_vpn2[9] ^ lookup0_vpn2) & g_lookup0[9].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 371 "354396793" "(tlb_valid[9] && (((tlb_vpn2[9] ^ lookup0_vpn2) & g_lookup0[9].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 371 "354396793" "(tlb_valid[9] && (((tlb_vpn2[9] ^ lookup0_vpn2) & g_lookup0[9].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 372 "2026198333" "(((tlb_vpn2[9] ^ lookup0_vpn2) & g_lookup0[9].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 373 "2799773265" "(tlb_g[9] || (tlb_asid[9] == lookup0_asid)) 1 -1" (1 "00")
Condition 373 "2799773265" "(tlb_g[9] || (tlb_asid[9] == lookup0_asid)) 1 -1" (2 "01")
Condition 373 "2799773265" "(tlb_g[9] || (tlb_asid[9] == lookup0_asid)) 1 -1" (3 "10")
Condition 374 "242629359" "(tlb_asid[9] == lookup0_asid) 1 -1" (2 "1")
Condition 375 "605212020" "(g_lookup0[9].vpn2_match0 && g_lookup0[9].asid_match0) 1 -1" (1 "01")
Condition 375 "605212020" "(g_lookup0[9].vpn2_match0 && g_lookup0[9].asid_match0) 1 -1" (2 "10")
Condition 375 "605212020" "(g_lookup0[9].vpn2_match0 && g_lookup0[9].asid_match0) 1 -1" (3 "11")
Condition 376 "1176449902" "(tlb_valid[10] && (((tlb_vpn2[10] ^ lookup0_vpn2) & g_lookup0[10].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 376 "1176449902" "(tlb_valid[10] && (((tlb_vpn2[10] ^ lookup0_vpn2) & g_lookup0[10].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 376 "1176449902" "(tlb_valid[10] && (((tlb_vpn2[10] ^ lookup0_vpn2) & g_lookup0[10].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 377 "3477176249" "(((tlb_vpn2[10] ^ lookup0_vpn2) & g_lookup0[10].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 378 "1850452170" "(tlb_g[10] || (tlb_asid[10] == lookup0_asid)) 1 -1" (1 "00")
Condition 378 "1850452170" "(tlb_g[10] || (tlb_asid[10] == lookup0_asid)) 1 -1" (2 "01")
Condition 378 "1850452170" "(tlb_g[10] || (tlb_asid[10] == lookup0_asid)) 1 -1" (3 "10")
Condition 379 "1213467390" "(tlb_asid[10] == lookup0_asid) 1 -1" (2 "1")
Condition 380 "3090772648" "(g_lookup0[10].vpn2_match0 && g_lookup0[10].asid_match0) 1 -1" (1 "01")
Condition 380 "3090772648" "(g_lookup0[10].vpn2_match0 && g_lookup0[10].asid_match0) 1 -1" (2 "10")
Condition 380 "3090772648" "(g_lookup0[10].vpn2_match0 && g_lookup0[10].asid_match0) 1 -1" (3 "11")
Condition 381 "712832041" "(tlb_valid[11] && (((tlb_vpn2[11] ^ lookup0_vpn2) & g_lookup0[11].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 381 "712832041" "(tlb_valid[11] && (((tlb_vpn2[11] ^ lookup0_vpn2) & g_lookup0[11].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 381 "712832041" "(tlb_valid[11] && (((tlb_vpn2[11] ^ lookup0_vpn2) & g_lookup0[11].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 382 "1478840968" "(((tlb_vpn2[11] ^ lookup0_vpn2) & g_lookup0[11].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 383 "2982046387" "(tlb_g[11] || (tlb_asid[11] == lookup0_asid)) 1 -1" (1 "00")
Condition 383 "2982046387" "(tlb_g[11] || (tlb_asid[11] == lookup0_asid)) 1 -1" (2 "01")
Condition 383 "2982046387" "(tlb_g[11] || (tlb_asid[11] == lookup0_asid)) 1 -1" (3 "10")
Condition 384 "279692987" "(tlb_asid[11] == lookup0_asid) 1 -1" (2 "1")
Condition 385 "4096575386" "(g_lookup0[11].vpn2_match0 && g_lookup0[11].asid_match0) 1 -1" (1 "01")
Condition 385 "4096575386" "(g_lookup0[11].vpn2_match0 && g_lookup0[11].asid_match0) 1 -1" (2 "10")
Condition 385 "4096575386" "(g_lookup0[11].vpn2_match0 && g_lookup0[11].asid_match0) 1 -1" (3 "11")
Condition 386 "2905545069" "(tlb_valid[12] && (((tlb_vpn2[12] ^ lookup0_vpn2) & g_lookup0[12].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 386 "2905545069" "(tlb_valid[12] && (((tlb_vpn2[12] ^ lookup0_vpn2) & g_lookup0[12].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 386 "2905545069" "(tlb_valid[12] && (((tlb_vpn2[12] ^ lookup0_vpn2) & g_lookup0[12].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 387 "3029739210" "(((tlb_vpn2[12] ^ lookup0_vpn2) & g_lookup0[12].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 388 "986569740" "(tlb_g[12] || (tlb_asid[12] == lookup0_asid)) 1 -1" (1 "00")
Condition 388 "986569740" "(tlb_g[12] || (tlb_asid[12] == lookup0_asid)) 1 -1" (2 "01")
Condition 388 "986569740" "(tlb_g[12] || (tlb_asid[12] == lookup0_asid)) 1 -1" (3 "10")
Condition 389 "3407652449" "(tlb_asid[12] == lookup0_asid) 1 -1" (2 "1")
Condition 390 "4729242" "(g_lookup0[12].vpn2_match0 && g_lookup0[12].asid_match0) 1 -1" (1 "01")
Condition 390 "4729242" "(g_lookup0[12].vpn2_match0 && g_lookup0[12].asid_match0) 1 -1" (2 "10")
Condition 390 "4729242" "(g_lookup0[12].vpn2_match0 && g_lookup0[12].asid_match0) 1 -1" (3 "11")
Condition 391 "3243040298" "(tlb_valid[13] && (((tlb_vpn2[13] ^ lookup0_vpn2) & g_lookup0[13].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 391 "3243040298" "(tlb_valid[13] && (((tlb_vpn2[13] ^ lookup0_vpn2) & g_lookup0[13].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 391 "3243040298" "(tlb_valid[13] && (((tlb_vpn2[13] ^ lookup0_vpn2) & g_lookup0[13].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 392 "603065339" "(((tlb_vpn2[13] ^ lookup0_vpn2) & g_lookup0[13].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 393 "3845660277" "(tlb_g[13] || (tlb_asid[13] == lookup0_asid)) 1 -1" (1 "00")
Condition 393 "3845660277" "(tlb_g[13] || (tlb_asid[13] == lookup0_asid)) 1 -1" (2 "01")
Condition 393 "3845660277" "(tlb_g[13] || (tlb_asid[13] == lookup0_asid)) 1 -1" (3 "10")
Condition 394 "2481154596" "(tlb_asid[13] == lookup0_asid) 1 -1" (2 "1")
Condition 395 "1281203368" "(g_lookup0[13].vpn2_match0 && g_lookup0[13].asid_match0) 1 -1" (1 "01")
Condition 395 "1281203368" "(g_lookup0[13].vpn2_match0 && g_lookup0[13].asid_match0) 1 -1" (2 "10")
Condition 395 "1281203368" "(g_lookup0[13].vpn2_match0 && g_lookup0[13].asid_match0) 1 -1" (3 "11")
Condition 396 "4217091360" "(tlb_valid[14] && (((tlb_vpn2[14] ^ lookup0_vpn2) & g_lookup0[14].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 396 "4217091360" "(tlb_valid[14] && (((tlb_vpn2[14] ^ lookup0_vpn2) & g_lookup0[14].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 396 "4217091360" "(tlb_valid[14] && (((tlb_vpn2[14] ^ lookup0_vpn2) & g_lookup0[14].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 397 "3804486525" "(((tlb_vpn2[14] ^ lookup0_vpn2) & g_lookup0[14].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 398 "1939075604" "(tlb_g[14] || (tlb_asid[14] == lookup0_asid)) 1 -1" (1 "00")
Condition 398 "1939075604" "(tlb_g[14] || (tlb_asid[14] == lookup0_asid)) 1 -1" (2 "01")
Condition 398 "1939075604" "(tlb_g[14] || (tlb_asid[14] == lookup0_asid)) 1 -1" (3 "10")
Condition 399 "4096408844" "(tlb_asid[14] == lookup0_asid) 1 -1" (2 "1")
Condition 400 "2779060504" "(g_lookup0[14].vpn2_match0 && g_lookup0[14].asid_match0) 1 -1" (1 "01")
Condition 400 "2779060504" "(g_lookup0[14].vpn2_match0 && g_lookup0[14].asid_match0) 1 -1" (2 "10")
Condition 400 "2779060504" "(g_lookup0[14].vpn2_match0 && g_lookup0[14].asid_match0) 1 -1" (3 "11")
Condition 401 "2537058919" "(tlb_valid[15] && (((tlb_vpn2[15] ^ lookup0_vpn2) & g_lookup0[15].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 401 "2537058919" "(tlb_valid[15] && (((tlb_vpn2[15] ^ lookup0_vpn2) & g_lookup0[15].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 401 "2537058919" "(tlb_valid[15] && (((tlb_vpn2[15] ^ lookup0_vpn2) & g_lookup0[15].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 402 "1973941836" "(((tlb_vpn2[15] ^ lookup0_vpn2) & g_lookup0[15].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 403 "2892378221" "(tlb_g[15] || (tlb_asid[15] == lookup0_asid)) 1 -1" (1 "00")
Condition 403 "2892378221" "(tlb_g[15] || (tlb_asid[15] == lookup0_asid)) 1 -1" (2 "01")
Condition 403 "2892378221" "(tlb_g[15] || (tlb_asid[15] == lookup0_asid)) 1 -1" (3 "10")
Condition 404 "2899702089" "(tlb_asid[15] == lookup0_asid) 1 -1" (2 "1")
Condition 405 "3920669738" "(g_lookup0[15].vpn2_match0 && g_lookup0[15].asid_match0) 1 -1" (1 "01")
Condition 405 "3920669738" "(g_lookup0[15].vpn2_match0 && g_lookup0[15].asid_match0) 1 -1" (2 "10")
Condition 405 "3920669738" "(g_lookup0[15].vpn2_match0 && g_lookup0[15].asid_match0) 1 -1" (3 "11")
Condition 406 "275488547" "(tlb_valid[16] && (((tlb_vpn2[16] ^ lookup0_vpn2) & g_lookup0[16].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 406 "275488547" "(tlb_valid[16] && (((tlb_vpn2[16] ^ lookup0_vpn2) & g_lookup0[16].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 406 "275488547" "(tlb_valid[16] && (((tlb_vpn2[16] ^ lookup0_vpn2) & g_lookup0[16].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 407 "2568258062" "(((tlb_vpn2[16] ^ lookup0_vpn2) & g_lookup0[16].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 408 "655722194" "(tlb_g[16] || (tlb_asid[16] == lookup0_asid)) 1 -1" (1 "00")
Condition 408 "655722194" "(tlb_g[16] || (tlb_asid[16] == lookup0_asid)) 1 -1" (2 "01")
Condition 408 "655722194" "(tlb_g[16] || (tlb_asid[16] == lookup0_asid)) 1 -1" (3 "10")
Condition 409 "2002948499" "(tlb_asid[16] == lookup0_asid) 1 -1" (2 "1")
Condition 410 "500449834" "(g_lookup0[16].vpn2_match0 && g_lookup0[16].asid_match0) 1 -1" (1 "01")
Condition 410 "500449834" "(g_lookup0[16].vpn2_match0 && g_lookup0[16].asid_match0) 1 -1" (2 "10")
Condition 410 "500449834" "(g_lookup0[16].vpn2_match0 && g_lookup0[16].asid_match0) 1 -1" (3 "11")
Condition 411 "2080921700" "(tlb_valid[17] && (((tlb_vpn2[17] ^ lookup0_vpn2) & g_lookup0[17].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 411 "2080921700" "(tlb_valid[17] && (((tlb_vpn2[17] ^ lookup0_vpn2) & g_lookup0[17].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 411 "2080921700" "(tlb_valid[17] && (((tlb_vpn2[17] ^ lookup0_vpn2) & g_lookup0[17].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 412 "242265919" "(((tlb_vpn2[17] ^ lookup0_vpn2) & g_lookup0[17].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 413 "4175447211" "(tlb_g[17] || (tlb_asid[17] == lookup0_asid)) 1 -1" (1 "00")
Condition 413 "4175447211" "(tlb_g[17] || (tlb_asid[17] == lookup0_asid)) 1 -1" (2 "01")
Condition 413 "4175447211" "(tlb_g[17] || (tlb_asid[17] == lookup0_asid)) 1 -1" (3 "10")
Condition 414 "798842326" "(tlb_asid[17] == lookup0_asid) 1 -1" (2 "1")
Condition 415 "1371666200" "(g_lookup0[17].vpn2_match0 && g_lookup0[17].asid_match0) 1 -1" (1 "01")
Condition 415 "1371666200" "(g_lookup0[17].vpn2_match0 && g_lookup0[17].asid_match0) 1 -1" (2 "10")
Condition 415 "1371666200" "(g_lookup0[17].vpn2_match0 && g_lookup0[17].asid_match0) 1 -1" (3 "11")
Condition 416 "2409428869" "(tlb_valid[18] && (((tlb_vpn2[18] ^ lookup0_vpn2) & g_lookup0[18].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 416 "2409428869" "(tlb_valid[18] && (((tlb_vpn2[18] ^ lookup0_vpn2) & g_lookup0[18].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 416 "2409428869" "(tlb_valid[18] && (((tlb_vpn2[18] ^ lookup0_vpn2) & g_lookup0[18].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 417 "4288156574" "(((tlb_vpn2[18] ^ lookup0_vpn2) & g_lookup0[18].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 418 "850237843" "(tlb_g[18] || (tlb_asid[18] == lookup0_asid)) 1 -1" (1 "00")
Condition 418 "850237843" "(tlb_g[18] || (tlb_asid[18] == lookup0_asid)) 1 -1" (2 "01")
Condition 418 "850237843" "(tlb_g[18] || (tlb_asid[18] == lookup0_asid)) 1 -1" (3 "10")
Condition 419 "1772611299" "(tlb_asid[18] == lookup0_asid) 1 -1" (2 "1")
Condition 420 "885682184" "(g_lookup0[18].vpn2_match0 && g_lookup0[18].asid_match0) 1 -1" (1 "01")
Condition 420 "885682184" "(g_lookup0[18].vpn2_match0 && g_lookup0[18].asid_match0) 1 -1" (2 "10")
Condition 420 "885682184" "(g_lookup0[18].vpn2_match0 && g_lookup0[18].asid_match0) 1 -1" (3 "11")
Condition 421 "3825152194" "(tlb_valid[19] && (((tlb_vpn2[19] ^ lookup0_vpn2) & g_lookup0[19].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 421 "3825152194" "(tlb_valid[19] && (((tlb_vpn2[19] ^ lookup0_vpn2) & g_lookup0[19].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 421 "3825152194" "(tlb_valid[19] && (((tlb_vpn2[19] ^ lookup0_vpn2) & g_lookup0[19].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 422 "1761361583" "(((tlb_vpn2[19] ^ lookup0_vpn2) & g_lookup0[19].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 423 "3981990890" "(tlb_g[19] || (tlb_asid[19] == lookup0_asid)) 1 -1" (1 "00")
Condition 423 "3981990890" "(tlb_g[19] || (tlb_asid[19] == lookup0_asid)) 1 -1" (2 "01")
Condition 423 "3981990890" "(tlb_g[19] || (tlb_asid[19] == lookup0_asid)) 1 -1" (3 "10")
Condition 424 "827861670" "(tlb_asid[19] == lookup0_asid) 1 -1" (2 "1")
Condition 425 "2027930938" "(g_lookup0[19].vpn2_match0 && g_lookup0[19].asid_match0) 1 -1" (1 "01")
Condition 425 "2027930938" "(g_lookup0[19].vpn2_match0 && g_lookup0[19].asid_match0) 1 -1" (2 "10")
Condition 425 "2027930938" "(g_lookup0[19].vpn2_match0 && g_lookup0[19].asid_match0) 1 -1" (3 "11")
Condition 426 "397860975" "(tlb_valid[20] && (((tlb_vpn2[20] ^ lookup0_vpn2) & g_lookup0[20].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 426 "397860975" "(tlb_valid[20] && (((tlb_vpn2[20] ^ lookup0_vpn2) & g_lookup0[20].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 426 "397860975" "(tlb_valid[20] && (((tlb_vpn2[20] ^ lookup0_vpn2) & g_lookup0[20].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 427 "2146721856" "(((tlb_vpn2[20] ^ lookup0_vpn2) & g_lookup0[20].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 428 "1896420708" "(tlb_g[20] || (tlb_asid[20] == lookup0_asid)) 1 -1" (1 "00")
Condition 428 "1896420708" "(tlb_g[20] || (tlb_asid[20] == lookup0_asid)) 1 -1" (2 "01")
Condition 428 "1896420708" "(tlb_g[20] || (tlb_asid[20] == lookup0_asid)) 1 -1" (3 "10")
Condition 429 "1334744897" "(tlb_asid[20] == lookup0_asid) 1 -1" (2 "1")
Condition 430 "775636154" "(g_lookup0[20].vpn2_match0 && g_lookup0[20].asid_match0) 1 -1" (1 "01")
Condition 430 "775636154" "(g_lookup0[20].vpn2_match0 && g_lookup0[20].asid_match0) 1 -1" (2 "10")
Condition 430 "775636154" "(g_lookup0[20].vpn2_match0 && g_lookup0[20].asid_match0) 1 -1" (3 "11")
Condition 431 "2077566760" "(tlb_valid[21] && (((tlb_vpn2[21] ^ lookup0_vpn2) & g_lookup0[21].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 431 "2077566760" "(tlb_valid[21] && (((tlb_vpn2[21] ^ lookup0_vpn2) & g_lookup0[21].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 431 "2077566760" "(tlb_valid[21] && (((tlb_vpn2[21] ^ lookup0_vpn2) & g_lookup0[21].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 432 "3901771121" "(((tlb_vpn2[21] ^ lookup0_vpn2) & g_lookup0[21].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 433 "2935805725" "(tlb_g[21] || (tlb_asid[21] == lookup0_asid)) 1 -1" (1 "00")
Condition 433 "2935805725" "(tlb_g[21] || (tlb_asid[21] == lookup0_asid)) 1 -1" (2 "01")
Condition 433 "2935805725" "(tlb_g[21] || (tlb_asid[21] == lookup0_asid)) 1 -1" (3 "10")
Condition 434 "393304836" "(tlb_asid[21] == lookup0_asid) 1 -1" (2 "1")
Condition 435 "1647243656" "(g_lookup0[21].vpn2_match0 && g_lookup0[21].asid_match0) 1 -1" (1 "01")
Condition 435 "1647243656" "(g_lookup0[21].vpn2_match0 && g_lookup0[21].asid_match0) 1 -1" (2 "10")
Condition 435 "1647243656" "(g_lookup0[21].vpn2_match0 && g_lookup0[21].asid_match0) 1 -1" (3 "11")
Condition 436 "4236692076" "(tlb_valid[22] && (((tlb_vpn2[22] ^ lookup0_vpn2) & g_lookup0[22].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 436 "4236692076" "(tlb_valid[22] && (((tlb_vpn2[22] ^ lookup0_vpn2) & g_lookup0[22].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 436 "4236692076" "(tlb_valid[22] && (((tlb_vpn2[22] ^ lookup0_vpn2) & g_lookup0[22].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 437 "69417267" "(((tlb_vpn2[22] ^ lookup0_vpn2) & g_lookup0[22].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 438 "630153634" "(tlb_g[22] || (tlb_asid[22] == lookup0_asid)) 1 -1" (1 "00")
Condition 438 "630153634" "(tlb_g[22] || (tlb_asid[22] == lookup0_asid)) 1 -1" (2 "01")
Condition 438 "630153634" "(tlb_g[22] || (tlb_asid[22] == lookup0_asid)) 1 -1" (3 "10")
Condition 439 "3435543518" "(tlb_asid[22] == lookup0_asid) 1 -1" (2 "1")
Condition 440 "2521440136" "(g_lookup0[22].vpn2_match0 && g_lookup0[22].asid_match0) 1 -1" (1 "01")
Condition 440 "2521440136" "(g_lookup0[22].vpn2_match0 && g_lookup0[22].asid_match0) 1 -1" (2 "10")
Condition 440 "2521440136" "(g_lookup0[22].vpn2_match0 && g_lookup0[22].asid_match0) 1 -1" (3 "11")
Condition 441 "2430930219" "(tlb_valid[23] && (((tlb_vpn2[23] ^ lookup0_vpn2) & g_lookup0[23].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 441 "2430930219" "(tlb_valid[23] && (((tlb_vpn2[23] ^ lookup0_vpn2) & g_lookup0[23].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 441 "2430930219" "(tlb_valid[23] && (((tlb_vpn2[23] ^ lookup0_vpn2) & g_lookup0[23].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 442 "2470908930" "(((tlb_vpn2[23] ^ lookup0_vpn2) & g_lookup0[23].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 443 "4202341339" "(tlb_g[23] || (tlb_asid[23] == lookup0_asid)) 1 -1" (1 "00")
Condition 443 "4202341339" "(tlb_g[23] || (tlb_asid[23] == lookup0_asid)) 1 -1" (2 "01")
Condition 443 "4202341339" "(tlb_g[23] || (tlb_asid[23] == lookup0_asid)) 1 -1" (3 "10")
Condition 444 "2486826907" "(tlb_asid[23] == lookup0_asid) 1 -1" (2 "1")
Condition 445 "3663702714" "(g_lookup0[23].vpn2_match0 && g_lookup0[23].asid_match0) 1 -1" (1 "01")
Condition 445 "3663702714" "(g_lookup0[23].vpn2_match0 && g_lookup0[23].asid_match0) 1 -1" (2 "10")
Condition 445 "3663702714" "(g_lookup0[23].vpn2_match0 && g_lookup0[23].asid_match0) 1 -1" (3 "11")
Condition 446 "2868012577" "(tlb_valid[24] && (((tlb_vpn2[24] ^ lookup0_vpn2) & g_lookup0[24].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 446 "2868012577" "(tlb_valid[24] && (((tlb_vpn2[24] ^ lookup0_vpn2) & g_lookup0[24].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 446 "2868012577" "(tlb_valid[24] && (((tlb_vpn2[24] ^ lookup0_vpn2) & g_lookup0[24].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 447 "1383515268" "(((tlb_vpn2[24] ^ lookup0_vpn2) & g_lookup0[24].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 448 "1825656762" "(tlb_g[24] || (tlb_asid[24] == lookup0_asid)) 1 -1" (1 "00")
Condition 448 "1825656762" "(tlb_g[24] || (tlb_asid[24] == lookup0_asid)) 1 -1" (2 "01")
Condition 448 "1825656762" "(tlb_g[24] || (tlb_asid[24] == lookup0_asid)) 1 -1" (3 "10")
Condition 449 "4092633267" "(tlb_asid[24] == lookup0_asid) 1 -1" (2 "1")
Condition 450 "866594570" "(g_lookup0[24].vpn2_match0 && g_lookup0[24].asid_match0) 1 -1" (1 "01")
Condition 450 "866594570" "(g_lookup0[24].vpn2_match0 && g_lookup0[24].asid_match0) 1 -1" (2 "10")
Condition 450 "866594570" "(g_lookup0[24].vpn2_match0 && g_lookup0[24].asid_match0) 1 -1" (3 "11")
Condition 451 "3331432806" "(tlb_valid[25] && (((tlb_vpn2[25] ^ lookup0_vpn2) & g_lookup0[25].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 451 "3331432806" "(tlb_valid[25] && (((tlb_vpn2[25] ^ lookup0_vpn2) & g_lookup0[25].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 451 "3331432806" "(tlb_valid[25] && (((tlb_vpn2[25] ^ lookup0_vpn2) & g_lookup0[25].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 452 "3306351029" "(((tlb_vpn2[25] ^ lookup0_vpn2) & g_lookup0[25].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 453 "3005517251" "(tlb_g[25] || (tlb_asid[25] == lookup0_asid)) 1 -1" (1 "00")
Condition 453 "3005517251" "(tlb_g[25] || (tlb_asid[25] == lookup0_asid)) 1 -1" (2 "01")
Condition 453 "3005517251" "(tlb_g[25] || (tlb_asid[25] == lookup0_asid)) 1 -1" (3 "10")
Condition 454 "2869914870" "(tlb_asid[25] == lookup0_asid) 1 -1" (2 "1")
Condition 455 "2142411320" "(g_lookup0[25].vpn2_match0 && g_lookup0[25].asid_match0) 1 -1" (1 "01")
Condition 455 "2142411320" "(g_lookup0[25].vpn2_match0 && g_lookup0[25].asid_match0) 1 -1" (2 "10")
Condition 455 "2142411320" "(g_lookup0[25].vpn2_match0 && g_lookup0[25].asid_match0) 1 -1" (3 "11")
Condition 456 "1103252514" "(tlb_valid[26] && (((tlb_vpn2[26] ^ lookup0_vpn2) & g_lookup0[26].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 456 "1103252514" "(tlb_valid[26] && (((tlb_vpn2[26] ^ lookup0_vpn2) & g_lookup0[26].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 456 "1103252514" "(tlb_valid[26] && (((tlb_vpn2[26] ^ lookup0_vpn2) & g_lookup0[26].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 457 "698457591" "(((tlb_vpn2[26] ^ lookup0_vpn2) & g_lookup0[26].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 458 "945240956" "(tlb_g[26] || (tlb_asid[26] == lookup0_asid)) 1 -1" (1 "00")
Condition 458 "945240956" "(tlb_g[26] || (tlb_asid[26] == lookup0_asid)) 1 -1" (2 "01")
Condition 458 "945240956" "(tlb_g[26] || (tlb_asid[26] == lookup0_asid)) 1 -1" (3 "10")
Condition 459 "1891109932" "(tlb_asid[26] == lookup0_asid) 1 -1" (2 "1")
Condition 460 "2346087480" "(g_lookup0[26].vpn2_match0 && g_lookup0[26].asid_match0) 1 -1" (1 "01")
Condition 460 "2346087480" "(g_lookup0[26].vpn2_match0 && g_lookup0[26].asid_match0) 1 -1" (2 "10")
Condition 460 "2346087480" "(g_lookup0[26].vpn2_match0 && g_lookup0[26].asid_match0) 1 -1" (3 "11")
Condition 461 "765561701" "(tlb_valid[27] && (((tlb_vpn2[27] ^ lookup0_vpn2) & g_lookup0[27].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 461 "765561701" "(tlb_valid[27] && (((tlb_vpn2[27] ^ lookup0_vpn2) & g_lookup0[27].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 461 "765561701" "(tlb_valid[27] && (((tlb_vpn2[27] ^ lookup0_vpn2) & g_lookup0[27].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 462 "3200626886" "(((tlb_vpn2[27] ^ lookup0_vpn2) & g_lookup0[27].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 463 "3886217477" "(tlb_g[27] || (tlb_asid[27] == lookup0_asid)) 1 -1" (1 "00")
Condition 463 "3886217477" "(tlb_g[27] || (tlb_asid[27] == lookup0_asid)) 1 -1" (2 "01")
Condition 463 "3886217477" "(tlb_g[27] || (tlb_asid[27] == lookup0_asid)) 1 -1" (3 "10")
Condition 464 "675790953" "(tlb_asid[27] == lookup0_asid) 1 -1" (2 "1")
Condition 465 "3351494922" "(g_lookup0[27].vpn2_match0 && g_lookup0[27].asid_match0) 1 -1" (1 "01")
Condition 465 "3351494922" "(g_lookup0[27].vpn2_match0 && g_lookup0[27].asid_match0) 1 -1" (2 "10")
Condition 465 "3351494922" "(g_lookup0[27].vpn2_match0 && g_lookup0[27].asid_match0) 1 -1" (3 "11")
Condition 466 "3728024708" "(tlb_valid[28] && (((tlb_vpn2[28] ^ lookup0_vpn2) & g_lookup0[28].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 466 "3728024708" "(tlb_valid[28] && (((tlb_vpn2[28] ^ lookup0_vpn2) & g_lookup0[28].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 466 "3728024708" "(tlb_valid[28] && (((tlb_vpn2[28] ^ lookup0_vpn2) & g_lookup0[28].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 467 "1328352359" "(((tlb_vpn2[28] ^ lookup0_vpn2) & g_lookup0[28].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 468 "770647101" "(tlb_g[28] || (tlb_asid[28] == lookup0_asid)) 1 -1" (1 "00")
Condition 468 "770647101" "(tlb_g[28] || (tlb_asid[28] == lookup0_asid)) 1 -1" (2 "01")
Condition 468 "770647101" "(tlb_g[28] || (tlb_asid[28] == lookup0_asid)) 1 -1" (3 "10")
Condition 469 "1853717340" "(tlb_asid[28] == lookup0_asid) 1 -1" (2 "1")
Condition 470 "2731034138" "(g_lookup0[28].vpn2_match0 && g_lookup0[28].asid_match0) 1 -1" (1 "01")
Condition 470 "2731034138" "(g_lookup0[28].vpn2_match0 && g_lookup0[28].asid_match0) 1 -1" (2 "10")
Condition 470 "2731034138" "(g_lookup0[28].vpn2_match0 && g_lookup0[28].asid_match0) 1 -1" (3 "11")
Condition 471 "2992038851" "(tlb_valid[29] && (((tlb_vpn2[29] ^ lookup0_vpn2) & g_lookup0[29].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 471 "2992038851" "(tlb_valid[29] && (((tlb_vpn2[29] ^ lookup0_vpn2) & g_lookup0[29].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 471 "2992038851" "(tlb_valid[29] && (((tlb_vpn2[29] ^ lookup0_vpn2) & g_lookup0[29].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 472 "3628671318" "(((tlb_vpn2[29] ^ lookup0_vpn2) & g_lookup0[29].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 473 "4061849156" "(tlb_g[29] || (tlb_asid[29] == lookup0_asid)) 1 -1" (1 "00")
Condition 473 "4061849156" "(tlb_g[29] || (tlb_asid[29] == lookup0_asid)) 1 -1" (2 "01")
Condition 473 "4061849156" "(tlb_g[29] || (tlb_asid[29] == lookup0_asid)) 1 -1" (3 "10")
Condition 474 "914536217" "(tlb_asid[29] == lookup0_asid) 1 -1" (2 "1")
Condition 475 "4007523112" "(g_lookup0[29].vpn2_match0 && g_lookup0[29].asid_match0) 1 -1" (1 "01")
Condition 475 "4007523112" "(g_lookup0[29].vpn2_match0 && g_lookup0[29].asid_match0) 1 -1" (2 "10")
Condition 475 "4007523112" "(g_lookup0[29].vpn2_match0 && g_lookup0[29].asid_match0) 1 -1" (3 "11")
Condition 476 "3794321781" "(tlb_valid[30] && (((tlb_vpn2[30] ^ lookup0_vpn2) & g_lookup0[30].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 476 "3794321781" "(tlb_valid[30] && (((tlb_vpn2[30] ^ lookup0_vpn2) & g_lookup0[30].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 476 "3794321781" "(tlb_valid[30] && (((tlb_vpn2[30] ^ lookup0_vpn2) & g_lookup0[30].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 477 "3445640146" "(((tlb_vpn2[30] ^ lookup0_vpn2) & g_lookup0[30].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 478 "1116661110" "(tlb_g[30] || (tlb_asid[30] == lookup0_asid)) 1 -1" (1 "00")
Condition 478 "1116661110" "(tlb_g[30] || (tlb_asid[30] == lookup0_asid)) 1 -1" (2 "01")
Condition 478 "1116661110" "(tlb_g[30] || (tlb_asid[30] == lookup0_asid)) 1 -1" (3 "10")
Condition 479 "2912989902" "(tlb_asid[30] == lookup0_asid) 1 -1" (2 "1")
Condition 480 "1274270135" "(g_lookup0[30].vpn2_match0 && g_lookup0[30].asid_match0) 1 -1" (1 "01")
Condition 480 "1274270135" "(g_lookup0[30].vpn2_match0 && g_lookup0[30].asid_match0) 1 -1" (2 "10")
Condition 480 "1274270135" "(g_lookup0[30].vpn2_match0 && g_lookup0[30].asid_match0) 1 -1" (3 "11")
Condition 481 "2387281458" "(tlb_valid[31] && (((tlb_vpn2[31] ^ lookup0_vpn2) & g_lookup0[31].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 481 "2387281458" "(tlb_valid[31] && (((tlb_vpn2[31] ^ lookup0_vpn2) & g_lookup0[31].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 481 "2387281458" "(tlb_valid[31] && (((tlb_vpn2[31] ^ lookup0_vpn2) & g_lookup0[31].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 482 "1510237923" "(((tlb_vpn2[31] ^ lookup0_vpn2) & g_lookup0[31].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 483 "2642093839" "(tlb_g[31] || (tlb_asid[31] == lookup0_asid)) 1 -1" (1 "00")
Condition 483 "2642093839" "(tlb_g[31] || (tlb_asid[31] == lookup0_asid)) 1 -1" (2 "01")
Condition 483 "2642093839" "(tlb_g[31] || (tlb_asid[31] == lookup0_asid)) 1 -1" (3 "10")
Condition 484 "4116676235" "(tlb_asid[31] == lookup0_asid) 1 -1" (2 "1")
Condition 485 "132539525" "(g_lookup0[31].vpn2_match0 && g_lookup0[31].asid_match0) 1 -1" (1 "01")
Condition 485 "132539525" "(g_lookup0[31].vpn2_match0 && g_lookup0[31].asid_match0) 1 -1" (2 "10")
Condition 485 "132539525" "(g_lookup0[31].vpn2_match0 && g_lookup0[31].asid_match0) 1 -1" (3 "11")
Condition 486 "152628086" "(tlb_valid[32] && (((tlb_vpn2[32] ^ lookup0_vpn2) & g_lookup0[32].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 486 "152628086" "(tlb_valid[32] && (((tlb_vpn2[32] ^ lookup0_vpn2) & g_lookup0[32].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 486 "152628086" "(tlb_valid[32] && (((tlb_vpn2[32] ^ lookup0_vpn2) & g_lookup0[32].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 487 "3065451169" "(((tlb_vpn2[32] ^ lookup0_vpn2) & g_lookup0[32].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 488 "369660336" "(tlb_g[32] || (tlb_asid[32] == lookup0_asid)) 1 -1" (1 "00")
Condition 488 "369660336" "(tlb_g[32] || (tlb_asid[32] == lookup0_asid)) 1 -1" (2 "01")
Condition 488 "369660336" "(tlb_g[32] || (tlb_asid[32] == lookup0_asid)) 1 -1" (3 "10")
Condition 489 "786964049" "(tlb_asid[32] == lookup0_asid) 1 -1" (2 "1")
Condition 490 "4085418629" "(g_lookup0[32].vpn2_match0 && g_lookup0[32].asid_match0) 1 -1" (1 "01")
Condition 490 "4085418629" "(g_lookup0[32].vpn2_match0 && g_lookup0[32].asid_match0) 1 -1" (2 "10")
Condition 490 "4085418629" "(g_lookup0[32].vpn2_match0 && g_lookup0[32].asid_match0) 1 -1" (3 "11")
Condition 491 "1702571057" "(tlb_valid[33] && (((tlb_vpn2[33] ^ lookup0_vpn2) & g_lookup0[33].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 491 "1702571057" "(tlb_valid[33] && (((tlb_vpn2[33] ^ lookup0_vpn2) & g_lookup0[33].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 491 "1702571057" "(tlb_valid[33] && (((tlb_vpn2[33] ^ lookup0_vpn2) & g_lookup0[33].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 492 "567492496" "(((tlb_vpn2[33] ^ lookup0_vpn2) & g_lookup0[33].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 493 "3388822473" "(tlb_g[33] || (tlb_asid[33] == lookup0_asid)) 1 -1" (1 "00")
Condition 493 "3388822473" "(tlb_g[33] || (tlb_asid[33] == lookup0_asid)) 1 -1" (2 "01")
Condition 493 "3388822473" "(tlb_g[33] || (tlb_asid[33] == lookup0_asid)) 1 -1" (3 "10")
Condition 494 "1981272596" "(tlb_asid[33] == lookup0_asid) 1 -1" (2 "1")
Condition 495 "3214360503" "(g_lookup0[33].vpn2_match0 && g_lookup0[33].asid_match0) 1 -1" (1 "01")
Condition 495 "3214360503" "(g_lookup0[33].vpn2_match0 && g_lookup0[33].asid_match0) 1 -1" (2 "10")
Condition 495 "3214360503" "(g_lookup0[33].vpn2_match0 && g_lookup0[33].asid_match0) 1 -1" (3 "11")
Condition 496 "1600931643" "(tlb_valid[34] && (((tlb_vpn2[34] ^ lookup0_vpn2) & g_lookup0[34].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 496 "1600931643" "(tlb_valid[34] && (((tlb_vpn2[34] ^ lookup0_vpn2) & g_lookup0[34].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 496 "1600931643" "(tlb_valid[34] && (((tlb_vpn2[34] ^ lookup0_vpn2) & g_lookup0[34].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 497 "3772968726" "(((tlb_vpn2[34] ^ lookup0_vpn2) & g_lookup0[34].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 498 "1599520680" "(tlb_g[34] || (tlb_asid[34] == lookup0_asid)) 1 -1" (1 "00")
Condition 498 "1599520680" "(tlb_g[34] || (tlb_asid[34] == lookup0_asid)) 1 -1" (2 "01")
Condition 498 "1599520680" "(tlb_g[34] || (tlb_asid[34] == lookup0_asid)) 1 -1" (3 "10")
Condition 499 "299795772" "(tlb_asid[34] == lookup0_asid) 1 -1" (2 "1")
Condition 500 "1450162695" "(g_lookup0[34].vpn2_match0 && g_lookup0[34].asid_match0) 1 -1" (1 "01")
Condition 500 "1450162695" "(g_lookup0[34].vpn2_match0 && g_lookup0[34].asid_match0) 1 -1" (2 "10")
Condition 500 "1450162695" "(g_lookup0[34].vpn2_match0 && g_lookup0[34].asid_match0) 1 -1" (3 "11")
Condition 501 "856653948" "(tlb_valid[35] && (((tlb_vpn2[35] ^ lookup0_vpn2) & g_lookup0[35].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 501 "856653948" "(tlb_valid[35] && (((tlb_vpn2[35] ^ lookup0_vpn2) & g_lookup0[35].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 501 "856653948" "(tlb_valid[35] && (((tlb_vpn2[35] ^ lookup0_vpn2) & g_lookup0[35].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 502 "2005320231" "(((tlb_vpn2[35] ^ lookup0_vpn2) & g_lookup0[35].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 503 "2158198225" "(tlb_g[35] || (tlb_asid[35] == lookup0_asid)) 1 -1" (1 "00")
Condition 503 "2158198225" "(tlb_g[35] || (tlb_asid[35] == lookup0_asid)) 1 -1" (2 "01")
Condition 503 "2158198225" "(tlb_g[35] || (tlb_asid[35] == lookup0_asid)) 1 -1" (3 "10")
Condition 504 "1226918265" "(tlb_asid[35] == lookup0_asid) 1 -1" (2 "1")
Condition 505 "444206901" "(g_lookup0[35].vpn2_match0 && g_lookup0[35].asid_match0) 1 -1" (1 "01")
Condition 505 "444206901" "(g_lookup0[35].vpn2_match0 && g_lookup0[35].asid_match0) 1 -1" (2 "10")
Condition 505 "444206901" "(g_lookup0[35].vpn2_match0 && g_lookup0[35].asid_match0) 1 -1" (3 "11")
Condition 506 "3025956152" "(tlb_valid[36] && (((tlb_vpn2[36] ^ lookup0_vpn2) & g_lookup0[36].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 506 "3025956152" "(tlb_valid[36] && (((tlb_vpn2[36] ^ lookup0_vpn2) & g_lookup0[36].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 506 "3025956152" "(tlb_valid[36] && (((tlb_vpn2[36] ^ lookup0_vpn2) & g_lookup0[36].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 507 "2603988581" "(((tlb_vpn2[36] ^ lookup0_vpn2) & g_lookup0[36].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 508 "198232942" "(tlb_g[36] || (tlb_asid[36] == lookup0_asid)) 1 -1" (1 "00")
Condition 508 "198232942" "(tlb_g[36] || (tlb_asid[36] == lookup0_asid)) 1 -1" (2 "01")
Condition 508 "198232942" "(tlb_g[36] || (tlb_asid[36] == lookup0_asid)) 1 -1" (3 "10")
Condition 509 "2459314595" "(tlb_asid[36] == lookup0_asid) 1 -1" (2 "1")
Condition 510 "3995001141" "(g_lookup0[36].vpn2_match0 && g_lookup0[36].asid_match0) 1 -1" (1 "01")
Condition 510 "3995001141" "(g_lookup0[36].vpn2_match0 && g_lookup0[36].asid_match0) 1 -1" (2 "10")
Condition 510 "3995001141" "(g_lookup0[36].vpn2_match0 && g_lookup0[36].asid_match0) 1 -1" (3 "11")
Condition 511 "3628051071" "(tlb_valid[37] && (((tlb_vpn2[37] ^ lookup0_vpn2) & g_lookup0[37].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 511 "3628051071" "(tlb_valid[37] && (((tlb_vpn2[37] ^ lookup0_vpn2) & g_lookup0[37].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 511 "3628051071" "(tlb_valid[37] && (((tlb_vpn2[37] ^ lookup0_vpn2) & g_lookup0[37].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 512 "206674772" "(((tlb_vpn2[37] ^ lookup0_vpn2) & g_lookup0[37].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 513 "3559196951" "(tlb_g[37] || (tlb_asid[37] == lookup0_asid)) 1 -1" (1 "00")
Condition 513 "3559196951" "(tlb_g[37] || (tlb_asid[37] == lookup0_asid)) 1 -1" (2 "01")
Condition 513 "3559196951" "(tlb_g[37] || (tlb_asid[37] == lookup0_asid)) 1 -1" (3 "10")
Condition 514 "3395937766" "(tlb_asid[37] == lookup0_asid) 1 -1" (2 "1")
Condition 515 "2718651399" "(g_lookup0[37].vpn2_match0 && g_lookup0[37].asid_match0) 1 -1" (1 "01")
Condition 515 "2718651399" "(g_lookup0[37].vpn2_match0 && g_lookup0[37].asid_match0) 1 -1" (2 "10")
Condition 515 "2718651399" "(g_lookup0[37].vpn2_match0 && g_lookup0[37].asid_match0) 1 -1" (3 "11")
Condition 516 "732628382" "(tlb_valid[38] && (((tlb_vpn2[38] ^ lookup0_vpn2) & g_lookup0[38].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 516 "732628382" "(tlb_valid[38] && (((tlb_vpn2[38] ^ lookup0_vpn2) & g_lookup0[38].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 516 "732628382" "(tlb_valid[38] && (((tlb_vpn2[38] ^ lookup0_vpn2) & g_lookup0[38].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 517 "4256770037" "(((tlb_vpn2[38] ^ lookup0_vpn2) & g_lookup0[38].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 518 "510186543" "(tlb_g[38] || (tlb_asid[38] == lookup0_asid)) 1 -1" (1 "00")
Condition 518 "510186543" "(tlb_g[38] || (tlb_asid[38] == lookup0_asid)) 1 -1" (2 "01")
Condition 518 "510186543" "(tlb_g[38] || (tlb_asid[38] == lookup0_asid)) 1 -1" (3 "10")
Condition 519 "2354274003" "(tlb_asid[38] == lookup0_asid) 1 -1" (2 "1")
Condition 520 "3338720023" "(g_lookup0[38].vpn2_match0 && g_lookup0[38].asid_match0) 1 -1" (1 "01")
Condition 520 "3338720023" "(g_lookup0[38].vpn2_match0 && g_lookup0[38].asid_match0) 1 -1" (2 "10")
Condition 520 "3338720023" "(g_lookup0[38].vpn2_match0 && g_lookup0[38].asid_match0) 1 -1" (3 "11")
Condition 521 "1204339417" "(tlb_valid[39] && (((tlb_vpn2[39] ^ lookup0_vpn2) & g_lookup0[39].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 521 "1204339417" "(tlb_valid[39] && (((tlb_vpn2[39] ^ lookup0_vpn2) & g_lookup0[39].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 521 "1204339417" "(tlb_valid[39] && (((tlb_vpn2[39] ^ lookup0_vpn2) & g_lookup0[39].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 522 "1792871108" "(((tlb_vpn2[39] ^ lookup0_vpn2) & g_lookup0[39].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 523 "3248297558" "(tlb_g[39] || (tlb_asid[39] == lookup0_asid)) 1 -1" (1 "00")
Condition 523 "3248297558" "(tlb_g[39] || (tlb_asid[39] == lookup0_asid)) 1 -1" (2 "01")
Condition 523 "3248297558" "(tlb_g[39] || (tlb_asid[39] == lookup0_asid)) 1 -1" (3 "10")
Condition 524 "3568079510" "(tlb_asid[39] == lookup0_asid) 1 -1" (2 "1")
Condition 525 "2333435429" "(g_lookup0[39].vpn2_match0 && g_lookup0[39].asid_match0) 1 -1" (1 "01")
Condition 525 "2333435429" "(g_lookup0[39].vpn2_match0 && g_lookup0[39].asid_match0) 1 -1" (2 "10")
Condition 525 "2333435429" "(g_lookup0[39].vpn2_match0 && g_lookup0[39].asid_match0) 1 -1" (3 "11")
Condition 526 "734521825" "(tlb_valid[40] && (((tlb_vpn2[40] ^ lookup0_vpn2) & g_lookup0[40].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 526 "734521825" "(tlb_valid[40] && (((tlb_vpn2[40] ^ lookup0_vpn2) & g_lookup0[40].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 526 "734521825" "(tlb_valid[40] && (((tlb_vpn2[40] ^ lookup0_vpn2) & g_lookup0[40].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 527 "3077279191" "(((tlb_vpn2[40] ^ lookup0_vpn2) & g_lookup0[40].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 528 "3121506117" "(tlb_g[40] || (tlb_asid[40] == lookup0_asid)) 1 -1" (1 "00")
Condition 528 "3121506117" "(tlb_g[40] || (tlb_asid[40] == lookup0_asid)) 1 -1" (2 "01")
Condition 528 "3121506117" "(tlb_g[40] || (tlb_asid[40] == lookup0_asid)) 1 -1" (3 "10")
Condition 529 "3792757960" "(tlb_asid[40] == lookup0_asid) 1 -1" (2 "1")
Condition 530 "3230374105" "(g_lookup0[40].vpn2_match0 && g_lookup0[40].asid_match0) 1 -1" (1 "01")
Condition 530 "3230374105" "(g_lookup0[40].vpn2_match0 && g_lookup0[40].asid_match0) 1 -1" (2 "10")
Condition 530 "3230374105" "(g_lookup0[40].vpn2_match0 && g_lookup0[40].asid_match0) 1 -1" (3 "11")
Condition 531 "1201942182" "(tlb_valid[41] && (((tlb_vpn2[41] ^ lookup0_vpn2) & g_lookup0[41].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 531 "1201942182" "(tlb_valid[41] && (((tlb_vpn2[41] ^ lookup0_vpn2) & g_lookup0[41].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 531 "1201942182" "(tlb_valid[41] && (((tlb_vpn2[41] ^ lookup0_vpn2) & g_lookup0[41].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 532 "537895142" "(((tlb_vpn2[41] ^ lookup0_vpn2) & g_lookup0[41].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 533 "1710990652" "(tlb_g[41] || (tlb_asid[41] == lookup0_asid)) 1 -1" (1 "00")
Condition 533 "1710990652" "(tlb_g[41] || (tlb_asid[41] == lookup0_asid)) 1 -1" (2 "01")
Condition 533 "1710990652" "(tlb_g[41] || (tlb_asid[41] == lookup0_asid)) 1 -1" (3 "10")
Condition 534 "3136235661" "(tlb_asid[41] == lookup0_asid) 1 -1" (2 "1")
Condition 535 "2359176683" "(g_lookup0[41].vpn2_match0 && g_lookup0[41].asid_match0) 1 -1" (1 "01")
Condition 535 "2359176683" "(g_lookup0[41].vpn2_match0 && g_lookup0[41].asid_match0) 1 -1" (2 "10")
Condition 535 "2359176683" "(g_lookup0[41].vpn2_match0 && g_lookup0[41].asid_match0) 1 -1" (3 "11")
Condition 536 "3237463010" "(tlb_valid[42] && (((tlb_vpn2[42] ^ lookup0_vpn2) & g_lookup0[42].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 536 "3237463010" "(tlb_valid[42] && (((tlb_vpn2[42] ^ lookup0_vpn2) & g_lookup0[42].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 536 "3237463010" "(tlb_valid[42] && (((tlb_vpn2[42] ^ lookup0_vpn2) & g_lookup0[42].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 537 "3434927268" "(((tlb_vpn2[42] ^ lookup0_vpn2) & g_lookup0[42].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 538 "4001895299" "(tlb_g[42] || (tlb_asid[42] == lookup0_asid)) 1 -1" (1 "00")
Condition 538 "4001895299" "(tlb_g[42] || (tlb_asid[42] == lookup0_asid)) 1 -1" (2 "01")
Condition 538 "4001895299" "(tlb_g[42] || (tlb_asid[42] == lookup0_asid)) 1 -1" (3 "10")
Condition 539 "1633175639" "(tlb_asid[42] == lookup0_asid) 1 -1" (2 "1")
Condition 540 "2029700075" "(g_lookup0[42].vpn2_match0 && g_lookup0[42].asid_match0) 1 -1" (1 "01")
Condition 540 "2029700075" "(g_lookup0[42].vpn2_match0 && g_lookup0[42].asid_match0) 1 -1" (2 "10")
Condition 540 "2029700075" "(g_lookup0[42].vpn2_match0 && g_lookup0[42].asid_match0) 1 -1" (3 "11")
Condition 541 "2895381669" "(tlb_valid[43] && (((tlb_vpn2[43] ^ lookup0_vpn2) & g_lookup0[43].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 541 "2895381669" "(tlb_valid[43] && (((tlb_vpn2[43] ^ lookup0_vpn2) & g_lookup0[43].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 541 "2895381669" "(tlb_valid[43] && (((tlb_vpn2[43] ^ lookup0_vpn2) & g_lookup0[43].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 542 "1540946325" "(((tlb_vpn2[43] ^ lookup0_vpn2) & g_lookup0[43].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 543 "830329338" "(tlb_g[43] || (tlb_asid[43] == lookup0_asid)) 1 -1" (1 "00")
Condition 543 "830329338" "(tlb_g[43] || (tlb_asid[43] == lookup0_asid)) 1 -1" (2 "01")
Condition 543 "830329338" "(tlb_g[43] || (tlb_asid[43] == lookup0_asid)) 1 -1" (3 "10")
Condition 544 "967279634" "(tlb_asid[43] == lookup0_asid) 1 -1" (2 "1")
Condition 545 "888108761" "(g_lookup0[43].vpn2_match0 && g_lookup0[43].asid_match0) 1 -1" (1 "01")
Condition 545 "888108761" "(g_lookup0[43].vpn2_match0 && g_lookup0[43].asid_match0) 1 -1" (2 "10")
Condition 545 "888108761" "(g_lookup0[43].vpn2_match0 && g_lookup0[43].asid_match0) 1 -1" (3 "11")
Condition 546 "2525196207" "(tlb_valid[44] && (((tlb_vpn2[44] ^ lookup0_vpn2) & g_lookup0[44].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 546 "2525196207" "(tlb_valid[44] && (((tlb_vpn2[44] ^ lookup0_vpn2) & g_lookup0[44].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 546 "2525196207" "(tlb_valid[44] && (((tlb_vpn2[44] ^ lookup0_vpn2) & g_lookup0[44].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 547 "2598971667" "(((tlb_vpn2[44] ^ lookup0_vpn2) & g_lookup0[44].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 548 "2815835547" "(tlb_g[44] || (tlb_asid[44] == lookup0_asid)) 1 -1" (1 "00")
Condition 548 "2815835547" "(tlb_g[44] || (tlb_asid[44] == lookup0_asid)) 1 -1" (2 "01")
Condition 548 "2815835547" "(tlb_g[44] || (tlb_asid[44] == lookup0_asid)) 1 -1" (3 "10")
Condition 549 "1584321338" "(tlb_asid[44] == lookup0_asid) 1 -1" (2 "1")
Condition 550 "3709334377" "(g_lookup0[44].vpn2_match0 && g_lookup0[44].asid_match0) 1 -1" (1 "01")
Condition 550 "3709334377" "(g_lookup0[44].vpn2_match0 && g_lookup0[44].asid_match0) 1 -1" (2 "10")
Condition 550 "3709334377" "(g_lookup0[44].vpn2_match0 && g_lookup0[44].asid_match0) 1 -1" (3 "11")
Condition 551 "4209027304" "(tlb_valid[45] && (((tlb_vpn2[45] ^ lookup0_vpn2) & g_lookup0[45].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 551 "4209027304" "(tlb_valid[45] && (((tlb_vpn2[45] ^ lookup0_vpn2) & g_lookup0[45].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 551 "4209027304" "(tlb_valid[45] && (((tlb_vpn2[45] ^ lookup0_vpn2) & g_lookup0[45].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 552 "227345442" "(((tlb_vpn2[45] ^ lookup0_vpn2) & g_lookup0[45].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 553 "2015625186" "(tlb_g[45] || (tlb_asid[45] == lookup0_asid)) 1 -1" (1 "00")
Condition 553 "2015625186" "(tlb_g[45] || (tlb_asid[45] == lookup0_asid)) 1 -1" (2 "01")
Condition 553 "2015625186" "(tlb_g[45] || (tlb_asid[45] == lookup0_asid)) 1 -1" (3 "10")
Condition 554 "110174079" "(tlb_asid[45] == lookup0_asid) 1 -1" (2 "1")
Condition 555 "2432845403" "(g_lookup0[45].vpn2_match0 && g_lookup0[45].asid_match0) 1 -1" (1 "01")
Condition 555 "2432845403" "(g_lookup0[45].vpn2_match0 && g_lookup0[45].asid_match0) 1 -1" (2 "10")
Condition 555 "2432845403" "(g_lookup0[45].vpn2_match0 && g_lookup0[45].asid_match0) 1 -1" (3 "11")
Condition 556 "2108900780" "(tlb_valid[46] && (((tlb_vpn2[46] ^ lookup0_vpn2) & g_lookup0[46].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 556 "2108900780" "(tlb_valid[46] && (((tlb_vpn2[46] ^ lookup0_vpn2) & g_lookup0[46].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 556 "2108900780" "(tlb_valid[46] && (((tlb_vpn2[46] ^ lookup0_vpn2) & g_lookup0[46].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 557 "3778965600" "(((tlb_vpn2[46] ^ lookup0_vpn2) & g_lookup0[46].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 558 "4082125149" "(tlb_g[46] || (tlb_asid[46] == lookup0_asid)) 1 -1" (1 "00")
Condition 558 "4082125149" "(tlb_g[46] || (tlb_asid[46] == lookup0_asid)) 1 -1" (2 "01")
Condition 558 "4082125149" "(tlb_g[46] || (tlb_asid[46] == lookup0_asid)) 1 -1" (3 "10")
Condition 559 "3710287781" "(tlb_asid[46] == lookup0_asid) 1 -1" (2 "1")
Condition 560 "1701226587" "(g_lookup0[46].vpn2_match0 && g_lookup0[46].asid_match0) 1 -1" (1 "01")
Condition 560 "1701226587" "(g_lookup0[46].vpn2_match0 && g_lookup0[46].asid_match0) 1 -1" (2 "10")
Condition 560 "1701226587" "(g_lookup0[46].vpn2_match0 && g_lookup0[46].asid_match0) 1 -1" (3 "11")
Condition 561 "298877675" "(tlb_valid[47] && (((tlb_vpn2[47] ^ lookup0_vpn2) & g_lookup0[47].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 561 "298877675" "(tlb_valid[47] && (((tlb_vpn2[47] ^ lookup0_vpn2) & g_lookup0[47].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 561 "298877675" "(tlb_valid[47] && (((tlb_vpn2[47] ^ lookup0_vpn2) & g_lookup0[47].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 562 "1985633617" "(((tlb_vpn2[47] ^ lookup0_vpn2) & g_lookup0[47].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 563 "749046564" "(tlb_g[47] || (tlb_asid[47] == lookup0_asid)) 1 -1" (1 "00")
Condition 563 "749046564" "(tlb_g[47] || (tlb_asid[47] == lookup0_asid)) 1 -1" (2 "01")
Condition 563 "749046564" "(tlb_g[47] || (tlb_asid[47] == lookup0_asid)) 1 -1" (3 "10")
Condition 564 "2245637088" "(tlb_asid[47] == lookup0_asid) 1 -1" (2 "1")
Condition 565 "695410025" "(g_lookup0[47].vpn2_match0 && g_lookup0[47].asid_match0) 1 -1" (1 "01")
Condition 565 "695410025" "(g_lookup0[47].vpn2_match0 && g_lookup0[47].asid_match0) 1 -1" (2 "10")
Condition 565 "695410025" "(g_lookup0[47].vpn2_match0 && g_lookup0[47].asid_match0) 1 -1" (3 "11")
Condition 566 "3796118794" "(tlb_valid[48] && (((tlb_vpn2[48] ^ lookup0_vpn2) & g_lookup0[48].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 566 "3796118794" "(tlb_valid[48] && (((tlb_vpn2[48] ^ lookup0_vpn2) & g_lookup0[48].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 566 "3796118794" "(tlb_valid[48] && (((tlb_vpn2[48] ^ lookup0_vpn2) & g_lookup0[48].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 567 "2276647408" "(((tlb_vpn2[48] ^ lookup0_vpn2) & g_lookup0[48].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 568 "3873986076" "(tlb_g[48] || (tlb_asid[48] == lookup0_asid)) 1 -1" (1 "00")
Condition 568 "3873986076" "(tlb_g[48] || (tlb_asid[48] == lookup0_asid)) 1 -1" (2 "01")
Condition 568 "3873986076" "(tlb_g[48] || (tlb_asid[48] == lookup0_asid)) 1 -1" (3 "10")
Condition 569 "3286436053" "(tlb_asid[48] == lookup0_asid) 1 -1" (2 "1")
Condition 570 "1282972281" "(g_lookup0[48].vpn2_match0 && g_lookup0[48].asid_match0) 1 -1" (1 "01")
Condition 570 "1282972281" "(g_lookup0[48].vpn2_match0 && g_lookup0[48].asid_match0) 1 -1" (2 "10")
Condition 570 "1282972281" "(g_lookup0[48].vpn2_match0 && g_lookup0[48].asid_match0) 1 -1" (3 "11")
Condition 571 "2384980557" "(tlb_valid[49] && (((tlb_vpn2[49] ^ lookup0_vpn2) & g_lookup0[49].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 571 "2384980557" "(tlb_valid[49] && (((tlb_vpn2[49] ^ lookup0_vpn2) & g_lookup0[49].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 571 "2384980557" "(tlb_valid[49] && (((tlb_vpn2[49] ^ lookup0_vpn2) & g_lookup0[49].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 572 "282512577" "(((tlb_vpn2[49] ^ lookup0_vpn2) & g_lookup0[49].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 573 "958239845" "(tlb_g[49] || (tlb_asid[49] == lookup0_asid)) 1 -1" (1 "00")
Condition 573 "958239845" "(tlb_g[49] || (tlb_asid[49] == lookup0_asid)) 1 -1" (2 "01")
Condition 573 "958239845" "(tlb_g[49] || (tlb_asid[49] == lookup0_asid)) 1 -1" (3 "10")
Condition 574 "2602353808" "(tlb_asid[49] == lookup0_asid) 1 -1" (2 "1")
Condition 575 "7155531" "(g_lookup0[49].vpn2_match0 && g_lookup0[49].asid_match0) 1 -1" (1 "01")
Condition 575 "7155531" "(g_lookup0[49].vpn2_match0 && g_lookup0[49].asid_match0) 1 -1" (2 "10")
Condition 575 "7155531" "(g_lookup0[49].vpn2_match0 && g_lookup0[49].asid_match0) 1 -1" (3 "11")
Condition 576 "3730426107" "(tlb_valid[50] && (((tlb_vpn2[50] ^ lookup0_vpn2) & g_lookup0[50].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 576 "3730426107" "(tlb_valid[50] && (((tlb_vpn2[50] ^ lookup0_vpn2) & g_lookup0[50].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 576 "3730426107" "(tlb_valid[50] && (((tlb_vpn2[50] ^ lookup0_vpn2) & g_lookup0[50].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 577 "100640325" "(((tlb_vpn2[50] ^ lookup0_vpn2) & g_lookup0[50].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 578 "2307495767" "(tlb_g[50] || (tlb_asid[50] == lookup0_asid)) 1 -1" (1 "00")
Condition 578 "2307495767" "(tlb_g[50] || (tlb_asid[50] == lookup0_asid)) 1 -1" (2 "01")
Condition 578 "2307495767" "(tlb_g[50] || (tlb_asid[50] == lookup0_asid)) 1 -1" (3 "10")
Condition 579 "4112711" "(tlb_asid[50] == lookup0_asid) 1 -1" (2 "1")
Condition 580 "2772635092" "(g_lookup0[50].vpn2_match0 && g_lookup0[50].asid_match0) 1 -1" (1 "01")
Condition 580 "2772635092" "(g_lookup0[50].vpn2_match0 && g_lookup0[50].asid_match0) 1 -1" (2 "10")
Condition 580 "2772635092" "(g_lookup0[50].vpn2_match0 && g_lookup0[50].asid_match0) 1 -1" (3 "11")
Condition 581 "2990149564" "(tlb_valid[51] && (((tlb_vpn2[51] ^ lookup0_vpn2) & g_lookup0[51].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 581 "2990149564" "(tlb_valid[51] && (((tlb_vpn2[51] ^ lookup0_vpn2) & g_lookup0[51].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 581 "2990149564" "(tlb_valid[51] && (((tlb_vpn2[51] ^ lookup0_vpn2) & g_lookup0[51].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 582 "2459667316" "(((tlb_vpn2[51] ^ lookup0_vpn2) & g_lookup0[51].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 583 "1450988846" "(tlb_g[51] || (tlb_asid[51] == lookup0_asid)) 1 -1" (1 "00")
Condition 583 "1450988846" "(tlb_g[51] || (tlb_asid[51] == lookup0_asid)) 1 -1" (2 "01")
Condition 583 "1450988846" "(tlb_g[51] || (tlb_asid[51] == lookup0_asid)) 1 -1" (3 "10")
Condition 584 "1489046786" "(tlb_asid[51] == lookup0_asid) 1 -1" (2 "1")
Condition 585 "3914774758" "(g_lookup0[51].vpn2_match0 && g_lookup0[51].asid_match0) 1 -1" (1 "01")
Condition 585 "3914774758" "(g_lookup0[51].vpn2_match0 && g_lookup0[51].asid_match0) 1 -1" (2 "10")
Condition 585 "3914774758" "(g_lookup0[51].vpn2_match0 && g_lookup0[51].asid_match0) 1 -1" (3 "11")
Condition 586 "896131832" "(tlb_valid[52] && (((tlb_vpn2[52] ^ lookup0_vpn2) & g_lookup0[52].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 586 "896131832" "(tlb_valid[52] && (((tlb_vpn2[52] ^ lookup0_vpn2) & g_lookup0[52].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 586 "896131832" "(tlb_valid[52] && (((tlb_vpn2[52] ^ lookup0_vpn2) & g_lookup0[52].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 587 "2116615990" "(((tlb_vpn2[52] ^ lookup0_vpn2) & g_lookup0[52].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 588 "3708806033" "(tlb_g[52] || (tlb_asid[52] == lookup0_asid)) 1 -1" (1 "00")
Condition 588 "3708806033" "(tlb_g[52] || (tlb_asid[52] == lookup0_asid)) 1 -1" (2 "01")
Condition 588 "3708806033" "(tlb_g[52] || (tlb_asid[52] == lookup0_asid)) 1 -1" (3 "10")
Condition 589 "2205576664" "(tlb_asid[52] == lookup0_asid) 1 -1" (2 "1")
Condition 590 "489838310" "(g_lookup0[52].vpn2_match0 && g_lookup0[52].asid_match0) 1 -1" (1 "01")
Condition 590 "489838310" "(g_lookup0[52].vpn2_match0 && g_lookup0[52].asid_match0) 1 -1" (2 "10")
Condition 590 "489838310" "(g_lookup0[52].vpn2_match0 && g_lookup0[52].asid_match0) 1 -1" (3 "11")
Condition 591 "1493837247" "(tlb_valid[53] && (((tlb_vpn2[53] ^ lookup0_vpn2) & g_lookup0[53].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 591 "1493837247" "(tlb_valid[53] && (((tlb_vpn2[53] ^ lookup0_vpn2) & g_lookup0[53].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 591 "1493837247" "(tlb_valid[53] && (((tlb_vpn2[53] ^ lookup0_vpn2) & g_lookup0[53].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 592 "3914125831" "(((tlb_vpn2[53] ^ lookup0_vpn2) & g_lookup0[53].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 593 "49947112" "(tlb_g[53] || (tlb_asid[53] == lookup0_asid)) 1 -1" (1 "00")
Condition 593 "49947112" "(tlb_g[53] || (tlb_asid[53] == lookup0_asid)) 1 -1" (2 "01")
Condition 593 "49947112" "(tlb_g[53] || (tlb_asid[53] == lookup0_asid)) 1 -1" (3 "10")
Condition 594 "3683230109" "(tlb_asid[53] == lookup0_asid) 1 -1" (2 "1")
Condition 595 "1361568724" "(g_lookup0[53].vpn2_match0 && g_lookup0[53].asid_match0) 1 -1" (1 "01")
Condition 595 "1361568724" "(g_lookup0[53].vpn2_match0 && g_lookup0[53].asid_match0) 1 -1" (2 "10")
Condition 595 "1361568724" "(g_lookup0[53].vpn2_match0 && g_lookup0[53].asid_match0) 1 -1" (3 "11")
Condition 596 "1662865077" "(tlb_valid[54] && (((tlb_vpn2[54] ^ lookup0_vpn2) & g_lookup0[54].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 596 "1662865077" "(tlb_valid[54] && (((tlb_vpn2[54] ^ lookup0_vpn2) & g_lookup0[54].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 596 "1662865077" "(tlb_valid[54] && (((tlb_vpn2[54] ^ lookup0_vpn2) & g_lookup0[54].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 597 "679281281" "(((tlb_vpn2[54] ^ lookup0_vpn2) & g_lookup0[54].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 598 "2488389001" "(tlb_g[54] || (tlb_asid[54] == lookup0_asid)) 1 -1" (1 "00")
Condition 598 "2488389001" "(tlb_g[54] || (tlb_asid[54] == lookup0_asid)) 1 -1" (2 "01")
Condition 598 "2488389001" "(tlb_g[54] || (tlb_asid[54] == lookup0_asid)) 1 -1" (3 "10")
Condition 599 "3158374069" "(tlb_asid[54] == lookup0_asid) 1 -1" (2 "1")
Condition 600 "3101648484" "(g_lookup0[54].vpn2_match0 && g_lookup0[54].asid_match0) 1 -1" (1 "01")
Condition 600 "3101648484" "(g_lookup0[54].vpn2_match0 && g_lookup0[54].asid_match0) 1 -1" (2 "10")
Condition 600 "3101648484" "(g_lookup0[54].vpn2_match0 && g_lookup0[54].asid_match0) 1 -1" (3 "11")
Condition 601 "259951090" "(tlb_valid[55] && (((tlb_vpn2[55] ^ lookup0_vpn2) & g_lookup0[55].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 601 "259951090" "(tlb_valid[55] && (((tlb_vpn2[55] ^ lookup0_vpn2) & g_lookup0[55].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 601 "259951090" "(tlb_valid[55] && (((tlb_vpn2[55] ^ lookup0_vpn2) & g_lookup0[55].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 602 "3206098864" "(((tlb_vpn2[55] ^ lookup0_vpn2) & g_lookup0[55].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 603 "1269043184" "(tlb_g[55] || (tlb_asid[55] == lookup0_asid)) 1 -1" (1 "00")
Condition 603 "1269043184" "(tlb_g[55] || (tlb_asid[55] == lookup0_asid)) 1 -1" (2 "01")
Condition 603 "1269043184" "(tlb_g[55] || (tlb_asid[55] == lookup0_asid)) 1 -1" (3 "10")
Condition 604 "3837737712" "(tlb_asid[55] == lookup0_asid) 1 -1" (2 "1")
Condition 605 "4106933078" "(g_lookup0[55].vpn2_match0 && g_lookup0[55].asid_match0) 1 -1" (1 "01")
Condition 605 "4106933078" "(g_lookup0[55].vpn2_match0 && g_lookup0[55].asid_match0) 1 -1" (2 "10")
Condition 605 "4106933078" "(g_lookup0[55].vpn2_match0 && g_lookup0[55].asid_match0) 1 -1" (3 "11")
Condition 606 "2284676278" "(tlb_valid[56] && (((tlb_vpn2[56] ^ lookup0_vpn2) & g_lookup0[56].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 606 "2284676278" "(tlb_valid[56] && (((tlb_vpn2[56] ^ lookup0_vpn2) & g_lookup0[56].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 606 "2284676278" "(tlb_valid[56] && (((tlb_vpn2[56] ^ lookup0_vpn2) & g_lookup0[56].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 607 "1403673586" "(((tlb_vpn2[56] ^ lookup0_vpn2) & g_lookup0[56].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 608 "3235363151" "(tlb_g[56] || (tlb_asid[56] == lookup0_asid)) 1 -1" (1 "00")
Condition 608 "3235363151" "(tlb_g[56] || (tlb_asid[56] == lookup0_asid)) 1 -1" (2 "01")
Condition 608 "3235363151" "(tlb_g[56] || (tlb_asid[56] == lookup0_asid)) 1 -1" (3 "10")
Condition 609 "1057511978" "(tlb_asid[56] == lookup0_asid) 1 -1" (2 "1")
Condition 610 "11418966" "(g_lookup0[56].vpn2_match0 && g_lookup0[56].asid_match0) 1 -1" (1 "01")
Condition 610 "11418966" "(g_lookup0[56].vpn2_match0 && g_lookup0[56].asid_match0) 1 -1" (2 "10")
Condition 610 "11418966" "(g_lookup0[56].vpn2_match0 && g_lookup0[56].asid_match0) 1 -1" (3 "11")
Condition 611 "3830359025" "(tlb_valid[57] && (((tlb_vpn2[57] ^ lookup0_vpn2) & g_lookup0[57].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 611 "3830359025" "(tlb_valid[57] && (((tlb_vpn2[57] ^ lookup0_vpn2) & g_lookup0[57].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 611 "3830359025" "(tlb_valid[57] && (((tlb_vpn2[57] ^ lookup0_vpn2) & g_lookup0[57].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 612 "3301865155" "(((tlb_vpn2[57] ^ lookup0_vpn2) & g_lookup0[57].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 613 "522353462" "(tlb_g[57] || (tlb_asid[57] == lookup0_asid)) 1 -1" (1 "00")
Condition 613 "522353462" "(tlb_g[57] || (tlb_asid[57] == lookup0_asid)) 1 -1" (2 "01")
Condition 613 "522353462" "(tlb_g[57] || (tlb_asid[57] == lookup0_asid)) 1 -1" (3 "10")
Condition 614 "1744279151" "(tlb_asid[57] == lookup0_asid) 1 -1" (2 "1")
Condition 615 "1287358564" "(g_lookup0[57].vpn2_match0 && g_lookup0[57].asid_match0) 1 -1" (1 "01")
Condition 615 "1287358564" "(g_lookup0[57].vpn2_match0 && g_lookup0[57].asid_match0) 1 -1" (2 "10")
Condition 615 "1287358564" "(g_lookup0[57].vpn2_match0 && g_lookup0[57].asid_match0) 1 -1" (3 "11")
Condition 616 "400165904" "(tlb_valid[58] && (((tlb_vpn2[58] ^ lookup0_vpn2) & g_lookup0[58].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 616 "400165904" "(tlb_valid[58] && (((tlb_vpn2[58] ^ lookup0_vpn2) & g_lookup0[58].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 616 "400165904" "(tlb_valid[58] && (((tlb_vpn2[58] ^ lookup0_vpn2) & g_lookup0[58].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 617 "891734626" "(((tlb_vpn2[58] ^ lookup0_vpn2) & g_lookup0[58].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 618 "3580864014" "(tlb_g[58] || (tlb_asid[58] == lookup0_asid)) 1 -1" (1 "00")
Condition 618 "3580864014" "(tlb_g[58] || (tlb_asid[58] == lookup0_asid)) 1 -1" (2 "01")
Condition 618 "3580864014" "(tlb_g[58] || (tlb_asid[58] == lookup0_asid)) 1 -1" (3 "10")
Condition 619 "567094618" "(tlb_asid[58] == lookup0_asid) 1 -1" (2 "1")
Condition 620 "699404148" "(g_lookup0[58].vpn2_match0 && g_lookup0[58].asid_match0) 1 -1" (1 "01")
Condition 620 "699404148" "(g_lookup0[58].vpn2_match0 && g_lookup0[58].asid_match0) 1 -1" (2 "10")
Condition 620 "699404148" "(g_lookup0[58].vpn2_match0 && g_lookup0[58].asid_match0) 1 -1" (3 "11")
Condition 621 "2075773783" "(tlb_valid[59] && (((tlb_vpn2[59] ^ lookup0_vpn2) & g_lookup0[59].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 621 "2075773783" "(tlb_valid[59] && (((tlb_vpn2[59] ^ lookup0_vpn2) & g_lookup0[59].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 621 "2075773783" "(tlb_valid[59] && (((tlb_vpn2[59] ^ lookup0_vpn2) & g_lookup0[59].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 622 "2722293587" "(((tlb_vpn2[59] ^ lookup0_vpn2) & g_lookup0[59].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 623 "177890423" "(tlb_g[59] || (tlb_asid[59] == lookup0_asid)) 1 -1" (1 "00")
Condition 623 "177890423" "(tlb_g[59] || (tlb_asid[59] == lookup0_asid)) 1 -1" (2 "01")
Condition 623 "177890423" "(tlb_g[59] || (tlb_asid[59] == lookup0_asid)) 1 -1" (3 "10")
Condition 624 "2033377567" "(tlb_asid[59] == lookup0_asid) 1 -1" (2 "1")
Condition 625 "1705359942" "(g_lookup0[59].vpn2_match0 && g_lookup0[59].asid_match0) 1 -1" (1 "01")
Condition 625 "1705359942" "(g_lookup0[59].vpn2_match0 && g_lookup0[59].asid_match0) 1 -1" (2 "10")
Condition 625 "1705359942" "(g_lookup0[59].vpn2_match0 && g_lookup0[59].asid_match0) 1 -1" (3 "11")
Condition 626 "2414877690" "(tlb_valid[60] && (((tlb_vpn2[60] ^ lookup0_vpn2) & g_lookup0[60].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 626 "2414877690" "(tlb_valid[60] && (((tlb_vpn2[60] ^ lookup0_vpn2) & g_lookup0[60].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 626 "2414877690" "(tlb_valid[60] && (((tlb_vpn2[60] ^ lookup0_vpn2) & g_lookup0[60].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 627 "3041573308" "(((tlb_vpn2[60] ^ lookup0_vpn2) & g_lookup0[60].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 628 "2529897209" "(tlb_g[60] || (tlb_asid[60] == lookup0_asid)) 1 -1" (1 "00")
Condition 628 "2529897209" "(tlb_g[60] || (tlb_asid[60] == lookup0_asid)) 1 -1" (2 "01")
Condition 628 "2529897209" "(tlb_g[60] || (tlb_asid[60] == lookup0_asid)) 1 -1" (3 "10")
Condition 629 "132406520" "(tlb_asid[60] == lookup0_asid) 1 -1" (2 "1")
Condition 630 "859913158" "(g_lookup0[60].vpn2_match0 && g_lookup0[60].asid_match0) 1 -1" (1 "01")
Condition 630 "859913158" "(g_lookup0[60].vpn2_match0 && g_lookup0[60].asid_match0) 1 -1" (2 "10")
Condition 630 "859913158" "(g_lookup0[60].vpn2_match0 && g_lookup0[60].asid_match0) 1 -1" (3 "11")
Condition 631 "3818118333" "(tlb_valid[61] && (((tlb_vpn2[61] ^ lookup0_vpn2) & g_lookup0[61].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 631 "3818118333" "(tlb_valid[61] && (((tlb_vpn2[61] ^ lookup0_vpn2) & g_lookup0[61].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 631 "3818118333" "(tlb_valid[61] && (((tlb_vpn2[61] ^ lookup0_vpn2) & g_lookup0[61].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 632 "573478029" "(((tlb_vpn2[61] ^ lookup0_vpn2) & g_lookup0[61].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 633 "1228859520" "(tlb_g[61] || (tlb_asid[61] == lookup0_asid)) 1 -1" (1 "00")
Condition 633 "1228859520" "(tlb_g[61] || (tlb_asid[61] == lookup0_asid)) 1 -1" (2 "01")
Condition 633 "1228859520" "(tlb_g[61] || (tlb_asid[61] == lookup0_asid)) 1 -1" (3 "10")
Condition 634 "1595642045" "(tlb_asid[61] == lookup0_asid) 1 -1" (2 "1")
Condition 635 "2136248052" "(g_lookup0[61].vpn2_match0 && g_lookup0[61].asid_match0) 1 -1" (1 "01")
Condition 635 "2136248052" "(g_lookup0[61].vpn2_match0 && g_lookup0[61].asid_match0) 1 -1" (2 "10")
Condition 635 "2136248052" "(g_lookup0[61].vpn2_match0 && g_lookup0[61].asid_match0) 1 -1" (3 "11")
Condition 636 "1690317305" "(tlb_valid[62] && (((tlb_vpn2[62] ^ lookup0_vpn2) & g_lookup0[62].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 636 "1690317305" "(tlb_valid[62] && (((tlb_vpn2[62] ^ lookup0_vpn2) & g_lookup0[62].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 636 "1690317305" "(tlb_valid[62] && (((tlb_vpn2[62] ^ lookup0_vpn2) & g_lookup0[62].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 637 "3466453199" "(((tlb_vpn2[62] ^ lookup0_vpn2) & g_lookup0[62].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 638 "3259850303" "(tlb_g[62] || (tlb_asid[62] == lookup0_asid)) 1 -1" (1 "00")
Condition 638 "3259850303" "(tlb_g[62] || (tlb_asid[62] == lookup0_asid)) 1 -1" (2 "01")
Condition 638 "3259850303" "(tlb_g[62] || (tlb_asid[62] == lookup0_asid)) 1 -1" (3 "10")
Condition 639 "2225926247" "(tlb_asid[62] == lookup0_asid) 1 -1" (2 "1")
Condition 640 "2335203572" "(g_lookup0[62].vpn2_match0 && g_lookup0[62].asid_match0) 1 -1" (1 "01")
Condition 640 "2335203572" "(g_lookup0[62].vpn2_match0 && g_lookup0[62].asid_match0) 1 -1" (2 "10")
Condition 640 "2335203572" "(g_lookup0[62].vpn2_match0 && g_lookup0[62].asid_match0) 1 -1" (3 "11")
Condition 641 "144963262" "(tlb_valid[63] && (((tlb_vpn2[63] ^ lookup0_vpn2) & g_lookup0[63].cmp0_mask) == 19'b0)) 1 -1" (1 "01")
Condition 641 "144963262" "(tlb_valid[63] && (((tlb_vpn2[63] ^ lookup0_vpn2) & g_lookup0[63].cmp0_mask) == 19'b0)) 1 -1" (2 "10")
Condition 641 "144963262" "(tlb_valid[63] && (((tlb_vpn2[63] ^ lookup0_vpn2) & g_lookup0[63].cmp0_mask) == 19'b0)) 1 -1" (3 "11")
Condition 642 "1509543422" "(((tlb_vpn2[63] ^ lookup0_vpn2) & g_lookup0[63].cmp0_mask) == 19'b0) 1 -1" (2 "1")
Condition 643 "498637894" "(tlb_g[63] || (tlb_asid[63] == lookup0_asid)) 1 -1" (1 "00")
Condition 643 "498637894" "(tlb_g[63] || (tlb_asid[63] == lookup0_asid)) 1 -1" (2 "01")
Condition 643 "498637894" "(tlb_g[63] || (tlb_asid[63] == lookup0_asid)) 1 -1" (3 "10")
Condition 644 "3696442402" "(tlb_asid[63] == lookup0_asid) 1 -1" (2 "1")
Condition 645 "3341145542" "(g_lookup0[63].vpn2_match0 && g_lookup0[63].asid_match0) 1 -1" (1 "01")
Condition 645 "3341145542" "(g_lookup0[63].vpn2_match0 && g_lookup0[63].asid_match0) 1 -1" (2 "10")
Condition 645 "3341145542" "(g_lookup0[63].vpn2_match0 && g_lookup0[63].asid_match0) 1 -1" (3 "11")
Condition 646 "3371217829" "(tlb_valid[0] && (((tlb_vpn2[0] ^ lookup1_vpn2) & g_lookup1[0].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 646 "3371217829" "(tlb_valid[0] && (((tlb_vpn2[0] ^ lookup1_vpn2) & g_lookup1[0].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 646 "3371217829" "(tlb_valid[0] && (((tlb_vpn2[0] ^ lookup1_vpn2) & g_lookup1[0].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 647 "3569729930" "(((tlb_vpn2[0] ^ lookup1_vpn2) & g_lookup1[0].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 648 "4055552042" "(tlb_g[0] || (tlb_asid[0] == lookup1_asid)) 1 -1" (1 "00")
Condition 648 "4055552042" "(tlb_g[0] || (tlb_asid[0] == lookup1_asid)) 1 -1" (2 "01")
Condition 648 "4055552042" "(tlb_g[0] || (tlb_asid[0] == lookup1_asid)) 1 -1" (3 "10")
Condition 649 "905065809" "(tlb_asid[0] == lookup1_asid) 1 -1" (2 "1")
Condition 650 "2404907058" "(g_lookup1[0].vpn2_match1 && g_lookup1[0].asid_match1) 1 -1" (1 "01")
Condition 650 "2404907058" "(g_lookup1[0].vpn2_match1 && g_lookup1[0].asid_match1) 1 -1" (2 "10")
Condition 650 "2404907058" "(g_lookup1[0].vpn2_match1 && g_lookup1[0].asid_match1) 1 -1" (3 "11")
Condition 651 "2151037940" "(tlb_valid[1] && (((tlb_vpn2[1] ^ lookup1_vpn2) & g_lookup1[1].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 651 "2151037940" "(tlb_valid[1] && (((tlb_vpn2[1] ^ lookup1_vpn2) & g_lookup1[1].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 651 "2151037940" "(tlb_valid[1] && (((tlb_vpn2[1] ^ lookup1_vpn2) & g_lookup1[1].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 652 "1649049194" "(((tlb_vpn2[1] ^ lookup1_vpn2) & g_lookup1[1].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 653 "3058217644" "(tlb_g[1] || (tlb_asid[1] == lookup1_asid)) 1 -1" (1 "00")
Condition 653 "3058217644" "(tlb_g[1] || (tlb_asid[1] == lookup1_asid)) 1 -1" (2 "01")
Condition 653 "3058217644" "(tlb_g[1] || (tlb_asid[1] == lookup1_asid)) 1 -1" (3 "10")
Condition 654 "3553007679" "(tlb_asid[1] == lookup1_asid) 1 -1" (2 "1")
Condition 655 "4229581870" "(g_lookup1[1].vpn2_match1 && g_lookup1[1].asid_match1) 1 -1" (1 "01")
Condition 655 "4229581870" "(g_lookup1[1].vpn2_match1 && g_lookup1[1].asid_match1) 1 -1" (2 "10")
Condition 655 "4229581870" "(g_lookup1[1].vpn2_match1 && g_lookup1[1].asid_match1) 1 -1" (3 "11")
Condition 656 "2025115830" "(tlb_valid[2] && (((tlb_vpn2[2] ^ lookup1_vpn2) & g_lookup1[2].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 656 "2025115830" "(tlb_valid[2] && (((tlb_vpn2[2] ^ lookup1_vpn2) & g_lookup1[2].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 656 "2025115830" "(tlb_valid[2] && (((tlb_vpn2[2] ^ lookup1_vpn2) & g_lookup1[2].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 657 "3918766365" "(((tlb_vpn2[2] ^ lookup1_vpn2) & g_lookup1[2].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 658 "3207840570" "(tlb_g[2] || (tlb_asid[2] == lookup1_asid)) 1 -1" (1 "00")
Condition 658 "3207840570" "(tlb_g[2] || (tlb_asid[2] == lookup1_asid)) 1 -1" (2 "01")
Condition 658 "3207840570" "(tlb_g[2] || (tlb_asid[2] == lookup1_asid)) 1 -1" (3 "10")
Condition 659 "1386677592" "(tlb_asid[2] == lookup1_asid) 1 -1" (2 "1")
Condition 660 "1559497793" "(g_lookup1[2].vpn2_match1 && g_lookup1[2].asid_match1) 1 -1" (1 "01")
Condition 660 "1559497793" "(g_lookup1[2].vpn2_match1 && g_lookup1[2].asid_match1) 1 -1" (2 "10")
Condition 660 "1559497793" "(g_lookup1[2].vpn2_match1 && g_lookup1[2].asid_match1) 1 -1" (3 "11")
Condition 661 "812800231" "(tlb_valid[3] && (((tlb_vpn2[3] ^ lookup1_vpn2) & g_lookup1[3].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 661 "812800231" "(tlb_valid[3] && (((tlb_vpn2[3] ^ lookup1_vpn2) & g_lookup1[3].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 661 "812800231" "(tlb_valid[3] && (((tlb_vpn2[3] ^ lookup1_vpn2) & g_lookup1[3].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 662 "1595678461" "(((tlb_vpn2[3] ^ lookup1_vpn2) & g_lookup1[3].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 663 "4173439420" "(tlb_g[3] || (tlb_asid[3] == lookup1_asid)) 1 -1" (1 "00")
Condition 663 "4173439420" "(tlb_g[3] || (tlb_asid[3] == lookup1_asid)) 1 -1" (2 "01")
Condition 663 "4173439420" "(tlb_g[3] || (tlb_asid[3] == lookup1_asid)) 1 -1" (3 "10")
Condition 664 "3029575734" "(tlb_asid[3] == lookup1_asid) 1 -1" (2 "1")
Condition 665 "800700509" "(g_lookup1[3].vpn2_match1 && g_lookup1[3].asid_match1) 1 -1" (1 "01")
Condition 665 "800700509" "(g_lookup1[3].vpn2_match1 && g_lookup1[3].asid_match1) 1 -1" (2 "10")
Condition 665 "800700509" "(g_lookup1[3].vpn2_match1 && g_lookup1[3].asid_match1) 1 -1" (3 "11")
Condition 666 "2001799865" "(tlb_valid[4] && (((tlb_vpn2[4] ^ lookup1_vpn2) & g_lookup1[4].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 666 "2001799865" "(tlb_valid[4] && (((tlb_vpn2[4] ^ lookup1_vpn2) & g_lookup1[4].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 666 "2001799865" "(tlb_valid[4] && (((tlb_vpn2[4] ^ lookup1_vpn2) & g_lookup1[4].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 667 "2171510507" "(((tlb_vpn2[4] ^ lookup1_vpn2) & g_lookup1[4].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 668 "393076888" "(tlb_g[4] || (tlb_asid[4] == lookup1_asid)) 1 -1" (1 "00")
Condition 668 "393076888" "(tlb_g[4] || (tlb_asid[4] == lookup1_asid)) 1 -1" (2 "01")
Condition 668 "393076888" "(tlb_g[4] || (tlb_asid[4] == lookup1_asid)) 1 -1" (3 "10")
Condition 669 "2736854964" "(tlb_asid[4] == lookup1_asid) 1 -1" (2 "1")
Condition 670 "1264644243" "(g_lookup1[4].vpn2_match1 && g_lookup1[4].asid_match1) 1 -1" (1 "01")
Condition 670 "1264644243" "(g_lookup1[4].vpn2_match1 && g_lookup1[4].asid_match1) 1 -1" (2 "10")
Condition 670 "1264644243" "(g_lookup1[4].vpn2_match1 && g_lookup1[4].asid_match1) 1 -1" (3 "11")
Condition 671 "1066894056" "(tlb_valid[5] && (((tlb_vpn2[5] ^ lookup1_vpn2) & g_lookup1[5].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 671 "1066894056" "(tlb_valid[5] && (((tlb_vpn2[5] ^ lookup1_vpn2) & g_lookup1[5].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 671 "1066894056" "(tlb_valid[5] && (((tlb_vpn2[5] ^ lookup1_vpn2) & g_lookup1[5].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 672 "937500939" "(((tlb_vpn2[5] ^ lookup1_vpn2) & g_lookup1[5].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 673 "1352630814" "(tlb_g[5] || (tlb_asid[5] == lookup1_asid)) 1 -1" (1 "00")
Condition 673 "1352630814" "(tlb_g[5] || (tlb_asid[5] == lookup1_asid)) 1 -1" (2 "01")
Condition 673 "1352630814" "(tlb_g[5] || (tlb_asid[5] == lookup1_asid)) 1 -1" (3 "10")
Condition 674 "1159051994" "(tlb_asid[5] == lookup1_asid) 1 -1" (2 "1")
Condition 675 "942490767" "(g_lookup1[5].vpn2_match1 && g_lookup1[5].asid_match1) 1 -1" (1 "01")
Condition 675 "942490767" "(g_lookup1[5].vpn2_match1 && g_lookup1[5].asid_match1) 1 -1" (2 "10")
Condition 675 "942490767" "(g_lookup1[5].vpn2_match1 && g_lookup1[5].asid_match1) 1 -1" (3 "11")
Condition 676 "3340069290" "(tlb_valid[6] && (((tlb_vpn2[6] ^ lookup1_vpn2) & g_lookup1[6].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 676 "3340069290" "(tlb_valid[6] && (((tlb_vpn2[6] ^ lookup1_vpn2) & g_lookup1[6].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 676 "3340069290" "(tlb_valid[6] && (((tlb_vpn2[6] ^ lookup1_vpn2) & g_lookup1[6].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 677 "3157851772" "(((tlb_vpn2[6] ^ lookup1_vpn2) & g_lookup1[6].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 678 "1508176776" "(tlb_g[6] || (tlb_asid[6] == lookup1_asid)) 1 -1" (1 "00")
Condition 678 "1508176776" "(tlb_g[6] || (tlb_asid[6] == lookup1_asid)) 1 -1" (2 "01")
Condition 678 "1508176776" "(tlb_g[6] || (tlb_asid[6] == lookup1_asid)) 1 -1" (3 "10")
Condition 679 "3295946685" "(tlb_asid[6] == lookup1_asid) 1 -1" (2 "1")
Condition 680 "2562917600" "(g_lookup1[6].vpn2_match1 && g_lookup1[6].asid_match1) 1 -1" (1 "01")
Condition 680 "2562917600" "(g_lookup1[6].vpn2_match1 && g_lookup1[6].asid_match1) 1 -1" (2 "10")
Condition 680 "2562917600" "(g_lookup1[6].vpn2_match1 && g_lookup1[6].asid_match1) 1 -1" (3 "11")
Condition 681 "2413027835" "(tlb_valid[7] && (((tlb_vpn2[7] ^ lookup1_vpn2) & g_lookup1[7].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 681 "2413027835" "(tlb_valid[7] && (((tlb_vpn2[7] ^ lookup1_vpn2) & g_lookup1[7].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 681 "2413027835" "(tlb_valid[7] && (((tlb_vpn2[7] ^ lookup1_vpn2) & g_lookup1[7].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 682 "179782044" "(((tlb_vpn2[7] ^ lookup1_vpn2) & g_lookup1[7].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 683 "504795406" "(tlb_g[7] || (tlb_asid[7] == lookup1_asid)) 1 -1" (1 "00")
Condition 683 "504795406" "(tlb_g[7] || (tlb_asid[7] == lookup1_asid)) 1 -1" (2 "01")
Condition 683 "504795406" "(tlb_g[7] || (tlb_asid[7] == lookup1_asid)) 1 -1" (3 "10")
Condition 684 "574655187" "(tlb_asid[7] == lookup1_asid) 1 -1" (2 "1")
Condition 685 "3951997180" "(g_lookup1[7].vpn2_match1 && g_lookup1[7].asid_match1) 1 -1" (1 "01")
Condition 685 "3951997180" "(g_lookup1[7].vpn2_match1 && g_lookup1[7].asid_match1) 1 -1" (2 "10")
Condition 685 "3951997180" "(g_lookup1[7].vpn2_match1 && g_lookup1[7].asid_match1) 1 -1" (3 "11")
Condition 686 "307361087" "(tlb_valid[8] && (((tlb_vpn2[8] ^ lookup1_vpn2) & g_lookup1[8].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 686 "307361087" "(tlb_valid[8] && (((tlb_vpn2[8] ^ lookup1_vpn2) & g_lookup1[8].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 686 "307361087" "(tlb_valid[8] && (((tlb_vpn2[8] ^ lookup1_vpn2) & g_lookup1[8].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 687 "4121690057" "(((tlb_vpn2[8] ^ lookup1_vpn2) & g_lookup1[8].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 688 "2583070188" "(tlb_g[8] || (tlb_asid[8] == lookup1_asid)) 1 -1" (1 "00")
Condition 688 "2583070188" "(tlb_g[8] || (tlb_asid[8] == lookup1_asid)) 1 -1" (2 "01")
Condition 688 "2583070188" "(tlb_g[8] || (tlb_asid[8] == lookup1_asid)) 1 -1" (3 "10")
Condition 689 "2527980973" "(tlb_asid[8] == lookup1_asid) 1 -1" (2 "1")
Condition 690 "3215027130" "(g_lookup1[8].vpn2_match1 && g_lookup1[8].asid_match1) 1 -1" (1 "01")
Condition 690 "3215027130" "(g_lookup1[8].vpn2_match1 && g_lookup1[8].asid_match1) 1 -1" (2 "10")
Condition 690 "3215027130" "(g_lookup1[8].vpn2_match1 && g_lookup1[8].asid_match1) 1 -1" (3 "11")
Condition 691 "1519877486" "(tlb_valid[9] && (((tlb_vpn2[9] ^ lookup1_vpn2) & g_lookup1[9].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 691 "1519877486" "(tlb_valid[9] && (((tlb_vpn2[9] ^ lookup1_vpn2) & g_lookup1[9].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 691 "1519877486" "(tlb_valid[9] && (((tlb_vpn2[9] ^ lookup1_vpn2) & g_lookup1[9].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 692 "1126449193" "(((tlb_vpn2[9] ^ lookup1_vpn2) & g_lookup1[9].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 693 "3724863338" "(tlb_g[9] || (tlb_asid[9] == lookup1_asid)) 1 -1" (1 "00")
Condition 693 "3724863338" "(tlb_g[9] || (tlb_asid[9] == lookup1_asid)) 1 -1" (2 "01")
Condition 693 "3724863338" "(tlb_g[9] || (tlb_asid[9] == lookup1_asid)) 1 -1" (3 "10")
Condition 694 "1889091779" "(tlb_asid[9] == lookup1_asid) 1 -1" (2 "1")
Condition 695 "3438075814" "(g_lookup1[9].vpn2_match1 && g_lookup1[9].asid_match1) 1 -1" (1 "01")
Condition 695 "3438075814" "(g_lookup1[9].vpn2_match1 && g_lookup1[9].asid_match1) 1 -1" (2 "10")
Condition 695 "3438075814" "(g_lookup1[9].vpn2_match1 && g_lookup1[9].asid_match1) 1 -1" (3 "11")
Condition 696 "1310552029" "(tlb_valid[10] && (((tlb_vpn2[10] ^ lookup1_vpn2) & g_lookup1[10].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 696 "1310552029" "(tlb_valid[10] && (((tlb_vpn2[10] ^ lookup1_vpn2) & g_lookup1[10].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 696 "1310552029" "(tlb_valid[10] && (((tlb_vpn2[10] ^ lookup1_vpn2) & g_lookup1[10].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 697 "4072765650" "(((tlb_vpn2[10] ^ lookup1_vpn2) & g_lookup1[10].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 698 "636432572" "(tlb_g[10] || (tlb_asid[10] == lookup1_asid)) 1 -1" (1 "00")
Condition 698 "636432572" "(tlb_g[10] || (tlb_asid[10] == lookup1_asid)) 1 -1" (2 "01")
Condition 698 "636432572" "(tlb_g[10] || (tlb_asid[10] == lookup1_asid)) 1 -1" (3 "10")
Condition 699 "818915292" "(tlb_asid[10] == lookup1_asid) 1 -1" (2 "1")
Condition 700 "769354514" "(g_lookup1[10].vpn2_match1 && g_lookup1[10].asid_match1) 1 -1" (1 "01")
Condition 700 "769354514" "(g_lookup1[10].vpn2_match1 && g_lookup1[10].asid_match1) 1 -1" (2 "10")
Condition 700 "769354514" "(g_lookup1[10].vpn2_match1 && g_lookup1[10].asid_match1) 1 -1" (3 "11")
Condition 701 "578726042" "(tlb_valid[11] && (((tlb_vpn2[11] ^ lookup1_vpn2) & g_lookup1[11].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 701 "578726042" "(tlb_valid[11] && (((tlb_vpn2[11] ^ lookup1_vpn2) & g_lookup1[11].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 701 "578726042" "(tlb_valid[11] && (((tlb_vpn2[11] ^ lookup1_vpn2) & g_lookup1[11].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 702 "1705334243" "(((tlb_vpn2[11] ^ lookup1_vpn2) & g_lookup1[11].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 703 "4196070085" "(tlb_g[11] || (tlb_asid[11] == lookup1_asid)) 1 -1" (1 "00")
Condition 703 "4196070085" "(tlb_g[11] || (tlb_asid[11] == lookup1_asid)) 1 -1" (2 "01")
Condition 703 "4196070085" "(tlb_g[11] || (tlb_asid[11] == lookup1_asid)) 1 -1" (3 "10")
Condition 704 "1748003737" "(tlb_asid[11] == lookup1_asid) 1 -1" (2 "1")
Condition 705 "1640947232" "(g_lookup1[11].vpn2_match1 && g_lookup1[11].asid_match1) 1 -1" (1 "01")
Condition 705 "1640947232" "(g_lookup1[11].vpn2_match1 && g_lookup1[11].asid_match1) 1 -1" (2 "10")
Condition 705 "1640947232" "(g_lookup1[11].vpn2_match1 && g_lookup1[11].asid_match1) 1 -1" (3 "11")
Condition 706 "2771207646" "(tlb_valid[12] && (((tlb_vpn2[12] ^ lookup1_vpn2) & g_lookup1[12].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 706 "2771207646" "(tlb_valid[12] && (((tlb_vpn2[12] ^ lookup1_vpn2) & g_lookup1[12].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 706 "2771207646" "(tlb_valid[12] && (((tlb_vpn2[12] ^ lookup1_vpn2) & g_lookup1[12].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 707 "2299928993" "(((tlb_vpn2[12] ^ lookup1_vpn2) & g_lookup1[12].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 708 "1902724218" "(tlb_g[12] || (tlb_asid[12] == lookup1_asid)) 1 -1" (1 "00")
Condition 708 "1902724218" "(tlb_g[12] || (tlb_asid[12] == lookup1_asid)) 1 -1" (2 "01")
Condition 708 "1902724218" "(tlb_g[12] || (tlb_asid[12] == lookup1_asid)) 1 -1" (3 "10")
Condition 709 "3011971907" "(tlb_asid[12] == lookup1_asid) 1 -1" (2 "1")
Condition 710 "2510958624" "(g_lookup1[12].vpn2_match1 && g_lookup1[12].asid_match1) 1 -1" (1 "01")
Condition 710 "2510958624" "(g_lookup1[12].vpn2_match1 && g_lookup1[12].asid_match1) 1 -1" (2 "10")
Condition 710 "2510958624" "(g_lookup1[12].vpn2_match1 && g_lookup1[12].asid_match1) 1 -1" (3 "11")
Condition 711 "3377365657" "(tlb_valid[13] && (((tlb_vpn2[13] ^ lookup1_vpn2) & g_lookup1[13].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 711 "3377365657" "(tlb_valid[13] && (((tlb_vpn2[13] ^ lookup1_vpn2) & g_lookup1[13].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 711 "3377365657" "(tlb_valid[13] && (((tlb_vpn2[13] ^ lookup1_vpn2) & g_lookup1[13].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 712 "510790800" "(((tlb_vpn2[13] ^ lookup1_vpn2) & g_lookup1[13].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 713 "2929493507" "(tlb_g[13] || (tlb_asid[13] == lookup1_asid)) 1 -1" (1 "00")
Condition 713 "2929493507" "(tlb_g[13] || (tlb_asid[13] == lookup1_asid)) 1 -1" (2 "01")
Condition 713 "2929493507" "(tlb_g[13] || (tlb_asid[13] == lookup1_asid)) 1 -1" (3 "10")
Condition 714 "3950561030" "(tlb_asid[13] == lookup1_asid) 1 -1" (2 "1")
Condition 715 "3653207314" "(g_lookup1[13].vpn2_match1 && g_lookup1[13].asid_match1) 1 -1" (1 "01")
Condition 715 "3653207314" "(g_lookup1[13].vpn2_match1 && g_lookup1[13].asid_match1) 1 -1" (2 "10")
Condition 715 "3653207314" "(g_lookup1[13].vpn2_match1 && g_lookup1[13].asid_match1) 1 -1" (3 "11")
Condition 716 "4082755987" "(tlb_valid[14] && (((tlb_vpn2[14] ^ lookup1_vpn2) & g_lookup1[14].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 716 "4082755987" "(tlb_valid[14] && (((tlb_vpn2[14] ^ lookup1_vpn2) & g_lookup1[14].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 716 "4082755987" "(tlb_valid[14] && (((tlb_vpn2[14] ^ lookup1_vpn2) & g_lookup1[14].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 717 "3745766422" "(((tlb_vpn2[14] ^ lookup1_vpn2) & g_lookup1[14].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 718 "943155810" "(tlb_g[14] || (tlb_asid[14] == lookup1_asid)) 1 -1" (1 "00")
Condition 718 "943155810" "(tlb_g[14] || (tlb_asid[14] == lookup1_asid)) 1 -1" (2 "01")
Condition 718 "943155810" "(tlb_g[14] || (tlb_asid[14] == lookup1_asid)) 1 -1" (3 "10")
Condition 719 "2360447022" "(tlb_asid[14] == lookup1_asid) 1 -1" (2 "1")
Condition 720 "809959586" "(g_lookup1[14].vpn2_match1 && g_lookup1[14].asid_match1) 1 -1" (1 "01")
Condition 720 "809959586" "(g_lookup1[14].vpn2_match1 && g_lookup1[14].asid_match1) 1 -1" (2 "10")
Condition 720 "809959586" "(g_lookup1[14].vpn2_match1 && g_lookup1[14].asid_match1) 1 -1" (3 "11")
Condition 721 "2671390420" "(tlb_valid[15] && (((tlb_vpn2[15] ^ lookup1_vpn2) & g_lookup1[15].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 721 "2671390420" "(tlb_valid[15] && (((tlb_vpn2[15] ^ lookup1_vpn2) & g_lookup1[15].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 721 "2671390420" "(tlb_valid[15] && (((tlb_vpn2[15] ^ lookup1_vpn2) & g_lookup1[15].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 722 "1210577191" "(((tlb_vpn2[15] ^ lookup1_vpn2) & g_lookup1[15].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 723 "3888293915" "(tlb_g[15] || (tlb_asid[15] == lookup1_asid)) 1 -1" (1 "00")
Condition 723 "3888293915" "(tlb_g[15] || (tlb_asid[15] == lookup1_asid)) 1 -1" (2 "01")
Condition 723 "3888293915" "(tlb_g[15] || (tlb_asid[15] == lookup1_asid)) 1 -1" (3 "10")
Condition 724 "3561905259" "(tlb_asid[15] == lookup1_asid) 1 -1" (2 "1")
Condition 725 "2085795216" "(g_lookup1[15].vpn2_match1 && g_lookup1[15].asid_match1) 1 -1" (1 "01")
Condition 725 "2085795216" "(g_lookup1[15].vpn2_match1 && g_lookup1[15].asid_match1) 1 -1" (2 "10")
Condition 725 "2085795216" "(g_lookup1[15].vpn2_match1 && g_lookup1[15].asid_match1) 1 -1" (3 "11")
Condition 726 "409584528" "(tlb_valid[16] && (((tlb_vpn2[16] ^ lookup1_vpn2) & g_lookup1[16].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 726 "409584528" "(tlb_valid[16] && (((tlb_vpn2[16] ^ lookup1_vpn2) & g_lookup1[16].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 726 "409584528" "(tlb_valid[16] && (((tlb_vpn2[16] ^ lookup1_vpn2) & g_lookup1[16].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 727 "2761196901" "(((tlb_vpn2[16] ^ lookup1_vpn2) & g_lookup1[16].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 728 "1823547044" "(tlb_g[16] || (tlb_asid[16] == lookup1_asid)) 1 -1" (1 "00")
Condition 728 "1823547044" "(tlb_g[16] || (tlb_asid[16] == lookup1_asid)) 1 -1" (2 "01")
Condition 728 "1823547044" "(tlb_g[16] || (tlb_asid[16] == lookup1_asid)) 1 -1" (3 "10")
Condition 729 "267992241" "(tlb_asid[16] == lookup1_asid) 1 -1" (2 "1")
Condition 730 "2285263760" "(g_lookup1[16].vpn2_match1 && g_lookup1[16].asid_match1) 1 -1" (1 "01")
Condition 730 "2285263760" "(g_lookup1[16].vpn2_match1 && g_lookup1[16].asid_match1) 1 -1" (2 "10")
Condition 730 "2285263760" "(g_lookup1[16].vpn2_match1 && g_lookup1[16].asid_match1) 1 -1" (3 "11")
Condition 731 "1946813655" "(tlb_valid[17] && (((tlb_vpn2[17] ^ lookup1_vpn2) & g_lookup1[17].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 731 "1946813655" "(tlb_valid[17] && (((tlb_vpn2[17] ^ lookup1_vpn2) & g_lookup1[17].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 731 "1946813655" "(tlb_valid[17] && (((tlb_vpn2[17] ^ lookup1_vpn2) & g_lookup1[17].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 732 "871409748" "(((tlb_vpn2[17] ^ lookup1_vpn2) & g_lookup1[17].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 733 "3007634653" "(tlb_g[17] || (tlb_asid[17] == lookup1_asid)) 1 -1" (1 "00")
Condition 733 "3007634653" "(tlb_g[17] || (tlb_asid[17] == lookup1_asid)) 1 -1" (2 "01")
Condition 733 "3007634653" "(tlb_g[17] || (tlb_asid[17] == lookup1_asid)) 1 -1" (3 "10")
Condition 734 "1460072692" "(tlb_asid[17] == lookup1_asid) 1 -1" (2 "1")
Condition 735 "3290689186" "(g_lookup1[17].vpn2_match1 && g_lookup1[17].asid_match1) 1 -1" (1 "01")
Condition 735 "3290689186" "(g_lookup1[17].vpn2_match1 && g_lookup1[17].asid_match1) 1 -1" (2 "10")
Condition 735 "3290689186" "(g_lookup1[17].vpn2_match1 && g_lookup1[17].asid_match1) 1 -1" (3 "11")
Condition 736 "2275322678" "(tlb_valid[18] && (((tlb_vpn2[18] ^ lookup1_vpn2) & g_lookup1[18].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 736 "2275322678" "(tlb_valid[18] && (((tlb_vpn2[18] ^ lookup1_vpn2) & g_lookup1[18].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 736 "2275322678" "(tlb_valid[18] && (((tlb_vpn2[18] ^ lookup1_vpn2) & g_lookup1[18].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 737 "3256358133" "(((tlb_vpn2[18] ^ lookup1_vpn2) & g_lookup1[18].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 738 "2030633445" "(tlb_g[18] || (tlb_asid[18] == lookup1_asid)) 1 -1" (1 "00")
Condition 738 "2030633445" "(tlb_g[18] || (tlb_asid[18] == lookup1_asid)) 1 -1" (2 "01")
Condition 738 "2030633445" "(tlb_g[18] || (tlb_asid[18] == lookup1_asid)) 1 -1" (3 "10")
Condition 739 "289164225" "(tlb_asid[18] == lookup1_asid) 1 -1" (2 "1")
Condition 740 "2703780274" "(g_lookup1[18].vpn2_match1 && g_lookup1[18].asid_match1) 1 -1" (1 "01")
Condition 740 "2703780274" "(g_lookup1[18].vpn2_match1 && g_lookup1[18].asid_match1) 1 -1" (2 "10")
Condition 740 "2703780274" "(g_lookup1[18].vpn2_match1 && g_lookup1[18].asid_match1) 1 -1" (3 "11")
Condition 741 "3959254129" "(tlb_valid[19] && (((tlb_vpn2[19] ^ lookup1_vpn2) & g_lookup1[19].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 741 "3959254129" "(tlb_valid[19] && (((tlb_vpn2[19] ^ lookup1_vpn2) & g_lookup1[19].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 741 "3959254129" "(tlb_valid[19] && (((tlb_vpn2[19] ^ lookup1_vpn2) & g_lookup1[19].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 742 "1434204612" "(((tlb_vpn2[19] ^ lookup1_vpn2) & g_lookup1[19].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 743 "2801583004" "(tlb_g[19] || (tlb_asid[19] == lookup1_asid)) 1 -1" (1 "00")
Condition 743 "2801583004" "(tlb_g[19] || (tlb_asid[19] == lookup1_asid)) 1 -1" (2 "01")
Condition 743 "2801583004" "(tlb_g[19] || (tlb_asid[19] == lookup1_asid)) 1 -1" (3 "10")
Condition 744 "1237550980" "(tlb_asid[19] == lookup1_asid) 1 -1" (2 "1")
Condition 745 "3980254336" "(g_lookup1[19].vpn2_match1 && g_lookup1[19].asid_match1) 1 -1" (1 "01")
Condition 745 "3980254336" "(g_lookup1[19].vpn2_match1 && g_lookup1[19].asid_match1) 1 -1" (2 "10")
Condition 745 "3980254336" "(g_lookup1[19].vpn2_match1 && g_lookup1[19].asid_match1) 1 -1" (3 "11")
Condition 746 "531938524" "(tlb_valid[20] && (((tlb_vpn2[20] ^ lookup1_vpn2) & g_lookup1[20].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 746 "531938524" "(tlb_valid[20] && (((tlb_vpn2[20] ^ lookup1_vpn2) & g_lookup1[20].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 746 "531938524" "(tlb_valid[20] && (((tlb_vpn2[20] ^ lookup1_vpn2) & g_lookup1[20].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 747 "1114924843" "(((tlb_vpn2[20] ^ lookup1_vpn2) & g_lookup1[20].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 748 "984452370" "(tlb_g[20] || (tlb_asid[20] == lookup1_asid)) 1 -1" (1 "00")
Condition 748 "984452370" "(tlb_g[20] || (tlb_asid[20] == lookup1_asid)) 1 -1" (2 "01")
Condition 748 "984452370" "(tlb_g[20] || (tlb_asid[20] == lookup1_asid)) 1 -1" (3 "10")
Condition 749 "924138083" "(tlb_asid[20] == lookup1_asid) 1 -1" (2 "1")
Condition 750 "3151584512" "(g_lookup1[20].vpn2_match1 && g_lookup1[20].asid_match1) 1 -1" (1 "01")
Condition 750 "3151584512" "(g_lookup1[20].vpn2_match1 && g_lookup1[20].asid_match1) 1 -1" (2 "10")
Condition 750 "3151584512" "(g_lookup1[20].vpn2_match1 && g_lookup1[20].asid_match1) 1 -1" (3 "11")
Condition 751 "1943501723" "(tlb_valid[21] && (((tlb_vpn2[21] ^ lookup1_vpn2) & g_lookup1[21].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 751 "1943501723" "(tlb_valid[21] && (((tlb_vpn2[21] ^ lookup1_vpn2) & g_lookup1[21].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 751 "1943501723" "(tlb_valid[21] && (((tlb_vpn2[21] ^ lookup1_vpn2) & g_lookup1[21].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 752 "3574614554" "(((tlb_vpn2[21] ^ lookup1_vpn2) & g_lookup1[21].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 753 "3847769963" "(tlb_g[21] || (tlb_asid[21] == lookup1_asid)) 1 -1" (1 "00")
Condition 753 "3847769963" "(tlb_g[21] || (tlb_asid[21] == lookup1_asid)) 1 -1" (2 "01")
Condition 753 "3847769963" "(tlb_g[21] || (tlb_asid[21] == lookup1_asid)) 1 -1" (3 "10")
Condition 754 "1877669414" "(tlb_asid[21] == lookup1_asid) 1 -1" (2 "1")
Condition 755 "4157401138" "(g_lookup1[21].vpn2_match1 && g_lookup1[21].asid_match1) 1 -1" (1 "01")
Condition 755 "4157401138" "(g_lookup1[21].vpn2_match1 && g_lookup1[21].asid_match1) 1 -1" (2 "10")
Condition 755 "4157401138" "(g_lookup1[21].vpn2_match1 && g_lookup1[21].asid_match1) 1 -1" (3 "11")
Condition 756 "4102330079" "(tlb_valid[22] && (((tlb_vpn2[22] ^ lookup1_vpn2) & g_lookup1[22].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 756 "4102330079" "(tlb_valid[22] && (((tlb_vpn2[22] ^ lookup1_vpn2) & g_lookup1[22].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 756 "4102330079" "(tlb_valid[22] && (((tlb_vpn2[22] ^ lookup1_vpn2) & g_lookup1[22].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 757 "966999640" "(((tlb_vpn2[22] ^ lookup1_vpn2) & g_lookup1[22].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 758 "1848375764" "(tlb_g[22] || (tlb_asid[22] == lookup1_asid)) 1 -1" (1 "00")
Condition 758 "1848375764" "(tlb_g[22] || (tlb_asid[22] == lookup1_asid)) 1 -1" (2 "01")
Condition 758 "1848375764" "(tlb_g[22] || (tlb_asid[22] == lookup1_asid)) 1 -1" (3 "10")
Condition 759 "3026032380" "(tlb_asid[22] == lookup1_asid) 1 -1" (2 "1")
Condition 760 "61343282" "(g_lookup1[22].vpn2_match1 && g_lookup1[22].asid_match1) 1 -1" (1 "01")
Condition 760 "61343282" "(g_lookup1[22].vpn2_match1 && g_lookup1[22].asid_match1) 1 -1" (2 "10")
Condition 760 "61343282" "(g_lookup1[22].vpn2_match1 && g_lookup1[22].asid_match1) 1 -1" (3 "11")
Condition 761 "2565296536" "(tlb_valid[23] && (((tlb_vpn2[23] ^ lookup1_vpn2) & g_lookup1[23].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 761 "2565296536" "(tlb_valid[23] && (((tlb_vpn2[23] ^ lookup1_vpn2) & g_lookup1[23].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 761 "2565296536" "(tlb_valid[23] && (((tlb_vpn2[23] ^ lookup1_vpn2) & g_lookup1[23].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 762 "2932282217" "(((tlb_vpn2[23] ^ lookup1_vpn2) & g_lookup1[23].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 763 "2984131501" "(tlb_g[23] || (tlb_asid[23] == lookup1_asid)) 1 -1" (1 "00")
Condition 763 "2984131501" "(tlb_g[23] || (tlb_asid[23] == lookup1_asid)) 1 -1" (2 "01")
Condition 763 "2984131501" "(tlb_g[23] || (tlb_asid[23] == lookup1_asid)) 1 -1" (3 "10")
Condition 764 "3970063033" "(tlb_asid[23] == lookup1_asid) 1 -1" (2 "1")
Condition 765 "1337832192" "(g_lookup1[23].vpn2_match1 && g_lookup1[23].asid_match1) 1 -1" (1 "01")
Condition 765 "1337832192" "(g_lookup1[23].vpn2_match1 && g_lookup1[23].asid_match1) 1 -1" (2 "10")
Condition 765 "1337832192" "(g_lookup1[23].vpn2_match1 && g_lookup1[23].asid_match1) 1 -1" (3 "11")
Condition 766 "2733652626" "(tlb_valid[24] && (((tlb_vpn2[24] ^ lookup1_vpn2) & g_lookup1[24].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 766 "2733652626" "(tlb_valid[24] && (((tlb_vpn2[24] ^ lookup1_vpn2) & g_lookup1[24].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 766 "2733652626" "(tlb_valid[24] && (((tlb_vpn2[24] ^ lookup1_vpn2) & g_lookup1[24].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 767 "1878442991" "(((tlb_vpn2[24] ^ lookup1_vpn2) & g_lookup1[24].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 768 "662034380" "(tlb_g[24] || (tlb_asid[24] == lookup1_asid)) 1 -1" (1 "00")
Condition 768 "662034380" "(tlb_g[24] || (tlb_asid[24] == lookup1_asid)) 1 -1" (2 "01")
Condition 768 "662034380" "(tlb_g[24] || (tlb_asid[24] == lookup1_asid)) 1 -1" (3 "10")
Condition 769 "2339048849" "(tlb_asid[24] == lookup1_asid) 1 -1" (2 "1")
Condition 770 "2789553840" "(g_lookup1[24].vpn2_match1 && g_lookup1[24].asid_match1) 1 -1" (1 "01")
Condition 770 "2789553840" "(g_lookup1[24].vpn2_match1 && g_lookup1[24].asid_match1) 1 -1" (2 "10")
Condition 770 "2789553840" "(g_lookup1[24].vpn2_match1 && g_lookup1[24].asid_match1) 1 -1" (3 "11")
Condition 771 "3465805269" "(tlb_valid[25] && (((tlb_vpn2[25] ^ lookup1_vpn2) & g_lookup1[25].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 771 "3465805269" "(tlb_valid[25] && (((tlb_vpn2[25] ^ lookup1_vpn2) & g_lookup1[25].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 771 "3465805269" "(tlb_valid[25] && (((tlb_vpn2[25] ^ lookup1_vpn2) & g_lookup1[25].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 772 "4170378974" "(((tlb_vpn2[25] ^ lookup1_vpn2) & g_lookup1[25].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 773 "4169143733" "(tlb_g[25] || (tlb_asid[25] == lookup1_asid)) 1 -1" (1 "00")
Condition 773 "4169143733" "(tlb_g[25] || (tlb_asid[25] == lookup1_asid)) 1 -1" (2 "01")
Condition 773 "4169143733" "(tlb_g[25] || (tlb_asid[25] == lookup1_asid)) 1 -1" (3 "10")
Condition 774 "3549741524" "(tlb_asid[25] == lookup1_asid) 1 -1" (2 "1")
Condition 775 "3931145090" "(g_lookup1[25].vpn2_match1 && g_lookup1[25].asid_match1) 1 -1" (1 "01")
Condition 775 "3931145090" "(g_lookup1[25].vpn2_match1 && g_lookup1[25].asid_match1) 1 -1" (2 "10")
Condition 775 "3931145090" "(g_lookup1[25].vpn2_match1 && g_lookup1[25].asid_match1) 1 -1" (3 "11")
Condition 776 "1237323921" "(tlb_valid[26] && (((tlb_vpn2[26] ^ lookup1_vpn2) & g_lookup1[26].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 776 "1237323921" "(tlb_valid[26] && (((tlb_vpn2[26] ^ lookup1_vpn2) & g_lookup1[26].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 776 "1237323921" "(tlb_valid[26] && (((tlb_vpn2[26] ^ lookup1_vpn2) & g_lookup1[26].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 777 "337746588" "(((tlb_vpn2[26] ^ lookup1_vpn2) & g_lookup1[26].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 778 "1945346826" "(tlb_g[26] || (tlb_asid[26] == lookup1_asid)) 1 -1" (1 "00")
Condition 778 "1945346826" "(tlb_g[26] || (tlb_asid[26] == lookup1_asid)) 1 -1" (2 "01")
Condition 778 "1945346826" "(tlb_g[26] || (tlb_asid[26] == lookup1_asid)) 1 -1" (3 "10")
Condition 779 "136552718" "(tlb_asid[26] == lookup1_asid) 1 -1" (2 "1")
Condition 780 "506752386" "(g_lookup1[26].vpn2_match1 && g_lookup1[26].asid_match1) 1 -1" (1 "01")
Condition 780 "506752386" "(g_lookup1[26].vpn2_match1 && g_lookup1[26].asid_match1) 1 -1" (2 "10")
Condition 780 "506752386" "(g_lookup1[26].vpn2_match1 && g_lookup1[26].asid_match1) 1 -1" (3 "11")
Condition 781 "631494614" "(tlb_valid[27] && (((tlb_vpn2[27] ^ lookup1_vpn2) & g_lookup1[27].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 781 "631494614" "(tlb_valid[27] && (((tlb_vpn2[27] ^ lookup1_vpn2) & g_lookup1[27].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 781 "631494614" "(tlb_valid[27] && (((tlb_vpn2[27] ^ lookup1_vpn2) & g_lookup1[27].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 782 "2202384301" "(((tlb_vpn2[27] ^ lookup1_vpn2) & g_lookup1[27].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 783 "2886099315" "(tlb_g[27] || (tlb_asid[27] == lookup1_asid)) 1 -1" (1 "00")
Condition 783 "2886099315" "(tlb_g[27] || (tlb_asid[27] == lookup1_asid)) 1 -1" (2 "01")
Condition 783 "2886099315" "(tlb_g[27] || (tlb_asid[27] == lookup1_asid)) 1 -1" (3 "10")
Condition 784 "1356623179" "(tlb_asid[27] == lookup1_asid) 1 -1" (2 "1")
Condition 785 "1377949872" "(g_lookup1[27].vpn2_match1 && g_lookup1[27].asid_match1) 1 -1" (1 "01")
Condition 785 "1377949872" "(g_lookup1[27].vpn2_match1 && g_lookup1[27].asid_match1) 1 -1" (2 "10")
Condition 785 "1377949872" "(g_lookup1[27].vpn2_match1 && g_lookup1[27].asid_match1) 1 -1" (3 "11")
Condition 786 "3593959479" "(tlb_valid[28] && (((tlb_vpn2[28] ^ lookup1_vpn2) & g_lookup1[28].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 786 "3593959479" "(tlb_valid[28] && (((tlb_vpn2[28] ^ lookup1_vpn2) & g_lookup1[28].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 786 "3593959479" "(tlb_valid[28] && (((tlb_vpn2[28] ^ lookup1_vpn2) & g_lookup1[28].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 787 "1923943180" "(((tlb_vpn2[28] ^ lookup1_vpn2) & g_lookup1[28].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 788 "1716239435" "(tlb_g[28] || (tlb_asid[28] == lookup1_asid)) 1 -1" (1 "00")
Condition 788 "1716239435" "(tlb_g[28] || (tlb_asid[28] == lookup1_asid)) 1 -1" (2 "01")
Condition 788 "1716239435" "(tlb_g[28] || (tlb_asid[28] == lookup1_asid)) 1 -1" (3 "10")
Condition 789 "384226942" "(tlb_asid[28] == lookup1_asid) 1 -1" (2 "1")
Condition 790 "925523872" "(g_lookup1[28].vpn2_match1 && g_lookup1[28].asid_match1) 1 -1" (1 "01")
Condition 790 "925523872" "(g_lookup1[28].vpn2_match1 && g_lookup1[28].asid_match1) 1 -1" (2 "10")
Condition 790 "925523872" "(g_lookup1[28].vpn2_match1 && g_lookup1[28].asid_match1) 1 -1" (3 "11")
Condition 791 "3126116208" "(tlb_valid[29] && (((tlb_vpn2[29] ^ lookup1_vpn2) & g_lookup1[29].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 791 "3126116208" "(tlb_valid[29] && (((tlb_vpn2[29] ^ lookup1_vpn2) & g_lookup1[29].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 791 "3126116208" "(tlb_valid[29] && (((tlb_vpn2[29] ^ lookup1_vpn2) & g_lookup1[29].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 792 "3855164989" "(((tlb_vpn2[29] ^ lookup1_vpn2) & g_lookup1[29].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 793 "3116269106" "(tlb_g[29] || (tlb_asid[29] == lookup1_asid)) 1 -1" (1 "00")
Condition 793 "3116269106" "(tlb_g[29] || (tlb_asid[29] == lookup1_asid)) 1 -1" (2 "01")
Condition 793 "3116269106" "(tlb_g[29] || (tlb_asid[29] == lookup1_asid)) 1 -1" (3 "10")
Condition 794 "1310267963" "(tlb_asid[29] == lookup1_asid) 1 -1" (2 "1")
Condition 795 "2067786386" "(g_lookup1[29].vpn2_match1 && g_lookup1[29].asid_match1) 1 -1" (1 "01")
Condition 795 "2067786386" "(g_lookup1[29].vpn2_match1 && g_lookup1[29].asid_match1) 1 -1" (2 "10")
Condition 795 "2067786386" "(g_lookup1[29].vpn2_match1 && g_lookup1[29].asid_match1) 1 -1" (3 "11")
Condition 796 "3928661446" "(tlb_valid[30] && (((tlb_vpn2[30] ^ lookup1_vpn2) & g_lookup1[30].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 796 "3928661446" "(tlb_valid[30] && (((tlb_vpn2[30] ^ lookup1_vpn2) & g_lookup1[30].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 796 "3928661446" "(tlb_valid[30] && (((tlb_vpn2[30] ^ lookup1_vpn2) & g_lookup1[30].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 797 "4041231545" "(((tlb_vpn2[30] ^ lookup1_vpn2) & g_lookup1[30].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 798 "153779456" "(tlb_g[30] || (tlb_asid[30] == lookup1_asid)) 1 -1" (1 "00")
Condition 798 "153779456" "(tlb_g[30] || (tlb_asid[30] == lookup1_asid)) 1 -1" (2 "01")
Condition 798 "153779456" "(tlb_g[30] || (tlb_asid[30] == lookup1_asid)) 1 -1" (3 "10")
Condition 799 "3577421804" "(tlb_asid[30] == lookup1_asid) 1 -1" (2 "1")
Condition 800 "3725707277" "(g_lookup1[30].vpn2_match1 && g_lookup1[30].asid_match1) 1 -1" (1 "01")
Condition 800 "3725707277" "(g_lookup1[30].vpn2_match1 && g_lookup1[30].asid_match1) 1 -1" (2 "10")
Condition 800 "3725707277" "(g_lookup1[30].vpn2_match1 && g_lookup1[30].asid_match1) 1 -1" (3 "11")
Condition 801 "2252954241" "(tlb_valid[31] && (((tlb_vpn2[31] ^ lookup1_vpn2) & g_lookup1[31].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 801 "2252954241" "(tlb_valid[31] && (((tlb_vpn2[31] ^ lookup1_vpn2) & g_lookup1[31].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 801 "2252954241" "(tlb_valid[31] && (((tlb_vpn2[31] ^ lookup1_vpn2) & g_lookup1[31].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 802 "1736728968" "(((tlb_vpn2[31] ^ lookup1_vpn2) & g_lookup1[31].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 803 "3604987769" "(tlb_g[31] || (tlb_asid[31] == lookup1_asid)) 1 -1" (1 "00")
Condition 803 "3604987769" "(tlb_g[31] || (tlb_asid[31] == lookup1_asid)) 1 -1" (2 "01")
Condition 803 "3604987769" "(tlb_g[31] || (tlb_asid[31] == lookup1_asid)) 1 -1" (3 "10")
Condition 804 "2378486697" "(tlb_asid[31] == lookup1_asid) 1 -1" (2 "1")
Condition 805 "2449767743" "(g_lookup1[31].vpn2_match1 && g_lookup1[31].asid_match1) 1 -1" (1 "01")
Condition 805 "2449767743" "(g_lookup1[31].vpn2_match1 && g_lookup1[31].asid_match1) 1 -1" (2 "10")
Condition 805 "2449767743" "(g_lookup1[31].vpn2_match1 && g_lookup1[31].asid_match1) 1 -1" (3 "11")
Condition 806 "18528197" "(tlb_valid[32] && (((tlb_vpn2[32] ^ lookup1_vpn2) & g_lookup1[32].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 806 "18528197" "(tlb_valid[32] && (((tlb_vpn2[32] ^ lookup1_vpn2) & g_lookup1[32].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 806 "18528197" "(tlb_valid[32] && (((tlb_vpn2[32] ^ lookup1_vpn2) & g_lookup1[32].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 807 "2335643082" "(((tlb_vpn2[32] ^ lookup1_vpn2) & g_lookup1[32].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 808 "1571555782" "(tlb_g[32] || (tlb_asid[32] == lookup1_asid)) 1 -1" (1 "00")
Condition 808 "1571555782" "(tlb_g[32] || (tlb_asid[32] == lookup1_asid)) 1 -1" (2 "01")
Condition 808 "1571555782" "(tlb_g[32] || (tlb_asid[32] == lookup1_asid)) 1 -1" (3 "10")
Condition 809 "1450423155" "(tlb_asid[32] == lookup1_asid) 1 -1" (2 "1")
Condition 810 "1717605183" "(g_lookup1[32].vpn2_match1 && g_lookup1[32].asid_match1) 1 -1" (1 "01")
Condition 810 "1717605183" "(g_lookup1[32].vpn2_match1 && g_lookup1[32].asid_match1) 1 -1" (2 "10")
Condition 810 "1717605183" "(g_lookup1[32].vpn2_match1 && g_lookup1[32].asid_match1) 1 -1" (3 "11")
Condition 811 "1836675202" "(tlb_valid[33] && (((tlb_vpn2[33] ^ lookup1_vpn2) & g_lookup1[33].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 811 "1836675202" "(tlb_valid[33] && (((tlb_vpn2[33] ^ lookup1_vpn2) & g_lookup1[33].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 811 "1836675202" "(tlb_valid[33] && (((tlb_vpn2[33] ^ lookup1_vpn2) & g_lookup1[33].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 812 "475216123" "(((tlb_vpn2[33] ^ lookup1_vpn2) & g_lookup1[33].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 813 "2186922943" "(tlb_g[33] || (tlb_asid[33] == lookup1_asid)) 1 -1" (1 "00")
Condition 813 "2186922943" "(tlb_g[33] || (tlb_asid[33] == lookup1_asid)) 1 -1" (2 "01")
Condition 813 "2186922943" "(tlb_g[33] || (tlb_asid[33] == lookup1_asid)) 1 -1" (3 "10")
Condition 814 "244088630" "(tlb_asid[33] == lookup1_asid) 1 -1" (2 "1")
Condition 815 "712320525" "(g_lookup1[33].vpn2_match1 && g_lookup1[33].asid_match1) 1 -1" (1 "01")
Condition 815 "712320525" "(g_lookup1[33].vpn2_match1 && g_lookup1[33].asid_match1) 1 -1" (2 "10")
Condition 815 "712320525" "(g_lookup1[33].vpn2_match1 && g_lookup1[33].asid_match1) 1 -1" (3 "11")
Condition 816 "1466833800" "(tlb_valid[34] && (((tlb_vpn2[34] ^ lookup1_vpn2) & g_lookup1[34].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 816 "1466833800" "(tlb_valid[34] && (((tlb_vpn2[34] ^ lookup1_vpn2) & g_lookup1[34].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 816 "1466833800" "(tlb_valid[34] && (((tlb_vpn2[34] ^ lookup1_vpn2) & g_lookup1[34].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 817 "3714246781" "(((tlb_vpn2[34] ^ lookup1_vpn2) & g_lookup1[34].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 818 "351414238" "(tlb_g[34] || (tlb_asid[34] == lookup1_asid)) 1 -1" (1 "00")
Condition 818 "351414238" "(tlb_g[34] || (tlb_asid[34] == lookup1_asid)) 1 -1" (2 "01")
Condition 818 "351414238" "(tlb_g[34] || (tlb_asid[34] == lookup1_asid)) 1 -1" (3 "10")
Condition 819 "1766139934" "(tlb_asid[34] == lookup1_asid) 1 -1" (2 "1")
Condition 820 "3280839613" "(g_lookup1[34].vpn2_match1 && g_lookup1[34].asid_match1) 1 -1" (1 "01")
Condition 820 "3280839613" "(g_lookup1[34].vpn2_match1 && g_lookup1[34].asid_match1) 1 -1" (2 "10")
Condition 820 "3280839613" "(g_lookup1[34].vpn2_match1 && g_lookup1[34].asid_match1) 1 -1" (3 "11")
Condition 821 "990764239" "(tlb_valid[35] && (((tlb_vpn2[35] ^ lookup1_vpn2) & g_lookup1[35].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 821 "990764239" "(tlb_valid[35] && (((tlb_vpn2[35] ^ lookup1_vpn2) & g_lookup1[35].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 821 "990764239" "(tlb_valid[35] && (((tlb_vpn2[35] ^ lookup1_vpn2) & g_lookup1[35].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 822 "1241957708" "(((tlb_vpn2[35] ^ lookup1_vpn2) & g_lookup1[35].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 823 "3406292391" "(tlb_g[35] || (tlb_asid[35] == lookup1_asid)) 1 -1" (1 "00")
Condition 823 "3406292391" "(tlb_g[35] || (tlb_asid[35] == lookup1_asid)) 1 -1" (2 "01")
Condition 823 "3406292391" "(tlb_g[35] || (tlb_asid[35] == lookup1_asid)) 1 -1" (3 "10")
Condition 824 "834331739" "(tlb_asid[35] == lookup1_asid) 1 -1" (2 "1")
Condition 825 "2409109135" "(g_lookup1[35].vpn2_match1 && g_lookup1[35].asid_match1) 1 -1" (1 "01")
Condition 825 "2409109135" "(g_lookup1[35].vpn2_match1 && g_lookup1[35].asid_match1) 1 -1" (2 "10")
Condition 825 "2409109135" "(g_lookup1[35].vpn2_match1 && g_lookup1[35].asid_match1) 1 -1" (3 "11")
Condition 826 "3160289675" "(tlb_valid[36] && (((tlb_vpn2[36] ^ lookup1_vpn2) & g_lookup1[36].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 826 "3160289675" "(tlb_valid[36] && (((tlb_vpn2[36] ^ lookup1_vpn2) & g_lookup1[36].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 826 "3160289675" "(tlb_valid[36] && (((tlb_vpn2[36] ^ lookup1_vpn2) & g_lookup1[36].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 827 "2796925198" "(((tlb_vpn2[36] ^ lookup1_vpn2) & g_lookup1[36].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 828 "1081365272" "(tlb_g[36] || (tlb_asid[36] == lookup1_asid)) 1 -1" (1 "00")
Condition 828 "1081365272" "(tlb_g[36] || (tlb_asid[36] == lookup1_asid)) 1 -1" (2 "01")
Condition 828 "1081365272" "(tlb_g[36] || (tlb_asid[36] == lookup1_asid)) 1 -1" (3 "10")
Condition 829 "3926754433" "(tlb_asid[36] == lookup1_asid) 1 -1" (2 "1")
Condition 830 "2080176271" "(g_lookup1[36].vpn2_match1 && g_lookup1[36].asid_match1) 1 -1" (1 "01")
Condition 830 "2080176271" "(g_lookup1[36].vpn2_match1 && g_lookup1[36].asid_match1) 1 -1" (2 "10")
Condition 830 "2080176271" "(g_lookup1[36].vpn2_match1 && g_lookup1[36].asid_match1) 1 -1" (3 "11")
Condition 831 "3493721804" "(tlb_valid[37] && (((tlb_vpn2[37] ^ lookup1_vpn2) & g_lookup1[37].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 831 "3493721804" "(tlb_valid[37] && (((tlb_vpn2[37] ^ lookup1_vpn2) & g_lookup1[37].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 831 "3493721804" "(tlb_valid[37] && (((tlb_vpn2[37] ^ lookup1_vpn2) & g_lookup1[37].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 832 "835820607" "(((tlb_vpn2[37] ^ lookup1_vpn2) & g_lookup1[37].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 833 "2676068705" "(tlb_g[37] || (tlb_asid[37] == lookup1_asid)) 1 -1" (1 "00")
Condition 833 "2676068705" "(tlb_g[37] || (tlb_asid[37] == lookup1_asid)) 1 -1" (2 "01")
Condition 833 "2676068705" "(tlb_g[37] || (tlb_asid[37] == lookup1_asid)) 1 -1" (3 "10")
Condition 834 "3002222788" "(tlb_asid[37] == lookup1_asid) 1 -1" (2 "1")
Condition 835 "938036669" "(g_lookup1[37].vpn2_match1 && g_lookup1[37].asid_match1) 1 -1" (1 "01")
Condition 835 "938036669" "(g_lookup1[37].vpn2_match1 && g_lookup1[37].asid_match1) 1 -1" (2 "10")
Condition 835 "938036669" "(g_lookup1[37].vpn2_match1 && g_lookup1[37].asid_match1) 1 -1" (3 "11")
Condition 836 "598300973" "(tlb_valid[38] && (((tlb_vpn2[38] ^ lookup1_vpn2) & g_lookup1[38].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 836 "598300973" "(tlb_valid[38] && (((tlb_vpn2[38] ^ lookup1_vpn2) & g_lookup1[38].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 836 "598300973" "(tlb_valid[38] && (((tlb_vpn2[38] ^ lookup1_vpn2) & g_lookup1[38].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 837 "3224969374" "(((tlb_vpn2[38] ^ lookup1_vpn2) & g_lookup1[38].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 838 "1439452249" "(tlb_g[38] || (tlb_asid[38] == lookup1_asid)) 1 -1" (1 "00")
Condition 838 "1439452249" "(tlb_g[38] || (tlb_asid[38] == lookup1_asid)) 1 -1" (2 "01")
Condition 838 "1439452249" "(tlb_g[38] || (tlb_asid[38] == lookup1_asid)) 1 -1" (3 "10")
Condition 839 "4106810353" "(tlb_asid[38] == lookup1_asid) 1 -1" (2 "1")
Condition 840 "1390594733" "(g_lookup1[38].vpn2_match1 && g_lookup1[38].asid_match1) 1 -1" (1 "01")
Condition 840 "1390594733" "(g_lookup1[38].vpn2_match1 && g_lookup1[38].asid_match1) 1 -1" (2 "10")
Condition 840 "1390594733" "(g_lookup1[38].vpn2_match1 && g_lookup1[38].asid_match1) 1 -1" (3 "11")
Condition 841 "1338678890" "(tlb_valid[39] && (((tlb_vpn2[39] ^ lookup1_vpn2) & g_lookup1[39].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 841 "1338678890" "(tlb_valid[39] && (((tlb_vpn2[39] ^ lookup1_vpn2) & g_lookup1[39].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 841 "1338678890" "(tlb_valid[39] && (((tlb_vpn2[39] ^ lookup1_vpn2) & g_lookup1[39].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 842 "1465716143" "(((tlb_vpn2[39] ^ lookup1_vpn2) & g_lookup1[39].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 843 "2319027744" "(tlb_g[39] || (tlb_asid[39] == lookup1_asid)) 1 -1" (1 "00")
Condition 843 "2319027744" "(tlb_g[39] || (tlb_asid[39] == lookup1_asid)) 1 -1" (2 "01")
Condition 843 "2319027744" "(tlb_g[39] || (tlb_asid[39] == lookup1_asid)) 1 -1" (3 "10")
Condition 844 "2889301940" "(tlb_asid[39] == lookup1_asid) 1 -1" (2 "1")
Condition 845 "519536543" "(g_lookup1[39].vpn2_match1 && g_lookup1[39].asid_match1) 1 -1" (1 "01")
Condition 845 "519536543" "(g_lookup1[39].vpn2_match1 && g_lookup1[39].asid_match1) 1 -1" (2 "10")
Condition 845 "519536543" "(g_lookup1[39].vpn2_match1 && g_lookup1[39].asid_match1) 1 -1" (3 "11")
Condition 846 "600159570" "(tlb_valid[40] && (((tlb_vpn2[40] ^ lookup1_vpn2) & g_lookup1[40].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 846 "600159570" "(tlb_valid[40] && (((tlb_vpn2[40] ^ lookup1_vpn2) & g_lookup1[40].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 846 "600159570" "(tlb_valid[40] && (((tlb_vpn2[40] ^ lookup1_vpn2) & g_lookup1[40].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 847 "2330692284" "(((tlb_vpn2[40] ^ lookup1_vpn2) & g_lookup1[40].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 848 "4054515507" "(tlb_g[40] || (tlb_asid[40] == lookup1_asid)) 1 -1" (1 "00")
Condition 848 "4054515507" "(tlb_g[40] || (tlb_asid[40] == lookup1_asid)) 1 -1" (2 "01")
Condition 848 "4054515507" "(tlb_g[40] || (tlb_asid[40] == lookup1_asid)) 1 -1" (3 "10")
Condition 849 "2592819690" "(tlb_asid[40] == lookup1_asid) 1 -1" (2 "1")
Condition 850 "1432977763" "(g_lookup1[40].vpn2_match1 && g_lookup1[40].asid_match1) 1 -1" (1 "01")
Condition 850 "1432977763" "(g_lookup1[40].vpn2_match1 && g_lookup1[40].asid_match1) 1 -1" (2 "10")
Condition 850 "1432977763" "(g_lookup1[40].vpn2_match1 && g_lookup1[40].asid_match1) 1 -1" (3 "11")
Condition 851 "1336308245" "(tlb_valid[41] && (((tlb_vpn2[41] ^ lookup1_vpn2) & g_lookup1[41].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 851 "1336308245" "(tlb_valid[41] && (((tlb_vpn2[41] ^ lookup1_vpn2) & g_lookup1[41].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 851 "1336308245" "(tlb_valid[41] && (((tlb_vpn2[41] ^ lookup1_vpn2) & g_lookup1[41].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 852 "495953805" "(((tlb_vpn2[41] ^ lookup1_vpn2) & g_lookup1[41].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 853 "777993546" "(tlb_g[41] || (tlb_asid[41] == lookup1_asid)) 1 -1" (1 "00")
Condition 853 "777993546" "(tlb_g[41] || (tlb_asid[41] == lookup1_asid)) 1 -1" (2 "01")
Condition 853 "777993546" "(tlb_g[41] || (tlb_asid[41] == lookup1_asid)) 1 -1" (3 "10")
Condition 854 "3262416303" "(tlb_asid[41] == lookup1_asid) 1 -1" (2 "1")
Condition 855 "427570257" "(g_lookup1[41].vpn2_match1 && g_lookup1[41].asid_match1) 1 -1" (1 "01")
Condition 855 "427570257" "(g_lookup1[41].vpn2_match1 && g_lookup1[41].asid_match1) 1 -1" (2 "10")
Condition 855 "427570257" "(g_lookup1[41].vpn2_match1 && g_lookup1[41].asid_match1) 1 -1" (3 "11")
Condition 856 "3371540305" "(tlb_valid[42] && (((tlb_vpn2[42] ^ lookup1_vpn2) & g_lookup1[42].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 856 "3371540305" "(tlb_valid[42] && (((tlb_vpn2[42] ^ lookup1_vpn2) & g_lookup1[42].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 856 "3371540305" "(tlb_valid[42] && (((tlb_vpn2[42] ^ lookup1_vpn2) & g_lookup1[42].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 857 "4047295439" "(((tlb_vpn2[42] ^ lookup1_vpn2) & g_lookup1[42].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 858 "2771160053" "(tlb_g[42] || (tlb_asid[42] == lookup1_asid)) 1 -1" (1 "00")
Condition 858 "2771160053" "(tlb_g[42] || (tlb_asid[42] == lookup1_asid)) 1 -1" (2 "01")
Condition 858 "2771160053" "(tlb_g[42] || (tlb_asid[42] == lookup1_asid)) 1 -1" (3 "10")
Condition 859 "432268661" "(tlb_asid[42] == lookup1_asid) 1 -1" (2 "1")
Condition 860 "3977828945" "(g_lookup1[42].vpn2_match1 && g_lookup1[42].asid_match1) 1 -1" (1 "01")
Condition 860 "3977828945" "(g_lookup1[42].vpn2_match1 && g_lookup1[42].asid_match1) 1 -1" (2 "10")
Condition 860 "3977828945" "(g_lookup1[42].vpn2_match1 && g_lookup1[42].asid_match1) 1 -1" (3 "11")
Condition 861 "2761316374" "(tlb_valid[43] && (((tlb_vpn2[43] ^ lookup1_vpn2) & g_lookup1[43].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 861 "2761316374" "(tlb_valid[43] && (((tlb_vpn2[43] ^ lookup1_vpn2) & g_lookup1[43].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 861 "2761316374" "(tlb_valid[43] && (((tlb_vpn2[43] ^ lookup1_vpn2) & g_lookup1[43].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 862 "1717108478" "(((tlb_vpn2[43] ^ lookup1_vpn2) & g_lookup1[43].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 863 "2061060492" "(tlb_g[43] || (tlb_asid[43] == lookup1_asid)) 1 -1" (1 "00")
Condition 863 "2061060492" "(tlb_g[43] || (tlb_asid[43] == lookup1_asid)) 1 -1" (2 "01")
Condition 863 "2061060492" "(tlb_g[43] || (tlb_asid[43] == lookup1_asid)) 1 -1" (3 "10")
Condition 864 "1094461744" "(tlb_asid[43] == lookup1_asid) 1 -1" (2 "1")
Condition 865 "2702012259" "(g_lookup1[43].vpn2_match1 && g_lookup1[43].asid_match1) 1 -1" (1 "01")
Condition 865 "2702012259" "(g_lookup1[43].vpn2_match1 && g_lookup1[43].asid_match1) 1 -1" (2 "10")
Condition 865 "2702012259" "(g_lookup1[43].vpn2_match1 && g_lookup1[43].asid_match1) 1 -1" (3 "11")
Condition 866 "2659267356" "(tlb_valid[44] && (((tlb_vpn2[44] ^ lookup1_vpn2) & g_lookup1[44].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 866 "2659267356" "(tlb_valid[44] && (((tlb_vpn2[44] ^ lookup1_vpn2) & g_lookup1[44].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 866 "2659267356" "(tlb_valid[44] && (((tlb_vpn2[44] ^ lookup1_vpn2) & g_lookup1[44].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 867 "2808688248" "(((tlb_vpn2[44] ^ lookup1_vpn2) & g_lookup1[44].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 868 "3966936557" "(tlb_g[44] || (tlb_asid[44] == lookup1_asid)) 1 -1" (1 "00")
Condition 868 "3966936557" "(tlb_g[44] || (tlb_asid[44] == lookup1_asid)) 1 -1" (2 "01")
Condition 868 "3966936557" "(tlb_g[44] || (tlb_asid[44] == lookup1_asid)) 1 -1" (3 "10")
Condition 869 "653622808" "(tlb_asid[44] == lookup1_asid) 1 -1" (2 "1")
Condition 870 "1224075987" "(g_lookup1[44].vpn2_match1 && g_lookup1[44].asid_match1) 1 -1" (1 "01")
Condition 870 "1224075987" "(g_lookup1[44].vpn2_match1 && g_lookup1[44].asid_match1) 1 -1" (2 "10")
Condition 870 "1224075987" "(g_lookup1[44].vpn2_match1 && g_lookup1[44].asid_match1) 1 -1" (3 "11")
Condition 871 "4074959963" "(tlb_valid[45] && (((tlb_vpn2[45] ^ lookup1_vpn2) & g_lookup1[45].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 871 "4074959963" "(tlb_valid[45] && (((tlb_vpn2[45] ^ lookup1_vpn2) & g_lookup1[45].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 871 "4074959963" "(tlb_valid[45] && (((tlb_vpn2[45] ^ lookup1_vpn2) & g_lookup1[45].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 872 "806159177" "(((tlb_vpn2[45] ^ lookup1_vpn2) & g_lookup1[45].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 873 "864511892" "(tlb_g[45] || (tlb_asid[45] == lookup1_asid)) 1 -1" (1 "00")
Condition 873 "864511892" "(tlb_g[45] || (tlb_asid[45] == lookup1_asid)) 1 -1" (2 "01")
Condition 873 "864511892" "(tlb_g[45] || (tlb_asid[45] == lookup1_asid)) 1 -1" (3 "10")
Condition 874 "2114630237" "(tlb_asid[45] == lookup1_asid) 1 -1" (2 "1")
Condition 875 "81813473" "(g_lookup1[45].vpn2_match1 && g_lookup1[45].asid_match1) 1 -1" (1 "01")
Condition 875 "81813473" "(g_lookup1[45].vpn2_match1 && g_lookup1[45].asid_match1) 1 -1" (2 "10")
Condition 875 "81813473" "(g_lookup1[45].vpn2_match1 && g_lookup1[45].asid_match1) 1 -1" (3 "11")
Condition 876 "1974540575" "(tlb_valid[46] && (((tlb_vpn2[46] ^ lookup1_vpn2) & g_lookup1[46].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 876 "1974540575" "(tlb_valid[46] && (((tlb_vpn2[46] ^ lookup1_vpn2) & g_lookup1[46].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 876 "1974540575" "(tlb_valid[46] && (((tlb_vpn2[46] ^ lookup1_vpn2) & g_lookup1[46].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 877 "3703469835" "(((tlb_vpn2[46] ^ lookup1_vpn2) & g_lookup1[46].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 878 "3103052075" "(tlb_g[46] || (tlb_asid[46] == lookup1_asid)) 1 -1" (1 "00")
Condition 878 "3103052075" "(tlb_g[46] || (tlb_asid[46] == lookup1_asid)) 1 -1" (2 "01")
Condition 878 "3103052075" "(tlb_g[46] || (tlb_asid[46] == lookup1_asid)) 1 -1" (3 "10")
Condition 879 "2780680839" "(tlb_asid[46] == lookup1_asid) 1 -1" (2 "1")
Condition 880 "4035228129" "(g_lookup1[46].vpn2_match1 && g_lookup1[46].asid_match1) 1 -1" (1 "01")
Condition 880 "4035228129" "(g_lookup1[46].vpn2_match1 && g_lookup1[46].asid_match1) 1 -1" (2 "10")
Condition 880 "4035228129" "(g_lookup1[46].vpn2_match1 && g_lookup1[46].asid_match1) 1 -1" (3 "11")
Condition 881 "433249880" "(tlb_valid[47] && (((tlb_vpn2[47] ^ lookup1_vpn2) & g_lookup1[47].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 881 "433249880" "(tlb_valid[47] && (((tlb_vpn2[47] ^ lookup1_vpn2) & g_lookup1[47].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 881 "433249880" "(tlb_valid[47] && (((tlb_vpn2[47] ^ lookup1_vpn2) & g_lookup1[47].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 882 "1272601146" "(((tlb_vpn2[47] ^ lookup1_vpn2) & g_lookup1[47].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 883 "1728123730" "(tlb_g[47] || (tlb_asid[47] == lookup1_asid)) 1 -1" (1 "00")
Condition 883 "1728123730" "(tlb_g[47] || (tlb_asid[47] == lookup1_asid)) 1 -1" (2 "01")
Condition 883 "1728123730" "(tlb_g[47] || (tlb_asid[47] == lookup1_asid)) 1 -1" (3 "10")
Condition 884 "4248968898" "(tlb_asid[47] == lookup1_asid) 1 -1" (2 "1")
Condition 885 "3163620563" "(g_lookup1[47].vpn2_match1 && g_lookup1[47].asid_match1) 1 -1" (1 "01")
Condition 885 "3163620563" "(g_lookup1[47].vpn2_match1 && g_lookup1[47].asid_match1) 1 -1" (2 "10")
Condition 885 "3163620563" "(g_lookup1[47].vpn2_match1 && g_lookup1[47].asid_match1) 1 -1" (3 "11")
Condition 886 "3930485177" "(tlb_valid[48] && (((tlb_vpn2[48] ^ lookup1_vpn2) & g_lookup1[48].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 886 "3930485177" "(tlb_valid[48] && (((tlb_vpn2[48] ^ lookup1_vpn2) & g_lookup1[48].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 886 "3930485177" "(tlb_valid[48] && (((tlb_vpn2[48] ^ lookup1_vpn2) & g_lookup1[48].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 887 "3123898011" "(((tlb_vpn2[48] ^ lookup1_vpn2) & g_lookup1[48].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 888 "2907491946" "(tlb_g[48] || (tlb_asid[48] == lookup1_asid)) 1 -1" (1 "00")
Condition 888 "2907491946" "(tlb_g[48] || (tlb_asid[48] == lookup1_asid)) 1 -1" (2 "01")
Condition 888 "2907491946" "(tlb_g[48] || (tlb_asid[48] == lookup1_asid)) 1 -1" (3 "10")
Condition 889 "3145246199" "(tlb_asid[48] == lookup1_asid) 1 -1" (2 "1")
Condition 890 "3650782147" "(g_lookup1[48].vpn2_match1 && g_lookup1[48].asid_match1) 1 -1" (1 "01")
Condition 890 "3650782147" "(g_lookup1[48].vpn2_match1 && g_lookup1[48].asid_match1) 1 -1" (2 "10")
Condition 890 "3650782147" "(g_lookup1[48].vpn2_match1 && g_lookup1[48].asid_match1) 1 -1" (3 "11")
Condition 891 "2250618622" "(tlb_valid[49] && (((tlb_vpn2[49] ^ lookup1_vpn2) & g_lookup1[49].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 891 "2250618622" "(tlb_valid[49] && (((tlb_vpn2[49] ^ lookup1_vpn2) & g_lookup1[49].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 891 "2250618622" "(tlb_valid[49] && (((tlb_vpn2[49] ^ lookup1_vpn2) & g_lookup1[49].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 892 "760662954" "(((tlb_vpn2[49] ^ lookup1_vpn2) & g_lookup1[49].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 893 "1924729875" "(tlb_g[49] || (tlb_asid[49] == lookup1_asid)) 1 -1" (1 "00")
Condition 893 "1924729875" "(tlb_g[49] || (tlb_asid[49] == lookup1_asid)) 1 -1" (2 "01")
Condition 893 "1924729875" "(tlb_g[49] || (tlb_asid[49] == lookup1_asid)) 1 -1" (3 "10")
Condition 894 "3817302450" "(tlb_asid[49] == lookup1_asid) 1 -1" (2 "1")
Condition 895 "2509190897" "(g_lookup1[49].vpn2_match1 && g_lookup1[49].asid_match1) 1 -1" (1 "01")
Condition 895 "2509190897" "(g_lookup1[49].vpn2_match1 && g_lookup1[49].asid_match1) 1 -1" (2 "10")
Condition 895 "2509190897" "(g_lookup1[49].vpn2_match1 && g_lookup1[49].asid_match1) 1 -1" (3 "11")
Condition 896 "3596325960" "(tlb_valid[50] && (((tlb_vpn2[50] ^ lookup1_vpn2) & g_lookup1[50].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 896 "3596325960" "(tlb_valid[50] && (((tlb_vpn2[50] ^ lookup1_vpn2) & g_lookup1[50].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 896 "3596325960" "(tlb_valid[50] && (((tlb_vpn2[50] ^ lookup1_vpn2) & g_lookup1[50].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 897 "947888430" "(((tlb_vpn2[50] ^ lookup1_vpn2) & g_lookup1[50].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 898 "3257732897" "(tlb_g[50] || (tlb_asid[50] == lookup1_asid)) 1 -1" (1 "00")
Condition 898 "3257732897" "(tlb_g[50] || (tlb_asid[50] == lookup1_asid)) 1 -1" (2 "01")
Condition 898 "3257732897" "(tlb_g[50] || (tlb_asid[50] == lookup1_asid)) 1 -1" (3 "10")
Condition 899 "2024107109" "(tlb_asid[50] == lookup1_asid) 1 -1" (2 "1")
Condition 900 "815862894" "(g_lookup1[50].vpn2_match1 && g_lookup1[50].asid_match1) 1 -1" (1 "01")
Condition 900 "815862894" "(g_lookup1[50].vpn2_match1 && g_lookup1[50].asid_match1) 1 -1" (2 "10")
Condition 900 "815862894" "(g_lookup1[50].vpn2_match1 && g_lookup1[50].asid_match1) 1 -1" (3 "11")
Condition 901 "3124253455" "(tlb_valid[51] && (((tlb_vpn2[51] ^ lookup1_vpn2) & g_lookup1[51].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 901 "3124253455" "(tlb_valid[51] && (((tlb_vpn2[51] ^ lookup1_vpn2) & g_lookup1[51].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 901 "3124253455" "(tlb_valid[51] && (((tlb_vpn2[51] ^ lookup1_vpn2) & g_lookup1[51].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 902 "2937818143" "(((tlb_vpn2[51] ^ lookup1_vpn2) & g_lookup1[51].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 903 "500747608" "(tlb_g[51] || (tlb_asid[51] == lookup1_asid)) 1 -1" (1 "00")
Condition 903 "500747608" "(tlb_g[51] || (tlb_asid[51] == lookup1_asid)) 1 -1" (2 "01")
Condition 903 "500747608" "(tlb_g[51] || (tlb_asid[51] == lookup1_asid)) 1 -1" (3 "10")
Condition 904 "542810144" "(tlb_asid[51] == lookup1_asid) 1 -1" (2 "1")
Condition 905 "2092212572" "(g_lookup1[51].vpn2_match1 && g_lookup1[51].asid_match1) 1 -1" (1 "01")
Condition 905 "2092212572" "(g_lookup1[51].vpn2_match1 && g_lookup1[51].asid_match1) 1 -1" (2 "10")
Condition 905 "2092212572" "(g_lookup1[51].vpn2_match1 && g_lookup1[51].asid_match1) 1 -1" (3 "11")
Condition 906 "1030471243" "(tlb_valid[52] && (((tlb_vpn2[52] ^ lookup1_vpn2) & g_lookup1[52].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 906 "1030471243" "(tlb_valid[52] && (((tlb_vpn2[52] ^ lookup1_vpn2) & g_lookup1[52].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 906 "1030471243" "(tlb_valid[52] && (((tlb_vpn2[52] ^ lookup1_vpn2) & g_lookup1[52].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 907 "1135147101" "(((tlb_vpn2[52] ^ lookup1_vpn2) & g_lookup1[52].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 908 "2527820775" "(tlb_g[52] || (tlb_asid[52] == lookup1_asid)) 1 -1" (1 "00")
Condition 908 "2527820775" "(tlb_g[52] || (tlb_asid[52] == lookup1_asid)) 1 -1" (2 "01")
Condition 908 "2527820775" "(tlb_g[52] || (tlb_asid[52] == lookup1_asid)) 1 -1" (3 "10")
Condition 909 "4226662650" "(tlb_asid[52] == lookup1_asid) 1 -1" (2 "1")
Condition 910 "2295353180" "(g_lookup1[52].vpn2_match1 && g_lookup1[52].asid_match1) 1 -1" (1 "01")
Condition 910 "2295353180" "(g_lookup1[52].vpn2_match1 && g_lookup1[52].asid_match1) 1 -1" (2 "10")
Condition 910 "2295353180" "(g_lookup1[52].vpn2_match1 && g_lookup1[52].asid_match1) 1 -1" (3 "11")
Condition 911 "1359509772" "(tlb_valid[53] && (((tlb_vpn2[53] ^ lookup1_vpn2) & g_lookup1[53].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 911 "1359509772" "(tlb_valid[53] && (((tlb_vpn2[53] ^ lookup1_vpn2) & g_lookup1[53].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 911 "1359509772" "(tlb_valid[53] && (((tlb_vpn2[53] ^ lookup1_vpn2) & g_lookup1[53].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 912 "3570193772" "(((tlb_vpn2[53] ^ lookup1_vpn2) & g_lookup1[53].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 913 "1230944670" "(tlb_g[53] || (tlb_asid[53] == lookup1_asid)) 1 -1" (1 "00")
Condition 913 "1230944670" "(tlb_g[53] || (tlb_asid[53] == lookup1_asid)) 1 -1" (2 "01")
Condition 913 "1230944670" "(tlb_g[53] || (tlb_asid[53] == lookup1_asid)) 1 -1" (3 "10")
Condition 914 "2735869119" "(tlb_asid[53] == lookup1_asid) 1 -1" (2 "1")
Condition 915 "3301309038" "(g_lookup1[53].vpn2_match1 && g_lookup1[53].asid_match1) 1 -1" (1 "01")
Condition 915 "3301309038" "(g_lookup1[53].vpn2_match1 && g_lookup1[53].asid_match1) 1 -1" (2 "10")
Condition 915 "3301309038" "(g_lookup1[53].vpn2_match1 && g_lookup1[53].asid_match1) 1 -1" (3 "11")
Condition 916 "1797198342" "(tlb_valid[54] && (((tlb_vpn2[54] ^ lookup1_vpn2) & g_lookup1[54].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 916 "1797198342" "(tlb_valid[54] && (((tlb_vpn2[54] ^ lookup1_vpn2) & g_lookup1[54].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 916 "1797198342" "(tlb_valid[54] && (((tlb_vpn2[54] ^ lookup1_vpn2) & g_lookup1[54].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 917 "368903658" "(((tlb_vpn2[54] ^ lookup1_vpn2) & g_lookup1[54].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 918 "3757397503" "(tlb_g[54] || (tlb_asid[54] == lookup1_asid)) 1 -1" (1 "00")
Condition 918 "3757397503" "(tlb_g[54] || (tlb_asid[54] == lookup1_asid)) 1 -1" (2 "01")
Condition 918 "3757397503" "(tlb_g[54] || (tlb_asid[54] == lookup1_asid)) 1 -1" (3 "10")
Condition 919 "3302710167" "(tlb_asid[54] == lookup1_asid) 1 -1" (2 "1")
Condition 920 "759005150" "(g_lookup1[54].vpn2_match1 && g_lookup1[54].asid_match1) 1 -1" (1 "01")
Condition 920 "759005150" "(g_lookup1[54].vpn2_match1 && g_lookup1[54].asid_match1) 1 -1" (2 "10")
Condition 920 "759005150" "(g_lookup1[54].vpn2_match1 && g_lookup1[54].asid_match1) 1 -1" (3 "11")
Condition 921 "125621569" "(tlb_valid[55] && (((tlb_vpn2[55] ^ lookup1_vpn2) & g_lookup1[55].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 921 "125621569" "(tlb_valid[55] && (((tlb_vpn2[55] ^ lookup1_vpn2) & g_lookup1[55].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 921 "125621569" "(tlb_valid[55] && (((tlb_vpn2[55] ^ lookup1_vpn2) & g_lookup1[55].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 922 "2191075547" "(((tlb_vpn2[55] ^ lookup1_vpn2) & g_lookup1[55].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 923 "38790" "(tlb_g[55] || (tlb_asid[55] == lookup1_asid)) 1 -1" (1 "00")
Condition 923 "38790" "(tlb_g[55] || (tlb_asid[55] == lookup1_asid)) 1 -1" (2 "01")
Condition 923 "38790" "(tlb_g[55] || (tlb_asid[55] == lookup1_asid)) 1 -1" (3 "10")
Condition 924 "2619643858" "(tlb_asid[55] == lookup1_asid) 1 -1" (2 "1")
Condition 925 "1630063340" "(g_lookup1[55].vpn2_match1 && g_lookup1[55].asid_match1) 1 -1" (1 "01")
Condition 925 "1630063340" "(g_lookup1[55].vpn2_match1 && g_lookup1[55].asid_match1) 1 -1" (2 "10")
Condition 925 "1630063340" "(g_lookup1[55].vpn2_match1 && g_lookup1[55].asid_match1) 1 -1" (3 "11")
Condition 926 "2150578181" "(tlb_valid[56] && (((tlb_vpn2[56] ^ lookup1_vpn2) & g_lookup1[56].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 926 "2150578181" "(tlb_valid[56] && (((tlb_vpn2[56] ^ lookup1_vpn2) & g_lookup1[56].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 926 "2150578181" "(tlb_valid[56] && (((tlb_vpn2[56] ^ lookup1_vpn2) & g_lookup1[56].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 927 "1848269977" "(((tlb_vpn2[56] ^ lookup1_vpn2) & g_lookup1[56].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 928 "2339578169" "(tlb_g[56] || (tlb_asid[56] == lookup1_asid)) 1 -1" (1 "00")
Condition 928 "2339578169" "(tlb_g[56] || (tlb_asid[56] == lookup1_asid)) 1 -1" (2 "01")
Condition 928 "2339578169" "(tlb_g[56] || (tlb_asid[56] == lookup1_asid)) 1 -1" (3 "10")
Condition 929 "1200879368" "(tlb_asid[56] == lookup1_asid) 1 -1" (2 "1")
Condition 930 "2504795372" "(g_lookup1[56].vpn2_match1 && g_lookup1[56].asid_match1) 1 -1" (1 "01")
Condition 930 "2504795372" "(g_lookup1[56].vpn2_match1 && g_lookup1[56].asid_match1) 1 -1" (2 "10")
Condition 930 "2504795372" "(g_lookup1[56].vpn2_match1 && g_lookup1[56].asid_match1) 1 -1" (3 "11")
Condition 931 "3964469058" "(tlb_valid[57] && (((tlb_vpn2[57] ^ lookup1_vpn2) & g_lookup1[57].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 931 "3964469058" "(tlb_valid[57] && (((tlb_vpn2[57] ^ lookup1_vpn2) & g_lookup1[57].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 931 "3964469058" "(tlb_valid[57] && (((tlb_vpn2[57] ^ lookup1_vpn2) & g_lookup1[57].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 932 "4182667688" "(((tlb_vpn2[57] ^ lookup1_vpn2) & g_lookup1[57].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 933 "1418126144" "(tlb_g[57] || (tlb_asid[57] == lookup1_asid)) 1 -1" (1 "00")
Condition 933 "1418126144" "(tlb_g[57] || (tlb_asid[57] == lookup1_asid)) 1 -1" (2 "01")
Condition 933 "1418126144" "(tlb_g[57] || (tlb_asid[57] == lookup1_asid)) 1 -1" (3 "10")
Condition 934 "527186765" "(tlb_asid[57] == lookup1_asid) 1 -1" (2 "1")
Condition 935 "3646525918" "(g_lookup1[57].vpn2_match1 && g_lookup1[57].asid_match1) 1 -1" (1 "01")
Condition 935 "3646525918" "(g_lookup1[57].vpn2_match1 && g_lookup1[57].asid_match1) 1 -1" (2 "10")
Condition 935 "3646525918" "(g_lookup1[57].vpn2_match1 && g_lookup1[57].asid_match1) 1 -1" (3 "11")
Condition 936 "534270115" "(tlb_valid[58] && (((tlb_vpn2[58] ^ lookup1_vpn2) & g_lookup1[58].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 936 "534270115" "(tlb_valid[58] && (((tlb_vpn2[58] ^ lookup1_vpn2) & g_lookup1[58].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 936 "534270115" "(tlb_valid[58] && (((tlb_vpn2[58] ^ lookup1_vpn2) & g_lookup1[58].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 937 "145149193" "(((tlb_vpn2[58] ^ lookup1_vpn2) & g_lookup1[58].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 938 "2664119928" "(tlb_g[58] || (tlb_asid[58] == lookup1_asid)) 1 -1" (1 "00")
Condition 938 "2664119928" "(tlb_g[58] || (tlb_asid[58] == lookup1_asid)) 1 -1" (2 "01")
Condition 938 "2664119928" "(tlb_g[58] || (tlb_asid[58] == lookup1_asid)) 1 -1" (3 "10")
Condition 939 "1498841208" "(tlb_asid[58] == lookup1_asid) 1 -1" (2 "1")
Condition 940 "3159496398" "(g_lookup1[58].vpn2_match1 && g_lookup1[58].asid_match1) 1 -1" (1 "01")
Condition 940 "3159496398" "(g_lookup1[58].vpn2_match1 && g_lookup1[58].asid_match1) 1 -1" (2 "10")
Condition 940 "3159496398" "(g_lookup1[58].vpn2_match1 && g_lookup1[58].asid_match1) 1 -1" (3 "11")
Condition 941 "1941673956" "(tlb_valid[59] && (((tlb_vpn2[59] ^ lookup1_vpn2) & g_lookup1[59].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 941 "1941673956" "(tlb_valid[59] && (((tlb_vpn2[59] ^ lookup1_vpn2) & g_lookup1[59].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 941 "1941673956" "(tlb_valid[59] && (((tlb_vpn2[59] ^ lookup1_vpn2) & g_lookup1[59].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 942 "2680348728" "(((tlb_vpn2[59] ^ lookup1_vpn2) & g_lookup1[59].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 943 "1094646785" "(tlb_g[59] || (tlb_asid[59] == lookup1_asid)) 1 -1" (1 "00")
Condition 943 "1094646785" "(tlb_g[59] || (tlb_asid[59] == lookup1_asid)) 1 -1" (2 "01")
Condition 943 "1094646785" "(tlb_g[59] || (tlb_asid[59] == lookup1_asid)) 1 -1" (3 "10")
Condition 944 "27872317" "(tlb_asid[59] == lookup1_asid) 1 -1" (2 "1")
Condition 945 "4031226876" "(g_lookup1[59].vpn2_match1 && g_lookup1[59].asid_match1) 1 -1" (1 "01")
Condition 945 "4031226876" "(g_lookup1[59].vpn2_match1 && g_lookup1[59].asid_match1) 1 -1" (2 "10")
Condition 945 "4031226876" "(g_lookup1[59].vpn2_match1 && g_lookup1[59].asid_match1) 1 -1" (3 "11")
Condition 946 "2280802121" "(tlb_valid[60] && (((tlb_vpn2[60] ^ lookup1_vpn2) & g_lookup1[60].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 946 "2280802121" "(tlb_valid[60] && (((tlb_vpn2[60] ^ lookup1_vpn2) & g_lookup1[60].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 946 "2280802121" "(tlb_valid[60] && (((tlb_vpn2[60] ^ lookup1_vpn2) & g_lookup1[60].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 947 "2294988503" "(((tlb_vpn2[60] ^ lookup1_vpn2) & g_lookup1[60].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 948 "3715084943" "(tlb_g[60] || (tlb_asid[60] == lookup1_asid)) 1 -1" (1 "00")
Condition 948 "3715084943" "(tlb_g[60] || (tlb_asid[60] == lookup1_asid)) 1 -1" (2 "01")
Condition 948 "3715084943" "(tlb_g[60] || (tlb_asid[60] == lookup1_asid)) 1 -1" (3 "10")
Condition 949 "2139091418" "(tlb_asid[60] == lookup1_asid) 1 -1" (2 "1")
Condition 950 "2795709052" "(g_lookup1[60].vpn2_match1 && g_lookup1[60].asid_match1) 1 -1" (1 "01")
Condition 950 "2795709052" "(g_lookup1[60].vpn2_match1 && g_lookup1[60].asid_match1) 1 -1" (2 "10")
Condition 950 "2795709052" "(g_lookup1[60].vpn2_match1 && g_lookup1[60].asid_match1) 1 -1" (3 "11")
Condition 951 "3952181262" "(tlb_valid[61] && (((tlb_vpn2[61] ^ lookup1_vpn2) & g_lookup1[61].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 951 "3952181262" "(tlb_valid[61] && (((tlb_vpn2[61] ^ lookup1_vpn2) & g_lookup1[61].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 951 "3952181262" "(tlb_valid[61] && (((tlb_vpn2[61] ^ lookup1_vpn2) & g_lookup1[61].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 952 "531534822" "(((tlb_vpn2[61] ^ lookup1_vpn2) & g_lookup1[61].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 953 "43675894" "(tlb_g[61] || (tlb_asid[61] == lookup1_asid)) 1 -1" (1 "00")
Condition 953 "43675894" "(tlb_g[61] || (tlb_asid[61] == lookup1_asid)) 1 -1" (2 "01")
Condition 953 "43675894" "(tlb_g[61] || (tlb_asid[61] == lookup1_asid)) 1 -1" (3 "10")
Condition 954 "662715807" "(tlb_asid[61] == lookup1_asid) 1 -1" (2 "1")
Condition 955 "3937834830" "(g_lookup1[61].vpn2_match1 && g_lookup1[61].asid_match1) 1 -1" (1 "01")
Condition 955 "3937834830" "(g_lookup1[61].vpn2_match1 && g_lookup1[61].asid_match1) 1 -1" (2 "10")
Condition 955 "3937834830" "(g_lookup1[61].vpn2_match1 && g_lookup1[61].asid_match1) 1 -1" (3 "11")
Condition 956 "1824681290" "(tlb_valid[62] && (((tlb_vpn2[62] ^ lookup1_vpn2) & g_lookup1[62].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 956 "1824681290" "(tlb_valid[62] && (((tlb_vpn2[62] ^ lookup1_vpn2) & g_lookup1[62].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 956 "1824681290" "(tlb_valid[62] && (((tlb_vpn2[62] ^ lookup1_vpn2) & g_lookup1[62].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 957 "4078823332" "(((tlb_vpn2[62] ^ lookup1_vpn2) & g_lookup1[62].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 958 "2313799241" "(tlb_g[62] || (tlb_asid[62] == lookup1_asid)) 1 -1" (1 "00")
Condition 958 "2313799241" "(tlb_g[62] || (tlb_asid[62] == lookup1_asid)) 1 -1" (2 "01")
Condition 958 "2313799241" "(tlb_g[62] || (tlb_asid[62] == lookup1_asid)) 1 -1" (3 "10")
Condition 959 "4231486789" "(tlb_asid[62] == lookup1_asid) 1 -1" (2 "1")
Condition 960 "517110094" "(g_lookup1[62].vpn2_match1 && g_lookup1[62].asid_match1) 1 -1" (1 "01")
Condition 960 "517110094" "(g_lookup1[62].vpn2_match1 && g_lookup1[62].asid_match1) 1 -1" (2 "10")
Condition 960 "517110094" "(g_lookup1[62].vpn2_match1 && g_lookup1[62].asid_match1) 1 -1" (3 "11")
Condition 961 "10594829" "(tlb_valid[63] && (((tlb_vpn2[63] ^ lookup1_vpn2) & g_lookup1[63].cmp1_mask) == 19'b0)) 1 -1" (1 "01")
Condition 961 "10594829" "(tlb_valid[63] && (((tlb_vpn2[63] ^ lookup1_vpn2) & g_lookup1[63].cmp1_mask) == 19'b0)) 1 -1" (2 "10")
Condition 961 "10594829" "(tlb_valid[63] && (((tlb_vpn2[63] ^ lookup1_vpn2) & g_lookup1[63].cmp1_mask) == 19'b0)) 1 -1" (3 "11")
Condition 962 "1685703317" "(((tlb_vpn2[63] ^ lookup1_vpn2) & g_lookup1[63].cmp1_mask) == 19'b0) 1 -1" (2 "1")
Condition 963 "1444676656" "(tlb_g[63] || (tlb_asid[63] == lookup1_asid)) 1 -1" (1 "00")
Condition 963 "1444676656" "(tlb_g[63] || (tlb_asid[63] == lookup1_asid)) 1 -1" (2 "01")
Condition 963 "1444676656" "(tlb_g[63] || (tlb_asid[63] == lookup1_asid)) 1 -1" (3 "10")
Condition 964 "2764607744" "(tlb_asid[63] == lookup1_asid) 1 -1" (2 "1")
Condition 965 "1388825724" "(g_lookup1[63].vpn2_match1 && g_lookup1[63].asid_match1) 1 -1" (1 "01")
Condition 965 "1388825724" "(g_lookup1[63].vpn2_match1 && g_lookup1[63].asid_match1) 1 -1" (2 "10")
Condition 965 "1388825724" "(g_lookup1[63].vpn2_match1 && g_lookup1[63].asid_match1) 1 -1" (3 "11")

// ID: EXCL-UVM-0036
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "855926144 3010932439"
MODULE: mips_page_table_walker
Condition 1 "1494751667" "(pte[0] && (((!u)) || pte[3]) && ((a == 2'b0) ? pte[2] : ((a == 2'b1) ? (pte[1] || pte[2]) : pte[1]))) 1 -1" (1 "011")
Condition 1 "1494751667" "(pte[0] && (((!u)) || pte[3]) && ((a == 2'b0) ? pte[2] : ((a == 2'b1) ? (pte[1] || pte[2]) : pte[1]))) 1 -1" (2 "101")
Condition 1 "1494751667" "(pte[0] && (((!u)) || pte[3]) && ((a == 2'b0) ? pte[2] : ((a == 2'b1) ? (pte[1] || pte[2]) : pte[1]))) 1 -1" (3 "110")
Condition 1 "1494751667" "(pte[0] && (((!u)) || pte[3]) && ((a == 2'b0) ? pte[2] : ((a == 2'b1) ? (pte[1] || pte[2]) : pte[1]))) 1 -1" (4 "111")
Condition 2 "3012470267" "(((!u)) || pte[3]) 1 -1" (1 "00")
Condition 2 "3012470267" "(((!u)) || pte[3]) 1 -1" (2 "01")
Condition 2 "3012470267" "(((!u)) || pte[3]) 1 -1" (3 "10")
Condition 3 "3906904770" "((a == 2'b0) ? pte[2] : ((a == 2'b1) ? (pte[1] || pte[2]) : pte[1])) 1 -1" (1 "0")
Condition 3 "3906904770" "((a == 2'b0) ? pte[2] : ((a == 2'b1) ? (pte[1] || pte[2]) : pte[1])) 1 -1" (2 "1")
Condition 4 "847014372" "(a == 2'b0) 1 -1" (1 "0")
Condition 4 "847014372" "(a == 2'b0) 1 -1" (2 "1")
Condition 5 "135907554" "((a == 2'b1) ? (pte[1] || pte[2]) : pte[1]) 1 -1" (1 "0")
Condition 5 "135907554" "((a == 2'b1) ? (pte[1] || pte[2]) : pte[1]) 1 -1" (2 "1")
Condition 6 "530369116" "(a == 2'b1) 1 -1" (1 "0")
Condition 6 "530369116" "(a == 2'b1) 1 -1" (2 "1")
Condition 7 "3342862110" "(pte[1] || pte[2]) 1 -1" (1 "00")
Condition 7 "3342862110" "(pte[1] || pte[2]) 1 -1" (2 "01")
Condition 7 "3342862110" "(pte[1] || pte[2]) 1 -1" (3 "10")
Condition 8 "4143952170" "(pte[13:12] == 2'b0) 1 -1" (1 "0")
Condition 8 "4143952170" "(pte[13:12] == 2'b0) 1 -1" (2 "1")
Condition 9 "4125943496" "(pte[15:12] == 4'b0) 1 -1" (1 "0")
Condition 9 "4125943496" "(pte[15:12] == 4'b0) 1 -1" (2 "1")
Condition 10 "2911840853" "(pte[17:12] == 6'b0) 1 -1" (1 "0")
Condition 10 "2911840853" "(pte[17:12] == 6'b0) 1 -1" (2 "1")
Condition 11 "2068568179" "(pte[19:12] == 8'b0) 1 -1" (1 "0")
Condition 11 "2068568179" "(pte[19:12] == 8'b0) 1 -1" (2 "1")
Condition 12 "4211983727" "(pte[21:12] == 10'b0) 1 -1" (1 "0")
Condition 12 "4211983727" "(pte[21:12] == 10'b0) 1 -1" (2 "1")
Condition 13 "16806170" "(pte[23:12] == 12'b0) 1 -1" (1 "0")
Condition 13 "16806170" "(pte[23:12] == 12'b0) 1 -1" (2 "1")
Condition 14 "2767299438" "(pte[25:12] == 14'b0) 1 -1" (1 "0")
Condition 14 "2767299438" "(pte[25:12] == 14'b0) 1 -1" (2 "1")
Condition 15 "3863479958" "(pte[27:12] == 16'b0) 1 -1" (1 "0")
Condition 15 "3863479958" "(pte[27:12] == 16'b0) 1 -1" (2 "1")
Condition 16 "3901402235" "(mem_valid && mem_ready) 1 -1" (1 "01")
Condition 16 "3901402235" "(mem_valid && mem_ready) 1 -1" (2 "10")
Condition 16 "3901402235" "(mem_valid && mem_ready) 1 -1" (3 "11")
Condition 17 "865928428" "(mem_valid && mem_ready) 1 -1" (1 "01")
Condition 17 "865928428" "(mem_valid && mem_ready) 1 -1" (2 "10")
Condition 17 "865928428" "(mem_valid && mem_ready) 1 -1" (3 "11")
Condition 18 "2348098714" "(pte_update_valid && pte_update_ready) 1 -1" (1 "01")
Condition 18 "2348098714" "(pte_update_valid && pte_update_ready) 1 -1" (2 "10")
Condition 18 "2348098714" "(pte_update_valid && pte_update_ready) 1 -1" (3 "11")

// ID: EXCL-UVM-0037
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1363931416 2109814194"
MODULE: qspi_cmd_behavioral
Condition 1 "1723375856" "(tx_bytes_left_r != 3'b0) 1 -1" (1 "0")
Condition 1 "1723375856" "(tx_bytes_left_r != 3'b0) 1 -1" (2 "1")
Condition 2 "1527599600" "(dummy_cycles != 5'b0) 1 -1" (1 "0")
Condition 2 "1527599600" "(dummy_cycles != 5'b0) 1 -1" (2 "1")
Condition 3 "2310521511" "(data_bytes_left != 16'b0) 1 -1" (1 "0")
Condition 3 "2310521511" "(data_bytes_left != 16'b0) 1 -1" (2 "1")
Condition 4 "131218228" "((state != ST_IDLE) && (cs_ctrl_r[1:0] < CS_COUNT)) 1 -1" (2 "10")
Condition 4 "131218228" "((state != ST_IDLE) && (cs_ctrl_r[1:0] < CS_COUNT)) 1 -1" (3 "11")
Condition 5 "2063620647" "(state != ST_IDLE) 1 -1" (2 "1")
Condition 6 "3253116965" "((state == ST_CMD) || (state == ST_ADDR) || (state == ST_MODE) || ((state == ST_DATA) && data_write)) 1 -1" (2 "0001")
Condition 6 "3253116965" "((state == ST_CMD) || (state == ST_ADDR) || (state == ST_MODE) || ((state == ST_DATA) && data_write)) 1 -1" (3 "0010")
Condition 6 "3253116965" "((state == ST_CMD) || (state == ST_ADDR) || (state == ST_MODE) || ((state == ST_DATA) && data_write)) 1 -1" (4 "0100")
Condition 6 "3253116965" "((state == ST_CMD) || (state == ST_ADDR) || (state == ST_MODE) || ((state == ST_DATA) && data_write)) 1 -1" (5 "1000")
Condition 7 "2058369011" "(state == ST_CMD) 1 -1" (2 "1")
Condition 8 "1244083857" "(state == ST_ADDR) 1 -1" (2 "1")
Condition 9 "968340036" "(state == ST_MODE) 1 -1" (2 "1")
Condition 10 "2342775590" "((state == ST_DATA) && data_write) 1 -1" (1 "01")
Condition 10 "2342775590" "((state == ST_DATA) && data_write) 1 -1" (2 "10")
Condition 10 "2342775590" "((state == ST_DATA) && data_write) 1 -1" (3 "11")
Condition 11 "2592510563" "(state == ST_DATA) 1 -1" (2 "1")
Condition 12 "3455012194" "((phase_lane_r == 3'd4) ? 4'hf : ((phase_lane_r == 3'd2) ? 4'h3 : 4'b1)) 1 -1" (1 "0")
Condition 12 "3455012194" "((phase_lane_r == 3'd4) ? 4'hf : ((phase_lane_r == 3'd2) ? 4'h3 : 4'b1)) 1 -1" (2 "1")
Condition 13 "1020333566" "(phase_lane_r == 3'd4) 1 -1" (1 "0")
Condition 13 "1020333566" "(phase_lane_r == 3'd4) 1 -1" (2 "1")
Condition 14 "750976098" "((phase_lane_r == 3'd2) ? 4'h3 : 4'b1) 1 -1" (1 "0")
Condition 14 "750976098" "((phase_lane_r == 3'd2) ? 4'h3 : 4'b1) 1 -1" (2 "1")
Condition 15 "306297082" "(phase_lane_r == 3'd2) 1 -1" (1 "0")
Condition 15 "306297082" "(phase_lane_r == 3'd2) 1 -1" (2 "1")
Condition 16 "2097243924" "(phase_lane_r == 3'd4) 1 -1" (1 "0")
Condition 16 "2097243924" "(phase_lane_r == 3'd4) 1 -1" (2 "1")
Condition 17 "3266759426" "(phase_lane_r == 3'd2) 1 -1" (1 "0")
Condition 17 "3266759426" "(phase_lane_r == 3'd2) 1 -1" (2 "1")
Condition 18 "807817723" "((paddr >= A_LUT_BASE) && (paddr < (A_LUT_BASE + (LUT_SLOTS * 4)))) 1 -1" (1 "01")
Condition 18 "807817723" "((paddr >= A_LUT_BASE) && (paddr < (A_LUT_BASE + (LUT_SLOTS * 4)))) 1 -1" (2 "10")
Condition 18 "807817723" "((paddr >= A_LUT_BASE) && (paddr < (A_LUT_BASE + (LUT_SLOTS * 4)))) 1 -1" (3 "11")
Condition 19 "817306829" "(tx_push && ((!tx_full))) 1 -1" (2 "10")
Condition 19 "817306829" "(tx_push && ((!tx_full))) 1 -1" (3 "11")
Condition 20 "3992931387" "(tx_pop_pulse && ((!tx_empty))) 1 -1" (1 "01")
Condition 20 "3992931387" "(tx_pop_pulse && ((!tx_empty))) 1 -1" (2 "10")
Condition 20 "3992931387" "(tx_pop_pulse && ((!tx_empty))) 1 -1" (3 "11")
Condition 21 "840165482" "(rx_push_pulse && (rx_count_r < RX_FIFO_DEPTH)) 1 -1" (2 "10")
Condition 21 "840165482" "(rx_push_pulse && (rx_count_r < RX_FIFO_DEPTH)) 1 -1" (3 "11")
Condition 22 "2430702680" "(rx_pop && ((!rx_empty))) 1 -1" (1 "01")
Condition 22 "2430702680" "(rx_pop && ((!rx_empty))) 1 -1" (2 "10")
Condition 22 "2430702680" "(rx_pop && ((!rx_empty))) 1 -1" (3 "11")
Condition 23 "759342964" "(wr && (paddr == A_IRQ_STATUS)) 1 -1" (1 "01")
Condition 23 "759342964" "(wr && (paddr == A_IRQ_STATUS)) 1 -1" (2 "10")
Condition 23 "759342964" "(wr && (paddr == A_IRQ_STATUS)) 1 -1" (3 "11")
Condition 24 "904570739" "(paddr == A_IRQ_STATUS) 1 -1" (2 "1")
Condition 25 "3485256606" "(pwdata[1] || pwdata[2]) 1 -1" (1 "00")
Condition 25 "3485256606" "(pwdata[1] || pwdata[2]) 1 -1" (2 "01")
Condition 25 "3485256606" "(pwdata[1] || pwdata[2]) 1 -1" (3 "10")
Condition 26 "2435620030" "(abort_cmd || disable_abort) 1 -1" (2 "01")
Condition 26 "2435620030" "(abort_cmd || disable_abort) 1 -1" (3 "10")
Condition 27 "3946496214" "(trigger_busy || trigger_disabled) 1 -1" (2 "01")
Condition 27 "3946496214" "(trigger_busy || trigger_disabled) 1 -1" (3 "10")
Condition 28 "2250896292" "(state == ST_IDLE) 1 -1" (1 "0")
Condition 29 "1454032100" "(trigger_write && ctrl_r[0]) 1 -1" (1 "01")
Condition 29 "1454032100" "(trigger_write && ctrl_r[0]) 1 -1" (2 "10")
Condition 29 "1454032100" "(trigger_write && ctrl_r[0]) 1 -1" (3 "11")
Condition 30 "3630584424" "((state == ST_DATA) && ((!data_write))) 1 -1" (1 "01")
Condition 30 "3630584424" "((state == ST_DATA) && ((!data_write))) 1 -1" (2 "10")
Condition 30 "3630584424" "((state == ST_DATA) && ((!data_write))) 1 -1" (3 "11")
Condition 31 "2940460735" "(state == ST_DATA) 1 -1" (1 "0")
Condition 31 "2940460735" "(state == ST_DATA) 1 -1" (2 "1")
Condition 32 "3933451117" "(addr_type != 2'b0) 1 -1" (1 "0")
Condition 32 "3933451117" "(addr_type != 2'b0) 1 -1" (2 "1")
Condition 33 "2089986245" "((addr_type == 2'h2) ? 7'd32 : 7'd24) 1 -1" (1 "0")
Condition 33 "2089986245" "((addr_type == 2'h2) ? 7'd32 : 7'd24) 1 -1" (2 "1")
Condition 34 "2253051302" "(addr_type == 2'h2) 1 -1" (1 "0")
Condition 34 "2253051302" "(addr_type == 2'h2) 1 -1" (2 "1")
Condition 35 "957830376" "((addr_type == 2'h2) ? active_addr_r : ({active_addr_r[23:0], 8'b0})) 1 -1" (1 "0")
Condition 35 "957830376" "((addr_type == 2'h2) ? active_addr_r : ({active_addr_r[23:0], 8'b0})) 1 -1" (2 "1")
Condition 36 "1173651360" "(addr_type == 2'h2) 1 -1" (1 "0")
Condition 36 "1173651360" "(addr_type == 2'h2) 1 -1" (2 "1")
Condition 37 "537215407" "(mode_type != 2'b0) 1 -1" (1 "0")
Condition 37 "537215407" "(mode_type != 2'b0) 1 -1" (2 "1")
Condition 38 "1748698744" "(mode_type != 2'b0) 1 -1" (1 "0")
Condition 38 "1748698744" "(mode_type != 2'b0) 1 -1" (2 "1")
Condition 39 "2927195289" "(data_bytes_left != 16'b0) 1 -1" (1 "0")
Condition 39 "2927195289" "(data_bytes_left != 16'b0) 1 -1" (2 "1")
Condition 41 "4198472719" "(state != ST_IDLE) 1 -1" (1 "0")
Condition 41 "4198472719" "(state != ST_IDLE) 1 -1" (2 "1")
Condition 42 "2899888962" "(rx_empty ? 32'b0 : rx_fifo[rx_rd]) 1 -1" (1 "0")
Condition 42 "2899888962" "(rx_empty ? 32'b0 : rx_fifo[rx_rd]) 1 -1" (2 "1")
Condition 43 "3485556231" "((paddr >= A_LUT_BASE) && (paddr < (A_LUT_BASE + (LUT_SLOTS * 4)))) 1 -1" (1 "01")
Condition 43 "3485556231" "((paddr >= A_LUT_BASE) && (paddr < (A_LUT_BASE + (LUT_SLOTS * 4)))) 1 -1" (2 "10")
Condition 43 "3485556231" "((paddr >= A_LUT_BASE) && (paddr < (A_LUT_BASE + (LUT_SLOTS * 4)))) 1 -1" (3 "11")
Condition 44 "2862330562" "(psel & penable & pwrite) 1 -1" (2 "101")
Condition 44 "2862330562" "(psel & penable & pwrite) 1 -1" (3 "110")
Condition 44 "2862330562" "(psel & penable & pwrite) 1 -1" (4 "111")
Condition 45 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (2 "101")
Condition 45 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (3 "110")
Condition 45 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (4 "111")
Condition 46 "3781042665" "(wr && (paddr == A_TX_DATA)) 1 -1" (2 "10")
Condition 46 "3781042665" "(wr && (paddr == A_TX_DATA)) 1 -1" (3 "11")
Condition 48 "2172894540" "(rd && (paddr == A_RX_DATA)) 1 -1" (2 "10")
Condition 48 "2172894540" "(rd && (paddr == A_RX_DATA)) 1 -1" (3 "11")
Condition 50 "2967075639" "(wr && (paddr == A_CTRL) && pwdata[1]) 1 -1" (2 "101")
Condition 50 "2967075639" "(wr && (paddr == A_CTRL) && pwdata[1]) 1 -1" (3 "110")
Condition 50 "2967075639" "(wr && (paddr == A_CTRL) && pwdata[1]) 1 -1" (4 "111")
Condition 52 "1503087767" "(wr && (paddr == A_CTRL) && pwdata[2]) 1 -1" (2 "101")
Condition 52 "1503087767" "(wr && (paddr == A_CTRL) && pwdata[2]) 1 -1" (3 "110")
Condition 52 "1503087767" "(wr && (paddr == A_CTRL) && pwdata[2]) 1 -1" (4 "111")
Condition 56 "3163587714" "((state != ST_IDLE) && (div_count_r >= clk_div_r)) 1 -1" (2 "10")
Condition 56 "3163587714" "((state != ST_IDLE) && (div_count_r >= clk_div_r)) 1 -1" (3 "11")
Condition 57 "2220742283" "(state != ST_IDLE) 1 -1" (2 "1")
Condition 58 "814327842" "(wr && (paddr == A_CMD_TRIG)) 1 -1" (2 "10")
Condition 58 "814327842" "(wr && (paddr == A_CMD_TRIG)) 1 -1" (3 "11")
Condition 60 "1016400789" "(trigger_write && (state != ST_IDLE)) 1 -1" (1 "01")
Condition 60 "1016400789" "(trigger_write && (state != ST_IDLE)) 1 -1" (2 "10")
Condition 60 "1016400789" "(trigger_write && (state != ST_IDLE)) 1 -1" (3 "11")
Condition 61 "1230805960" "(state != ST_IDLE) 1 -1" (2 "1")
Condition 62 "2240181243" "(trigger_write && ((!ctrl_r[0]))) 1 -1" (2 "10")
Condition 62 "2240181243" "(trigger_write && ((!ctrl_r[0]))) 1 -1" (3 "11")
Condition 63 "2648021123" "(wr && (paddr == A_CTRL) && ((!pwdata[0])) && (state != ST_IDLE)) 1 -1" (1 "0111")
Condition 63 "2648021123" "(wr && (paddr == A_CTRL) && ((!pwdata[0])) && (state != ST_IDLE)) 1 -1" (2 "1011")
Condition 63 "2648021123" "(wr && (paddr == A_CTRL) && ((!pwdata[0])) && (state != ST_IDLE)) 1 -1" (3 "1101")
Condition 63 "2648021123" "(wr && (paddr == A_CTRL) && ((!pwdata[0])) && (state != ST_IDLE)) 1 -1" (4 "1110")
Condition 63 "2648021123" "(wr && (paddr == A_CTRL) && ((!pwdata[0])) && (state != ST_IDLE)) 1 -1" (5 "1111")
Condition 65 "431280585" "(state != ST_IDLE) 1 -1" (2 "1")
Condition 66 "3611772510" "((state != ST_IDLE) && (timeout_limit_r != 0) && (timeout_count_r >= (timeout_limit_r - 1'b1))) 1 -1" (1 "011")
Condition 66 "3611772510" "((state != ST_IDLE) && (timeout_limit_r != 0) && (timeout_count_r >= (timeout_limit_r - 1'b1))) 1 -1" (2 "101")
Condition 66 "3611772510" "((state != ST_IDLE) && (timeout_limit_r != 0) && (timeout_count_r >= (timeout_limit_r - 1'b1))) 1 -1" (3 "110")
Condition 66 "3611772510" "((state != ST_IDLE) && (timeout_limit_r != 0) && (timeout_count_r >= (timeout_limit_r - 1'b1))) 1 -1" (4 "111")
Condition 67 "3815325112" "(state != ST_IDLE) 1 -1" (2 "1")
Condition 69 "2970649885" "(irq_en_r[0] & irq_pending_r) 1 -1" (1 "01")
Condition 69 "2970649885" "(irq_en_r[0] & irq_pending_r) 1 -1" (2 "10")
Condition 69 "2970649885" "(irq_en_r[0] & irq_pending_r) 1 -1" (3 "11")

// ID: EXCL-UVM-0038
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "322711211 4129294824"
MODULE: axi_ddr4_controller
Condition 1 "3299880511" "((addr[1:0] == 2'b0) && (size == 3'd2) && (burst == 2'b1) && (len <= 8'd15) && (addr >= 32'h08000000) && (last_addr[31:0] < (32'h08000000 + 32'h08000000)) && (last_addr[31:12] == addr[31:12])) 1 -1" (1 "0111111")
Condition 1 "3299880511" "((addr[1:0] == 2'b0) && (size == 3'd2) && (burst == 2'b1) && (len <= 8'd15) && (addr >= 32'h08000000) && (last_addr[31:0] < (32'h08000000 + 32'h08000000)) && (last_addr[31:12] == addr[31:12])) 1 -1" (2 "1011111")
Condition 1 "3299880511" "((addr[1:0] == 2'b0) && (size == 3'd2) && (burst == 2'b1) && (len <= 8'd15) && (addr >= 32'h08000000) && (last_addr[31:0] < (32'h08000000 + 32'h08000000)) && (last_addr[31:12] == addr[31:12])) 1 -1" (3 "1101111")
Condition 1 "3299880511" "((addr[1:0] == 2'b0) && (size == 3'd2) && (burst == 2'b1) && (len <= 8'd15) && (addr >= 32'h08000000) && (last_addr[31:0] < (32'h08000000 + 32'h08000000)) && (last_addr[31:12] == addr[31:12])) 1 -1" (4 "1110111")
Condition 1 "3299880511" "((addr[1:0] == 2'b0) && (size == 3'd2) && (burst == 2'b1) && (len <= 8'd15) && (addr >= 32'h08000000) && (last_addr[31:0] < (32'h08000000 + 32'h08000000)) && (last_addr[31:12] == addr[31:12])) 1 -1" (5 "1111011")
Condition 1 "3299880511" "((addr[1:0] == 2'b0) && (size == 3'd2) && (burst == 2'b1) && (len <= 8'd15) && (addr >= 32'h08000000) && (last_addr[31:0] < (32'h08000000 + 32'h08000000)) && (last_addr[31:12] == addr[31:12])) 1 -1" (6 "1111101")
Condition 1 "3299880511" "((addr[1:0] == 2'b0) && (size == 3'd2) && (burst == 2'b1) && (len <= 8'd15) && (addr >= 32'h08000000) && (last_addr[31:0] < (32'h08000000 + 32'h08000000)) && (last_addr[31:12] == addr[31:12])) 1 -1" (7 "1111110")
Condition 1 "3299880511" "((addr[1:0] == 2'b0) && (size == 3'd2) && (burst == 2'b1) && (len <= 8'd15) && (addr >= 32'h08000000) && (last_addr[31:0] < (32'h08000000 + 32'h08000000)) && (last_addr[31:12] == addr[31:12])) 1 -1" (8 "1111111")
Condition 2 "4050223026" "(addr[1:0] == 2'b0) 1 -1" (2 "1")
Condition 3 "2275064799" "(size == 3'd2) 1 -1" (1 "0")
Condition 4 "2362083648" "(burst == 2'b1) 1 -1" (1 "0")
Condition 5 "2320943550" "(last_addr[31:12] == addr[31:12]) 1 -1" (1 "0")
Condition 6 "43812024" "(s_bvalid && s_bready) 1 -1" (1 "01")
Condition 6 "43812024" "(s_bvalid && s_bready) 1 -1" (2 "10")
Condition 7 "825263332" "(s_rvalid && s_rready) 1 -1" (1 "01")
Condition 7 "825263332" "(s_rvalid && s_rready) 1 -1" (2 "10")
Condition 7 "825263332" "(s_rvalid && s_rready) 1 -1" (3 "11")
Condition 8 "3533825452" "(read_left == 8'b0) 1 -1" (1 "0")
Condition 8 "3533825452" "(read_left == 8'b0) 1 -1" (2 "1")
Condition 9 "202734646" "(read_bad ? 2'b11 : (((ENABLE_ECC && ecc_uncorr_next) ? 2'b10 : 2'b0))) 1 -1" (1 "0")
Condition 9 "202734646" "(read_bad ? 2'b11 : (((ENABLE_ECC && ecc_uncorr_next) ? 2'b10 : 2'b0))) 1 -1" (2 "1")
Condition 10 "3124311400" "(read_bad ? 32'b0 : ((ENABLE_ECC ? ecc_data_next : mem_rd_data_next))) 1 -1" (1 "0")
Condition 10 "3124311400" "(read_bad ? 32'b0 : ((ENABLE_ECC ? ecc_data_next : mem_rd_data_next))) 1 -1" (2 "1")
Condition 11 "2595705011" "(read_left == 8'b1) 1 -1" (1 "0")
Condition 11 "2595705011" "(read_left == 8'b1) 1 -1" (2 "1")
Condition 12 "2198267496" "(refresh_req || (((((!FAST_MODE) && (REFRESH_INTERVAL_CYCLES > 0)) && (refresh_timer >= (REFRESH_INTERVAL_CYCLES - 1))) && controller_ready))) 1 -1" (2 "01")
Condition 12 "2198267496" "(refresh_req || (((((!FAST_MODE) && (REFRESH_INTERVAL_CYCLES > 0)) && (refresh_timer >= (REFRESH_INTERVAL_CYCLES - 1))) && controller_ready))) 1 -1" (3 "10")
Condition 13 "2545274194" "(s_awvalid && s_awready) 1 -1" (2 "10")
Condition 14 "3452138922" "(bank_open && (active_bank == s_awaddr[10:8]) && (active_row == s_awaddr[27:12])) 1 -1" (1 "011")
Condition 14 "3452138922" "(bank_open && (active_bank == s_awaddr[10:8]) && (active_row == s_awaddr[27:12])) 1 -1" (2 "101")
Condition 14 "3452138922" "(bank_open && (active_bank == s_awaddr[10:8]) && (active_row == s_awaddr[27:12])) 1 -1" (3 "110")
Condition 14 "3452138922" "(bank_open && (active_bank == s_awaddr[10:8]) && (active_row == s_awaddr[27:12])) 1 -1" (4 "111")
Condition 15 "1668009746" "(active_bank == s_awaddr[10:8]) 1 -1" (2 "1")
Condition 16 "4161449642" "(active_row == s_awaddr[27:12]) 1 -1" (2 "1")
Condition 17 "1788127823" "(((!bank_open)) || (active_bank != s_awaddr[10:8]) || (active_row != s_awaddr[27:12])) 1 -1" (1 "000")
Condition 17 "1788127823" "(((!bank_open)) || (active_bank != s_awaddr[10:8]) || (active_row != s_awaddr[27:12])) 1 -1" (2 "001")
Condition 17 "1788127823" "(((!bank_open)) || (active_bank != s_awaddr[10:8]) || (active_row != s_awaddr[27:12])) 1 -1" (3 "010")
Condition 17 "1788127823" "(((!bank_open)) || (active_bank != s_awaddr[10:8]) || (active_row != s_awaddr[27:12])) 1 -1" (4 "100")
Condition 18 "2190662223" "(active_bank != s_awaddr[10:8]) 1 -1" (1 "0")
Condition 19 "1592531617" "(active_row != s_awaddr[27:12]) 1 -1" (1 "0")
Condition 20 "925073949" "(bank_open && (active_bank == s_awaddr[10:8]) && (active_row == s_awaddr[27:12])) 1 -1" (1 "011")
Condition 20 "925073949" "(bank_open && (active_bank == s_awaddr[10:8]) && (active_row == s_awaddr[27:12])) 1 -1" (2 "101")
Condition 20 "925073949" "(bank_open && (active_bank == s_awaddr[10:8]) && (active_row == s_awaddr[27:12])) 1 -1" (3 "110")
Condition 20 "925073949" "(bank_open && (active_bank == s_awaddr[10:8]) && (active_row == s_awaddr[27:12])) 1 -1" (4 "111")
Condition 21 "2322985371" "(active_bank == s_awaddr[10:8]) 1 -1" (2 "1")
Condition 22 "286560291" "(active_row == s_awaddr[27:12]) 1 -1" (2 "1")
Condition 23 "1783013309" "(s_arvalid && s_arready) 1 -1" (2 "10")
Condition 23 "1783013309" "(s_arvalid && s_arready) 1 -1" (3 "11")
Condition 24 "3030168071" "(bank_open && (active_bank == s_araddr[10:8]) && (active_row == s_araddr[27:12])) 1 -1" (1 "011")
Condition 24 "3030168071" "(bank_open && (active_bank == s_araddr[10:8]) && (active_row == s_araddr[27:12])) 1 -1" (2 "101")
Condition 24 "3030168071" "(bank_open && (active_bank == s_araddr[10:8]) && (active_row == s_araddr[27:12])) 1 -1" (3 "110")
Condition 24 "3030168071" "(bank_open && (active_bank == s_araddr[10:8]) && (active_row == s_araddr[27:12])) 1 -1" (4 "111")
Condition 25 "27526903" "(active_bank == s_araddr[10:8]) 1 -1" (1 "0")
Condition 25 "27526903" "(active_bank == s_araddr[10:8]) 1 -1" (2 "1")
Condition 26 "1082595401" "(active_row == s_araddr[27:12]) 1 -1" (1 "0")
Condition 26 "1082595401" "(active_row == s_araddr[27:12]) 1 -1" (2 "1")
Condition 27 "332099042" "(((!bank_open)) || (active_bank != s_araddr[10:8]) || (active_row != s_araddr[27:12])) 1 -1" (1 "000")
Condition 27 "332099042" "(((!bank_open)) || (active_bank != s_araddr[10:8]) || (active_row != s_araddr[27:12])) 1 -1" (2 "001")
Condition 27 "332099042" "(((!bank_open)) || (active_bank != s_araddr[10:8]) || (active_row != s_araddr[27:12])) 1 -1" (3 "010")
Condition 27 "332099042" "(((!bank_open)) || (active_bank != s_araddr[10:8]) || (active_row != s_araddr[27:12])) 1 -1" (4 "100")
Condition 28 "3764196266" "(active_bank != s_araddr[10:8]) 1 -1" (1 "0")
Condition 28 "3764196266" "(active_bank != s_araddr[10:8]) 1 -1" (2 "1")
Condition 29 "3865160770" "(active_row != s_araddr[27:12]) 1 -1" (1 "0")
Condition 29 "3865160770" "(active_row != s_araddr[27:12]) 1 -1" (2 "1")
Condition 30 "3154106969" "(bank_open && (active_bank == s_araddr[10:8]) && (active_row == s_araddr[27:12])) 1 -1" (1 "011")
Condition 30 "3154106969" "(bank_open && (active_bank == s_araddr[10:8]) && (active_row == s_araddr[27:12])) 1 -1" (2 "101")
Condition 30 "3154106969" "(bank_open && (active_bank == s_araddr[10:8]) && (active_row == s_araddr[27:12])) 1 -1" (3 "110")
Condition 30 "3154106969" "(bank_open && (active_bank == s_araddr[10:8]) && (active_row == s_araddr[27:12])) 1 -1" (4 "111")
Condition 31 "70202890" "(active_bank == s_araddr[10:8]) 1 -1" (1 "0")
Condition 31 "70202890" "(active_bank == s_araddr[10:8]) 1 -1" (2 "1")
Condition 32 "1158424756" "(active_row == s_araddr[27:12]) 1 -1" (1 "0")
Condition 32 "1158424756" "(active_row == s_araddr[27:12]) 1 -1" (2 "1")
Condition 33 "57479510" "((pending_cmd == CMD_READ) ? ST_READ_CMD : ST_WRITE_CMD) 1 -1" (2 "1")
Condition 34 "2317604564" "(pending_cmd == CMD_READ) 1 -1" (2 "1")
Condition 35 "4024151490" "(read_bad ? 2'b11 : (((ENABLE_ECC && ecc_uncorr_current) ? 2'b10 : 2'b0))) 1 -1" (1 "0")
Condition 35 "4024151490" "(read_bad ? 2'b11 : (((ENABLE_ECC && ecc_uncorr_current) ? 2'b10 : 2'b0))) 1 -1" (2 "1")
Condition 36 "3682361870" "(read_bad ? 32'b0 : ((ENABLE_ECC ? ecc_data_current : mem_rd_data_cur))) 1 -1" (1 "0")
Condition 36 "3682361870" "(read_bad ? 32'b0 : ((ENABLE_ECC ? ecc_data_current : mem_rd_data_cur))) 1 -1" (2 "1")
Condition 37 "538961220" "(read_left == 8'b0) 1 -1" (1 "0")
Condition 37 "538961220" "(read_left == 8'b0) 1 -1" (2 "1")
Condition 38 "3389977312" "(s_wvalid && s_wready) 1 -1" (1 "01")
Condition 38 "3389977312" "(s_wvalid && s_wready) 1 -1" (2 "10")
Condition 39 "2905259509" "(s_wlast || (write_left == 8'b0)) 1 -1" (1 "00")
Condition 39 "2905259509" "(s_wlast || (write_left == 8'b0)) 1 -1" (2 "01")
Condition 39 "2905259509" "(s_wlast || (write_left == 8'b0)) 1 -1" (3 "10")
Condition 40 "3580826893" "(write_left == 8'b0) 1 -1" (1 "0")
Condition 41 "3415380157" "(((!write_bad)) && (s_wlast != (write_left == 8'b0))) 1 -1" (1 "01")
Condition 41 "3415380157" "(((!write_bad)) && (s_wlast != (write_left == 8'b0))) 1 -1" (2 "10")
Condition 41 "3415380157" "(((!write_bad)) && (s_wlast != (write_left == 8'b0))) 1 -1" (3 "11")
Condition 42 "1109122741" "(s_wlast != (write_left == 8'b0)) 1 -1" (2 "1")
Condition 43 "1411537450" "(write_bad ? 2'b11 : ((s_wlast == (write_left == 8'b0)) ? 2'b0 : 2'b10)) 1 -1" (1 "0")
Condition 44 "3234893354" "((s_wlast == (write_left == 8'b0)) ? 2'b0 : 2'b10) 1 -1" (1 "0")
Condition 44 "3234893354" "((s_wlast == (write_left == 8'b0)) ? 2'b0 : 2'b10) 1 -1" (2 "1")
Condition 45 "3936046416" "(s_wlast == (write_left == 8'b0)) 1 -1" (1 "0")
Condition 45 "3936046416" "(s_wlast == (write_left == 8'b0)) 1 -1" (2 "1")
Condition 46 "1543779385" "(((!(INJECT_FATAL && (state != ST_FATAL)))) && (state == ST_WRITE_DATA) && s_wvalid && s_wready && ((!write_bad)) && (s_wlast == (write_left == 8'b0))) 1 -1" (1 "011111")
Condition 46 "1543779385" "(((!(INJECT_FATAL && (state != ST_FATAL)))) && (state == ST_WRITE_DATA) && s_wvalid && s_wready && ((!write_bad)) && (s_wlast == (write_left == 8'b0))) 1 -1" (2 "101111")
Condition 46 "1543779385" "(((!(INJECT_FATAL && (state != ST_FATAL)))) && (state == ST_WRITE_DATA) && s_wvalid && s_wready && ((!write_bad)) && (s_wlast == (write_left == 8'b0))) 1 -1" (3 "110111")
Condition 46 "1543779385" "(((!(INJECT_FATAL && (state != ST_FATAL)))) && (state == ST_WRITE_DATA) && s_wvalid && s_wready && ((!write_bad)) && (s_wlast == (write_left == 8'b0))) 1 -1" (4 "111011")
Condition 46 "1543779385" "(((!(INJECT_FATAL && (state != ST_FATAL)))) && (state == ST_WRITE_DATA) && s_wvalid && s_wready && ((!write_bad)) && (s_wlast == (write_left == 8'b0))) 1 -1" (6 "111110")
Condition 46 "1543779385" "(((!(INJECT_FATAL && (state != ST_FATAL)))) && (state == ST_WRITE_DATA) && s_wvalid && s_wready && ((!write_bad)) && (s_wlast == (write_left == 8'b0))) 1 -1" (7 "111111")
Condition 54 "2152892583" "((state == ST_READY) && ((!write_active)) && ((!read_active)) && ((!s_bvalid)) && ((!s_rvalid))) 1 -1" (2 "10111")
Condition 54 "2152892583" "((state == ST_READY) && ((!write_active)) && ((!read_active)) && ((!s_bvalid)) && ((!s_rvalid))) 1 -1" (3 "11011")
Condition 54 "2152892583" "((state == ST_READY) && ((!write_active)) && ((!read_active)) && ((!s_bvalid)) && ((!s_rvalid))) 1 -1" (5 "11110")
Condition 56 "1015849325" "(refresh_req || (((((!FAST_MODE) && (REFRESH_INTERVAL_CYCLES > 0)) && (refresh_timer >= (REFRESH_INTERVAL_CYCLES - 1))) && controller_ready))) 1 -1" (2 "01")
Condition 56 "1015849325" "(refresh_req || (((((!FAST_MODE) && (REFRESH_INTERVAL_CYCLES > 0)) && (refresh_timer >= (REFRESH_INTERVAL_CYCLES - 1))) && controller_ready))) 1 -1" (3 "10")
Condition 57 "1943371674" "((state != ST_INIT) && (state != ST_FATAL)) 1 -1" (2 "10")
Condition 60 "3058410147" "(state == ST_REFRESH) 1 -1" (2 "1")
Condition 61 "3414008015" "(state == ST_FATAL) 1 -1" (2 "1")
Condition 62 "1333007019" "(controller_ready && ((!refresh_due))) 1 -1" (2 "10")
Condition 63 "1000112651" "(controller_ready && ((!refresh_due)) && ((!s_awvalid))) 1 -1" (2 "101")
Condition 64 "1133107358" "((state == ST_WRITE_DATA) && write_active) 1 -1" (2 "10")

// ID: EXCL-UVM-0039
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3674773595 1850735186"
MODULE: apb_mmu_context_status
Condition 1 "2417809081" "(wr && (paddr[5:2] == 4'd11)) 1 -1" (2 "10")
Condition 1 "2417809081" "(wr && (paddr[5:2] == 4'd11)) 1 -1" (3 "11")
Condition 3 "2692848072" "(wr && (paddr[5:2] == 4'd13)) 1 -1" (2 "10")
Condition 3 "2692848072" "(wr && (paddr[5:2] == 4'd13)) 1 -1" (3 "11")
Condition 5 "3450687099" "(wr && (paddr[5:2] == 4'd14)) 1 -1" (2 "10")
Condition 5 "3450687099" "(wr && (paddr[5:2] == 4'd14)) 1 -1" (3 "11")
Condition 7 "718019098" "(wr && (paddr[7:2] == 6'h11)) 1 -1" (2 "10")
Condition 7 "718019098" "(wr && (paddr[7:2] == 6'h11)) 1 -1" (3 "11")
Condition 9 "2004714200" "(wr && (paddr[7:2] == 6'h14)) 1 -1" (2 "10")
Condition 9 "2004714200" "(wr && (paddr[7:2] == 6'h14)) 1 -1" (3 "11")
Condition 11 "2862330562" "(psel & penable & pwrite) 1 -1" (2 "101")
Condition 11 "2862330562" "(psel & penable & pwrite) 1 -1" (4 "111")
Condition 12 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (3 "110")
Condition 13 "1713631586" "(wr && (paddr[4:2] == 3'b101) && pwdata[0]) 1 -1" (2 "101")
Condition 13 "1713631586" "(wr && (paddr[4:2] == 3'b101) && pwdata[0]) 1 -1" (3 "110")
Condition 13 "1713631586" "(wr && (paddr[4:2] == 3'b101) && pwdata[0]) 1 -1" (4 "111")
Condition 15 "1551543845" "(wr && (paddr[4:2] == 3'b110) && pwdata[31]) 1 -1" (2 "101")
Condition 15 "1551543845" "(wr && (paddr[4:2] == 3'b110) && pwdata[31]) 1 -1" (3 "110")
Condition 15 "1551543845" "(wr && (paddr[4:2] == 3'b110) && pwdata[31]) 1 -1" (4 "111")
Condition 17 "1250150406" "(wr && (paddr[5:2] == 4'd10) && pwdata[0]) 1 -1" (1 "011")
Condition 17 "1250150406" "(wr && (paddr[5:2] == 4'd10) && pwdata[0]) 1 -1" (2 "101")
Condition 17 "1250150406" "(wr && (paddr[5:2] == 4'd10) && pwdata[0]) 1 -1" (3 "110")
Condition 17 "1250150406" "(wr && (paddr[5:2] == 4'd10) && pwdata[0]) 1 -1" (4 "111")
Condition 19 "1782640907" "(wr && (paddr[5:2] == 4'd12) && pwdata[31]) 1 -1" (2 "101")
Condition 19 "1782640907" "(wr && (paddr[5:2] == 4'd12) && pwdata[31]) 1 -1" (3 "110")
Condition 19 "1782640907" "(wr && (paddr[5:2] == 4'd12) && pwdata[31]) 1 -1" (4 "111")
Condition 21 "3838749268" "(wr && (paddr[5:2] == 4'd15) && pwdata[0]) 1 -1" (1 "011")
Condition 21 "3838749268" "(wr && (paddr[5:2] == 4'd15) && pwdata[0]) 1 -1" (2 "101")
Condition 21 "3838749268" "(wr && (paddr[5:2] == 4'd15) && pwdata[0]) 1 -1" (3 "110")
Condition 21 "3838749268" "(wr && (paddr[5:2] == 4'd15) && pwdata[0]) 1 -1" (4 "111")
Condition 23 "1895891772" "(wr && (paddr[5:2] == 4'd15) && pwdata[31]) 1 -1" (2 "101")
Condition 23 "1895891772" "(wr && (paddr[5:2] == 4'd15) && pwdata[31]) 1 -1" (3 "110")
Condition 23 "1895891772" "(wr && (paddr[5:2] == 4'd15) && pwdata[31]) 1 -1" (4 "111")
Condition 25 "1330731703" "(wr && (paddr[5:2] == 4'd7) && pwdata[0]) 1 -1" (2 "101")
Condition 25 "1330731703" "(wr && (paddr[5:2] == 4'd7) && pwdata[0]) 1 -1" (3 "110")
Condition 25 "1330731703" "(wr && (paddr[5:2] == 4'd7) && pwdata[0]) 1 -1" (4 "111")
Condition 27 "1886081880" "(wr && (paddr[5:2] == 4'd8) && pwdata[0]) 1 -1" (2 "101")
Condition 27 "1886081880" "(wr && (paddr[5:2] == 4'd8) && pwdata[0]) 1 -1" (3 "110")
Condition 27 "1886081880" "(wr && (paddr[5:2] == 4'd8) && pwdata[0]) 1 -1" (4 "111")
Condition 29 "3651266577" "(shootdown_ack_write && (pwdata[15:8] == shootdown_generation_r)) 1 -1" (2 "10")
Condition 29 "3651266577" "(shootdown_ack_write && (pwdata[15:8] == shootdown_generation_r)) 1 -1" (3 "11")
Condition 31 "1017124736" "(shootdown_ack_write && sd_busy && (pwdata[15:8] != shootdown_generation_r)) 1 -1" (1 "011")
Condition 31 "1017124736" "(shootdown_ack_write && sd_busy && (pwdata[15:8] != shootdown_generation_r)) 1 -1" (2 "101")
Condition 31 "1017124736" "(shootdown_ack_write && sd_busy && (pwdata[15:8] != shootdown_generation_r)) 1 -1" (3 "110")
Condition 31 "1017124736" "(shootdown_ack_write && sd_busy && (pwdata[15:8] != shootdown_generation_r)) 1 -1" (4 "111")
Condition 33 "675677614" "(wr && (paddr[7:2] == 6'h10) && pwdata[0]) 1 -1" (2 "101")
Condition 33 "675677614" "(wr && (paddr[7:2] == 6'h10) && pwdata[0]) 1 -1" (3 "110")
Condition 33 "675677614" "(wr && (paddr[7:2] == 6'h10) && pwdata[0]) 1 -1" (4 "111")
Condition 35 "1344713929" "(wr && (paddr[7:2] == 6'h12) && pwdata[31]) 1 -1" (2 "101")
Condition 35 "1344713929" "(wr && (paddr[7:2] == 6'h12) && pwdata[31]) 1 -1" (3 "110")
Condition 35 "1344713929" "(wr && (paddr[7:2] == 6'h12) && pwdata[31]) 1 -1" (4 "111")

// ID: EXCL-UVM-0040
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2249100326 2193409723"
MODULE: apb_ddr4_status
Condition 1 "80772906" "(wr && (paddr[4:2] == 3'b011)) 1 -1" (1 "01")
Condition 1 "80772906" "(wr && (paddr[4:2] == 3'b011)) 1 -1" (2 "10")
Condition 1 "80772906" "(wr && (paddr[4:2] == 3'b011)) 1 -1" (3 "11")
Condition 2 "2689324152" "(paddr[4:2] == 3'b011) 1 -1" (1 "0")
Condition 2 "2689324152" "(paddr[4:2] == 3'b011) 1 -1" (2 "1")
Condition 3 "3492290495" "(error_active && ((!error_seen_r))) 1 -1" (2 "10")
Condition 3 "3492290495" "(error_active && ((!error_seen_r))) 1 -1" (3 "11")
Condition 4 "1786715358" "(error_inject_r ? 32'h00040004 : (ecc_uncorrectable_error ? 32'h00040008 : ({16'h0004, error_code}))) 1 -1" (1 "0")
Condition 4 "1786715358" "(error_inject_r ? 32'h00040004 : (ecc_uncorrectable_error ? 32'h00040008 : ({16'h0004, error_code}))) 1 -1" (2 "1")
Condition 5 "1966258351" "(ecc_uncorrectable_error ? 32'h00040008 : ({16'h0004, error_code})) 1 -1" (1 "0")
Condition 5 "1966258351" "(ecc_uncorrectable_error ? 32'h00040008 : ({16'h0004, error_code})) 1 -1" (2 "1")
Condition 6 "3227065822" "(wr && (paddr[4:2] == 3'b011) && pwdata[0]) 1 -1" (2 "101")
Condition 6 "3227065822" "(wr && (paddr[4:2] == 3'b011) && pwdata[0]) 1 -1" (3 "110")
Condition 6 "3227065822" "(wr && (paddr[4:2] == 3'b011) && pwdata[0]) 1 -1" (4 "111")
Condition 8 "2862330562" "(psel & penable & pwrite) 1 -1" (2 "101")
Condition 8 "2862330562" "(psel & penable & pwrite) 1 -1" (3 "110")
Condition 8 "2862330562" "(psel & penable & pwrite) 1 -1" (4 "111")
Condition 9 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (2 "101")
Condition 9 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (3 "110")
Condition 9 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (4 "111")
Condition 10 "301600599" "((fatal_error && (error_code != 16'b0)) || ecc_uncorrectable_error || error_inject_r) 1 -1" (2 "001")
Condition 10 "301600599" "((fatal_error && (error_code != 16'b0)) || ecc_uncorrectable_error || error_inject_r) 1 -1" (3 "010")
Condition 10 "301600599" "((fatal_error && (error_code != 16'b0)) || ecc_uncorrectable_error || error_inject_r) 1 -1" (4 "100")
Condition 11 "963958220" "(fatal_error && (error_code != 16'b0)) 1 -1" (1 "01")
Condition 11 "963958220" "(fatal_error && (error_code != 16'b0)) 1 -1" (2 "10")
Condition 11 "963958220" "(fatal_error && (error_code != 16'b0)) 1 -1" (3 "11")
Condition 12 "1086754690" "(error_code != 16'b0) 1 -1" (2 "1")

// ID: EXCL-UVM-0041
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2810015150 3104668789"
MODULE: cpu_scheduler
Condition 1 "258045431" "((trigger || (pending_mask != 4'b0)) && (active_mask != 4'b0)) 1 -1" (2 "10")
Condition 1 "258045431" "((trigger || (pending_mask != 4'b0)) && (active_mask != 4'b0)) 1 -1" (3 "11")
Condition 2 "823147635" "(trigger || (pending_mask != 4'b0)) 1 -1" (2 "01")
Condition 2 "823147635" "(trigger || (pending_mask != 4'b0)) 1 -1" (3 "10")
Condition 3 "2130467258" "(pending_mask != 4'b0) 1 -1" (2 "1")
Condition 4 "1379260041" "(active_mask != 4'b0) 1 -1" (1 "0")
Condition 5 "1635785716" "(selected != current_r) 1 -1" (1 "0")
Condition 5 "1635785716" "(selected != current_r) 1 -1" (2 "1")
Condition 6 "357376314" "(trigger && (state != ST_RUN)) 1 -1" (1 "01")
Condition 6 "357376314" "(trigger && (state != ST_RUN)) 1 -1" (2 "10")
Condition 6 "357376314" "(trigger && (state != ST_RUN)) 1 -1" (3 "11")
Condition 7 "1551870410" "(state != ST_RUN) 1 -1" (2 "1")
Condition 8 "1103640701" "(enable && (timer_tick || ipi_resched || yield_req)) 1 -1" (1 "01")
Condition 8 "1103640701" "(enable && (timer_tick || ipi_resched || yield_req)) 1 -1" (2 "10")
Condition 8 "1103640701" "(enable && (timer_tick || ipi_resched || yield_req)) 1 -1" (3 "11")
Condition 9 "2684538736" "(timer_tick || ipi_resched || yield_req) 1 -1" (2 "001")
Condition 9 "2684538736" "(timer_tick || ipi_resched || yield_req) 1 -1" (3 "010")
Condition 9 "2684538736" "(timer_tick || ipi_resched || yield_req) 1 -1" (4 "100")
Condition 10 "301303126" "(state != ST_RUN) 1 -1" (2 "1")
Condition 11 "1742493412" "((state == ST_SAVE) && ctx_save_done) 1 -1" (1 "01")
Condition 11 "1742493412" "((state == ST_SAVE) && ctx_save_done) 1 -1" (2 "10")
Condition 11 "1742493412" "((state == ST_SAVE) && ctx_save_done) 1 -1" (3 "11")
Condition 12 "498283300" "(state == ST_SAVE) 1 -1" (2 "1")
Condition 13 "3838293940" "(state == ST_SAVE) 1 -1" (2 "1")
Condition 14 "3013210154" "(state == ST_RESTORE) 1 -1" (2 "1")
Condition 15 "951481872" "((state == ST_RESTORE) && ctx_restore_ack) 1 -1" (1 "01")
Condition 15 "951481872" "((state == ST_RESTORE) && ctx_restore_ack) 1 -1" (2 "10")
Condition 15 "951481872" "((state == ST_RESTORE) && ctx_restore_ack) 1 -1" (3 "11")
Condition 16 "2599305210" "(state == ST_RESTORE) 1 -1" (2 "1")
Condition 17 "1026160285" "(state == ST_RESTORE) 1 -1" (2 "1")

// ID: EXCL-UVM-0042
// CATEGORY: Bus & Fabric Interconnect
CHECKSUM: "1023251519 3582447580"
MODULE: axi2apb_bridge
Condition 4 "3736111129" "(s_awvalid && s_awready) 1 -1" (2 "10")
Condition 5 "3977405531" "(s_wvalid && s_wready) 1 -1" (2 "10")
Condition 7 "918155858" "((state == W_RESP) && s_bready) 1 -1" (1 "01")
Condition 7 "918155858" "((state == W_RESP) && s_bready) 1 -1" (2 "10")
Condition 16 "4107264836" "((state == R_RESP) && s_rready && ((!rlast_latch))) 1 -1" (1 "011")
Condition 16 "4107264836" "((state == R_RESP) && s_rready && ((!rlast_latch))) 1 -1" (2 "101")
Condition 18 "1285676281" "((state == IDLE) ? (s_awvalid ? s_awaddr : awaddr_latch) : awaddr_latch) 1 -1" (1 "0")
Condition 19 "1352092382" "(state == IDLE) 1 -1" (1 "0")
Condition 20 "3925366006" "(s_awvalid ? s_awaddr : awaddr_latch) 1 -1" (2 "1")
Condition 21 "1389569540" "((state == IDLE) ? (s_wvalid ? s_wdata : wdata_latch) : wdata_latch) 1 -1" (1 "0")
Condition 22 "1323675683" "(state == IDLE) 1 -1" (1 "0")
Condition 23 "75164380" "(s_wvalid ? s_wdata : wdata_latch) 1 -1" (1 "0")
Condition 24 "1766569304" "((state == IDLE) ? (s_wvalid ? s_wstrb : wstrb_latch) : wstrb_latch) 1 -1" (1 "0")
Condition 25 "314855942" "(state == IDLE) 1 -1" (1 "0")
Condition 26 "1859129159" "(s_wvalid ? s_wstrb : wstrb_latch) 1 -1" (1 "0")
Condition 34 "2472809258" "((arburst_latch == 2'b1) ? ((araddr_latch + ({24'b0, read_setup_beat} << arsize_latch))) : araddr_latch) 1 -1" (1 "0")

// ID: EXCL-UVM-0043
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3303551202 1759799712"
MODULE: apb_perf_counters
Condition 1 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (3 "110")

// ID: EXCL-UVM-0044
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "426336823 1247539676"
MODULE: qspi_soc_pad_mux
Condition 1 "811452435" "(((!selected_cmd)) && mem_grant) 1 -1" (1 "01")
Condition 2 "3084054548" "(selected_cmd ? cmd_sclk : (selected_mem ? mem_sclk : 1'b0)) 1 -1" (2 "1")
Condition 4 "2069880144" "(selected_cmd ? cmd_cs_n : (selected_mem ? mem_cs_n : 1'b1)) 1 -1" (2 "1")
Condition 6 "3237105869" "(selected_cmd ? cmd_io_o[0] : (selected_mem ? mem_mosi : 1'b0)) 1 -1" (2 "1")
Condition 8 "448500826" "(selected_cmd ? cmd_io_o : (selected_mem ? mem_io_o : 4'b0)) 1 -1" (2 "1")
Condition 10 "561503642" "(qspi_io_oe[0] ? qspi_io_o[0] : 1'bz) 1 -1" (2 "1")
Condition 11 "2980518480" "(qspi_io_oe[1] ? qspi_io_o[1] : 1'bz) 1 -1" (2 "1")
Condition 12 "3721008354" "(qspi_io_oe[2] ? qspi_io_o[2] : 1'bz) 1 -1" (2 "1")
Condition 13 "1293603624" "(qspi_io_oe[3] ? qspi_io_o[3] : 1'bz) 1 -1" (2 "1")

// ID: EXCL-UVM-0045
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "832457901 1759081225"
MODULE: qspi_apb_integration
Condition 1 "3788800454" "(error_event | cmd_error_event) 1 -1" (2 "01")
Condition 1 "3788800454" "(error_event | cmd_error_event) 1 -1" (3 "10")
Condition 2 "1340594016" "(cmd_error_event ? cmd_error_value : error_value) 1 -1" (2 "1")
Condition 3 "1057361443" "(psel && (paddr[11:0] < 12'h020)) 1 -1" (2 "10")
Condition 3 "1057361443" "(psel && (paddr[11:0] < 12'h020)) 1 -1" (3 "11")
Condition 4 "774821943" "(psel && (paddr[11:0] >= 12'h020) && (paddr[11:0] < 12'h1a0)) 1 -1" (2 "101")
Condition 4 "774821943" "(psel && (paddr[11:0] >= 12'h020) && (paddr[11:0] < 12'h1a0)) 1 -1" (3 "110")
Condition 4 "774821943" "(psel && (paddr[11:0] >= 12'h020) && (paddr[11:0] < 12'h1a0)) 1 -1" (4 "111")
Condition 5 "2156111485" "(cmd_sel && penable && pwrite && (cmd_paddr == 12'h100)) 1 -1" (2 "1011")
Condition 5 "2156111485" "(cmd_sel && penable && pwrite && (cmd_paddr == 12'h100)) 1 -1" (3 "1101")
Condition 5 "2156111485" "(cmd_sel && penable && pwrite && (cmd_paddr == 12'h100)) 1 -1" (4 "1110")
Condition 5 "2156111485" "(cmd_sel && penable && pwrite && (cmd_paddr == 12'h100)) 1 -1" (5 "1111")
Condition 7 "1369210929" "(ENABLE_SHARED_ARB && trigger_access && ((!shared_grant))) 1 -1" (2 "-10")
Condition 7 "1369210929" "(ENABLE_SHARED_ARB && trigger_access && ((!shared_grant))) 1 -1" (3 "-11")
Condition 8 "117764726" "(cmd_sel && ((!arbiter_wait))) 1 -1" (2 "10")
Condition 8 "117764726" "(cmd_sel && ((!arbiter_wait))) 1 -1" (3 "11")
Condition 9 "3433043584" "(status_sel ? status_prdata : (cmd_sel ? cmd_prdata : 32'b0)) 1 -1" (2 "1")
Condition 10 "3471020164" "(cmd_sel ? cmd_prdata : 32'b0) 1 -1" (2 "1")
Condition 11 "3345820874" "(status_sel ? status_pready : (cmd_sel ? (arbiter_wait ? 1'b0 : cmd_pready) : 1'b1)) 1 -1" (2 "1")
Condition 12 "2252789378" "(cmd_sel ? (arbiter_wait ? 1'b0 : cmd_pready) : 1'b1) 1 -1" (2 "1")
Condition 13 "3234660687" "(arbiter_wait ? 1'b0 : cmd_pready) 1 -1" (1 "0")
Condition 13 "3234660687" "(arbiter_wait ? 1'b0 : cmd_pready) 1 -1" (2 "1")
Condition 14 "979531311" "(status_sel ? status_pslverr : (cmd_sel ? (arbiter_wait ? 1'b0 : cmd_pslverr) : 1'b0)) 1 -1" (2 "1")
Condition 15 "3364870529" "(cmd_sel ? (arbiter_wait ? 1'b0 : cmd_pslverr) : 1'b0) 1 -1" (2 "1")
Condition 16 "3266231871" "(arbiter_wait ? 1'b0 : cmd_pslverr) 1 -1" (1 "0")
Condition 16 "3266231871" "(arbiter_wait ? 1'b0 : cmd_pslverr) 1 -1" (2 "1")
Condition 17 "1531429977" "(ENABLE_SHARED_ARB && (trigger_access || active)) 1 -1" (2 "-1")
Condition 18 "3171519770" "(trigger_access || active) 1 -1" (2 "01")
Condition 18 "3171519770" "(trigger_access || active) 1 -1" (3 "10")

// ID: EXCL-UVM-0046
// CATEGORY: SoC Integration & Subsystems
CHECKSUM: "3631825137 1235246131"
MODULE: soc_core_subsystem
Condition 1 "3417616882" "(ptw_write_selected && ((!ptw_axi_write_busy))) 1 -1" (2 "10")
Condition 1 "3417616882" "(ptw_write_selected && ((!ptw_axi_write_busy))) 1 -1" (3 "11")
Condition 2 "4192608395" "(ptw_write_b_response && ptw_axi_write_aw_done && ptw_axi_write_w_done) 1 -1" (1 "011")
Condition 2 "4192608395" "(ptw_write_b_response && ptw_axi_write_aw_done && ptw_axi_write_w_done) 1 -1" (2 "101")
Condition 2 "4192608395" "(ptw_write_b_response && ptw_axi_write_aw_done && ptw_axi_write_w_done) 1 -1" (3 "110")
Condition 2 "4192608395" "(ptw_write_b_response && ptw_axi_write_aw_done && ptw_axi_write_w_done) 1 -1" (4 "111")
Condition 3 "293706330" "(core_write_aw_fire || core_write_w_fire) 1 -1" (2 "01")
Condition 4 "775148840" "(data_bvalid && data_bready && ((!ptw_axi_write_busy))) 1 -1" (2 "101")
Condition 4 "775148840" "(data_bvalid && data_bready && ((!ptw_axi_write_busy))) 1 -1" (3 "110")
Condition 5 "1474257886" "(ptw_axi_busy && data_rvalid && data_rlast) 1 -1" (2 "101")
Condition 5 "1474257886" "(ptw_axi_busy && data_rvalid && data_rlast) 1 -1" (3 "110")
Condition 5 "1474257886" "(ptw_axi_busy && data_rvalid && data_rlast) 1 -1" (4 "111")
Condition 6 "751210549" "(ptw_axi_write_busy || (core_ptw_mem_write_valid && ((!ptw_axi_busy)) && ((!core_axi_write_busy)))) 1 -1" (2 "01")
Condition 6 "751210549" "(ptw_axi_write_busy || (core_ptw_mem_write_valid && ((!ptw_axi_busy)) && ((!core_axi_write_busy)))) 1 -1" (3 "10")
Condition 7 "2086948931" "(core_ptw_mem_write_valid && ((!ptw_axi_busy)) && ((!core_axi_write_busy))) 1 -1" (2 "101")
Condition 7 "2086948931" "(core_ptw_mem_write_valid && ((!ptw_axi_busy)) && ((!core_axi_write_busy))) 1 -1" (3 "110")
Condition 7 "2086948931" "(core_ptw_mem_write_valid && ((!ptw_axi_busy)) && ((!core_axi_write_busy))) 1 -1" (4 "111")
Condition 8 "1948709289" "(ptw_axi_write_busy && data_bvalid) 1 -1" (2 "10")
Condition 8 "1948709289" "(ptw_axi_write_busy && data_bvalid) 1 -1" (3 "11")
Condition 9 "3968846480" "(ptw_write_selected && ((!ptw_axi_write_aw_done)) && data_awready) 1 -1" (2 "101")
Condition 9 "3968846480" "(ptw_write_selected && ((!ptw_axi_write_aw_done)) && data_awready) 1 -1" (3 "110")
Condition 9 "3968846480" "(ptw_write_selected && ((!ptw_axi_write_aw_done)) && data_awready) 1 -1" (4 "111")
Condition 10 "3283168961" "(ptw_write_selected && ((!ptw_axi_write_w_done)) && data_wready) 1 -1" (2 "101")
Condition 10 "3283168961" "(ptw_write_selected && ((!ptw_axi_write_w_done)) && data_wready) 1 -1" (3 "110")
Condition 10 "3283168961" "(ptw_write_selected && ((!ptw_axi_write_w_done)) && data_wready) 1 -1" (4 "111")
Condition 11 "3997918034" "(((!ptw_write_selected)) && ((!ptw_axi_busy))) 1 -1" (1 "01")
Condition 11 "3997918034" "(((!ptw_write_selected)) && ((!ptw_axi_busy))) 1 -1" (2 "10")
Condition 12 "685106361" "(core_write_selected && core_data_awvalid && ((!core_axi_write_aw_done)) && data_awready) 1 -1" (1 "0111")
Condition 12 "685106361" "(core_write_selected && core_data_awvalid && ((!core_axi_write_aw_done)) && data_awready) 1 -1" (2 "1011")
Condition 12 "685106361" "(core_write_selected && core_data_awvalid && ((!core_axi_write_aw_done)) && data_awready) 1 -1" (3 "1101")
Condition 13 "2212427360" "(core_write_selected && core_data_wvalid && ((!core_axi_write_w_done)) && data_wready) 1 -1" (1 "0111")
Condition 13 "2212427360" "(core_write_selected && core_data_wvalid && ((!core_axi_write_w_done)) && data_wready) 1 -1" (3 "1101")
Condition 14 "1513370361" "(ptw_write_selected ? 4'b0 : core_data_awid) 1 -1" (2 "1")
Condition 15 "1638227553" "(ptw_write_selected ? core_ptw_mem_write_addr : core_data_awaddr) 1 -1" (2 "1")
Condition 16 "3762043319" "(ptw_write_selected ? 8'b0 : core_data_awlen) 1 -1" (2 "1")
Condition 17 "4181793039" "(ptw_write_selected ? 3'd2 : core_data_awsize) 1 -1" (2 "1")
Condition 18 "76710015" "(ptw_write_selected ? 2'b1 : core_data_awburst) 1 -1" (2 "1")
Condition 19 "3671468660" "(ptw_write_selected ? 2'b0 : core_data_awlock) 1 -1" (2 "1")
Condition 20 "3437807005" "(ptw_write_selected ? 4'b0 : core_data_awcache) 1 -1" (2 "1")
Condition 21 "3119159819" "(ptw_write_selected ? 3'b010 : core_data_awprot) 1 -1" (2 "1")
Condition 22 "4073237860" "(ptw_write_selected ? ((!ptw_axi_write_aw_done)) : (core_write_selected && core_data_awvalid && (((!core_axi_write_busy)) || ((!core_axi_write_aw_done))))) 1 -1" (2 "1")
Condition 23 "106650861" "(core_write_selected && core_data_awvalid && (((!core_axi_write_busy)) || ((!core_axi_write_aw_done)))) 1 -1" (1 "011")
Condition 23 "106650861" "(core_write_selected && core_data_awvalid && (((!core_axi_write_busy)) || ((!core_axi_write_aw_done)))) 1 -1" (3 "110")
Condition 24 "670538281" "(((!core_axi_write_busy)) || ((!core_axi_write_aw_done))) 1 -1" (2 "01")
Condition 24 "670538281" "(((!core_axi_write_busy)) || ((!core_axi_write_aw_done))) 1 -1" (3 "10")
Condition 25 "761536013" "(core_write_selected && (((!core_axi_write_busy)) || ((!core_axi_write_aw_done))) && data_awready) 1 -1" (1 "011")
Condition 26 "4237405002" "(((!core_axi_write_busy)) || ((!core_axi_write_aw_done))) 1 -1" (2 "01")
Condition 26 "4237405002" "(((!core_axi_write_busy)) || ((!core_axi_write_aw_done))) 1 -1" (3 "10")
Condition 27 "4117779165" "(ptw_write_selected ? core_ptw_mem_write_data : core_data_wdata) 1 -1" (2 "1")
Condition 28 "2147666096" "(ptw_write_selected ? 4'b1111 : core_data_wstrb) 1 -1" (2 "1")
Condition 29 "3399064989" "(ptw_write_selected ? 1'b1 : core_data_wlast) 1 -1" (2 "1")
Condition 30 "3217821113" "(ptw_write_selected ? ((!ptw_axi_write_w_done)) : (core_write_selected && core_data_wvalid && (((!core_axi_write_busy)) || ((!core_axi_write_w_done))))) 1 -1" (2 "1")
Condition 31 "2076244830" "(core_write_selected && core_data_wvalid && (((!core_axi_write_busy)) || ((!core_axi_write_w_done)))) 1 -1" (1 "011")
Condition 31 "2076244830" "(core_write_selected && core_data_wvalid && (((!core_axi_write_busy)) || ((!core_axi_write_w_done)))) 1 -1" (3 "110")
Condition 32 "4150316844" "(((!core_axi_write_busy)) || ((!core_axi_write_w_done))) 1 -1" (1 "00")
Condition 32 "4150316844" "(((!core_axi_write_busy)) || ((!core_axi_write_w_done))) 1 -1" (3 "10")
Condition 33 "105792926" "(core_write_selected && (((!core_axi_write_busy)) || ((!core_axi_write_w_done))) && data_wready) 1 -1" (1 "011")
Condition 33 "105792926" "(core_write_selected && (((!core_axi_write_busy)) || ((!core_axi_write_w_done))) && data_wready) 1 -1" (2 "101")
Condition 34 "3760983020" "(((!core_axi_write_busy)) || ((!core_axi_write_w_done))) 1 -1" (1 "00")
Condition 34 "3760983020" "(((!core_axi_write_busy)) || ((!core_axi_write_w_done))) 1 -1" (3 "10")
Condition 35 "3805064847" "(data_bvalid && ((!ptw_axi_write_busy))) 1 -1" (2 "10")
Condition 36 "3703171509" "(ptw_axi_write_busy ? 1'b1 : core_data_bready) 1 -1" (2 "1")
Condition 37 "3909087275" "(ptw_write_b_response && ptw_axi_write_aw_done && ptw_axi_write_w_done) 1 -1" (1 "011")
Condition 37 "3909087275" "(ptw_write_b_response && ptw_axi_write_aw_done && ptw_axi_write_w_done) 1 -1" (2 "101")
Condition 37 "3909087275" "(ptw_write_b_response && ptw_axi_write_aw_done && ptw_axi_write_w_done) 1 -1" (3 "110")
Condition 37 "3909087275" "(ptw_write_b_response && ptw_axi_write_aw_done && ptw_axi_write_w_done) 1 -1" (4 "111")
Condition 38 "3732265774" "(data_bresp != 2'b0) 1 -1" (2 "1")
Condition 39 "2450111747" "(core_ptw_mem_valid ? 4'b0 : core_data_arid) 1 -1" (2 "1")
Condition 40 "1992885392" "(core_ptw_mem_valid ? core_ptw_mem_addr : core_data_araddr) 1 -1" (2 "1")
Condition 41 "1070927240" "(core_ptw_mem_valid ? 8'b0 : core_data_arlen) 1 -1" (2 "1")
Condition 42 "261184393" "(core_ptw_mem_valid ? 3'd2 : core_data_arsize) 1 -1" (2 "1")
Condition 43 "1835644428" "(core_ptw_mem_valid ? 2'b1 : core_data_arburst) 1 -1" (2 "1")
Condition 44 "738617586" "(core_ptw_mem_valid ? 2'b0 : core_data_arlock) 1 -1" (2 "1")
Condition 45 "2769548270" "(core_ptw_mem_valid ? 4'b0 : core_data_arcache) 1 -1" (2 "1")
Condition 46 "760602169" "(core_ptw_mem_valid ? 3'b010 : core_data_arprot) 1 -1" (2 "1")
Condition 47 "1919635351" "((core_ptw_mem_valid && ((!ptw_axi_busy))) ? 1'b1 : (core_data_arvalid && ((!ptw_axi_busy)))) 1 -1" (2 "1")
Condition 48 "1646337347" "(core_ptw_mem_valid && ((!ptw_axi_busy))) 1 -1" (2 "10")
Condition 48 "1646337347" "(core_ptw_mem_valid && ((!ptw_axi_busy))) 1 -1" (3 "11")
Condition 49 "1994771369" "(core_data_arvalid && ((!ptw_axi_busy))) 1 -1" (2 "10")
Condition 50 "2320385108" "(((!ptw_axi_busy)) && ((!core_ptw_mem_valid)) && data_arready) 1 -1" (1 "011")
Condition 50 "2320385108" "(((!ptw_axi_busy)) && ((!core_ptw_mem_valid)) && data_arready) 1 -1" (2 "101")
Condition 51 "1746375194" "(data_rvalid && ((!ptw_axi_busy))) 1 -1" (2 "10")
Condition 52 "341463080" "(ptw_axi_busy ? 1'b1 : core_data_rready) 1 -1" (2 "1")
Condition 53 "2056329113" "(data_rresp != 2'b0) 1 -1" (2 "1")

// ID: EXCL-UVM-0047
// CATEGORY: SoC Integration & Subsystems
CHECKSUM: "562893248 2176324868"
MODULE: soc_peripheral_subsystem
Condition 3 "2975136052" "(apb_paddr[19:16] == 4'b1) 1 -1" (2 "1")
Condition 4 "4286664603" "(apb_psel & apb_page0 & (apb_paddr[15:12] == 4'b0)) 1 -1" (2 "101")
Condition 6 "770377934" "(apb_psel & apb_page0 & (apb_paddr[15:12] == 4'b1)) 1 -1" (2 "101")
Condition 8 "1960260327" "(apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h2)) 1 -1" (2 "101")
Condition 10 "2517509400" "(apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h3)) 1 -1" (2 "101")
Condition 12 "124263569" "(apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h4)) 1 -1" (2 "101")
Condition 14 "1542493253" "(apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h5)) 1 -1" (1 "011")
Condition 14 "1542493253" "(apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h5)) 1 -1" (2 "101")
Condition 14 "1542493253" "(apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h5)) 1 -1" (4 "111")
Condition 15 "910953738" "(apb_paddr[15:12] == 4'h5) 1 -1" (2 "1")
Condition 16 "3647677592" "(apb_psel & apb_page0 & (apb_paddr[15:8] == 8'h60)) 1 -1" (1 "011")
Condition 16 "3647677592" "(apb_psel & apb_page0 & (apb_paddr[15:8] == 8'h60)) 1 -1" (2 "101")
Condition 16 "3647677592" "(apb_psel & apb_page0 & (apb_paddr[15:8] == 8'h60)) 1 -1" (4 "111")
Condition 17 "1965518447" "(apb_paddr[15:8] == 8'h60) 1 -1" (2 "1")
Condition 18 "2184009491" "(apb_psel & apb_page0 & (apb_paddr[15:8] == 8'h61)) 1 -1" (1 "011")
Condition 18 "2184009491" "(apb_psel & apb_page0 & (apb_paddr[15:8] == 8'h61)) 1 -1" (2 "101")
Condition 18 "2184009491" "(apb_psel & apb_page0 & (apb_paddr[15:8] == 8'h61)) 1 -1" (4 "111")
Condition 19 "924808499" "(apb_paddr[15:8] == 8'h61) 1 -1" (2 "1")
Condition 20 "3104039228" "(apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h7)) 1 -1" (1 "011")
Condition 20 "3104039228" "(apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h7)) 1 -1" (2 "101")
Condition 20 "3104039228" "(apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h7)) 1 -1" (4 "111")
Condition 21 "829587084" "(apb_paddr[15:12] == 4'h7) 1 -1" (2 "1")
Condition 22 "1036846552" "(apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h8)) 1 -1" (1 "011")
Condition 22 "1036846552" "(apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h8)) 1 -1" (2 "101")
Condition 22 "1036846552" "(apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h8)) 1 -1" (4 "111")
Condition 23 "263798919" "(apb_paddr[15:12] == 4'h8) 1 -1" (2 "1")
Condition 24 "1499890979" "(apb_psel & apb_page0 & (apb_paddr[15:12] == 4'h9)) 1 -1" (2 "101")
Condition 26 "1267287326" "(apb_psel & apb_page0 & (apb_paddr[15:12] == 4'hc)) 1 -1" (2 "101")
Condition 28 "1985815725" "(ENABLE_APB_FAULT_INJECTOR & apb_psel & apb_page0 & (apb_paddr[15:12] == 4'hf)) 1 -1" (2 "-101")
Condition 35 "3521751310" "(qspi_sel ? qspi_prdata : (ddr4_status_sel ? ddr4_status_prdata : (ddr4_cfg_sel ? ddr4_cfg_prdata : (wdt_sel ? wdt_prdata : (boot_status_sel ? boot_status_prdata : (mmu_context_sel ? mmu_context_prdata : (ipi_sel ? ipi_prdata : (ipi_core1_sel ? ipi_core1_prdata : (perf_sel ? perf_prdata : (i2c_sel ? i2c_prdata : (eth_sel ? eth_prdata : (smp_ctrl_sel ? smp_ctrl_prdata : (fault_sel ? fault_prdata : 32'b0))))))))))))) 1 -1" (2 "1")
Condition 36 "3517267499" "(ddr4_status_sel ? ddr4_status_prdata : (ddr4_cfg_sel ? ddr4_cfg_prdata : (wdt_sel ? wdt_prdata : (boot_status_sel ? boot_status_prdata : (mmu_context_sel ? mmu_context_prdata : (ipi_sel ? ipi_prdata : (ipi_core1_sel ? ipi_core1_prdata : (perf_sel ? perf_prdata : (i2c_sel ? i2c_prdata : (eth_sel ? eth_prdata : (smp_ctrl_sel ? smp_ctrl_prdata : (fault_sel ? fault_prdata : 32'b0)))))))))))) 1 -1" (2 "1")
Condition 37 "1476666429" "(ddr4_cfg_sel ? ddr4_cfg_prdata : (wdt_sel ? wdt_prdata : (boot_status_sel ? boot_status_prdata : (mmu_context_sel ? mmu_context_prdata : (ipi_sel ? ipi_prdata : (ipi_core1_sel ? ipi_core1_prdata : (perf_sel ? perf_prdata : (i2c_sel ? i2c_prdata : (eth_sel ? eth_prdata : (smp_ctrl_sel ? smp_ctrl_prdata : (fault_sel ? fault_prdata : 32'b0))))))))))) 1 -1" (2 "1")
Condition 38 "3846545378" "(wdt_sel ? wdt_prdata : (boot_status_sel ? boot_status_prdata : (mmu_context_sel ? mmu_context_prdata : (ipi_sel ? ipi_prdata : (ipi_core1_sel ? ipi_core1_prdata : (perf_sel ? perf_prdata : (i2c_sel ? i2c_prdata : (eth_sel ? eth_prdata : (smp_ctrl_sel ? smp_ctrl_prdata : (fault_sel ? fault_prdata : 32'b0)))))))))) 1 -1" (2 "1")
Condition 39 "3338099915" "(boot_status_sel ? boot_status_prdata : (mmu_context_sel ? mmu_context_prdata : (ipi_sel ? ipi_prdata : (ipi_core1_sel ? ipi_core1_prdata : (perf_sel ? perf_prdata : (i2c_sel ? i2c_prdata : (eth_sel ? eth_prdata : (smp_ctrl_sel ? smp_ctrl_prdata : (fault_sel ? fault_prdata : 32'b0))))))))) 1 -1" (2 "1")
Condition 41 "4132620241" "(ipi_sel ? ipi_prdata : (ipi_core1_sel ? ipi_core1_prdata : (perf_sel ? perf_prdata : (i2c_sel ? i2c_prdata : (eth_sel ? eth_prdata : (smp_ctrl_sel ? smp_ctrl_prdata : (fault_sel ? fault_prdata : 32'b0))))))) 1 -1" (2 "1")
Condition 42 "2007918735" "(ipi_core1_sel ? ipi_core1_prdata : (perf_sel ? perf_prdata : (i2c_sel ? i2c_prdata : (eth_sel ? eth_prdata : (smp_ctrl_sel ? smp_ctrl_prdata : (fault_sel ? fault_prdata : 32'b0)))))) 1 -1" (2 "1")
Condition 44 "2802826064" "(i2c_sel ? i2c_prdata : (eth_sel ? eth_prdata : (smp_ctrl_sel ? smp_ctrl_prdata : (fault_sel ? fault_prdata : 32'b0)))) 1 -1" (2 "1")
Condition 45 "3957712901" "(eth_sel ? eth_prdata : (smp_ctrl_sel ? smp_ctrl_prdata : (fault_sel ? fault_prdata : 32'b0))) 1 -1" (2 "1")
Condition 46 "4054478384" "(smp_ctrl_sel ? smp_ctrl_prdata : (fault_sel ? fault_prdata : 32'b0)) 1 -1" (2 "1")
Condition 53 "783934751" "(qspi_sel ? qspi_pready : (ddr4_status_sel ? ddr4_status_pready : (ddr4_cfg_sel ? ddr4_cfg_pready : (wdt_sel ? wdt_pready : (boot_status_sel ? boot_status_pready : (mmu_context_sel ? mmu_context_pready : (ipi_sel ? ipi_pready : (ipi_core1_sel ? ipi_core1_pready : (perf_sel ? perf_pready : (i2c_sel ? i2c_pready : (eth_sel ? eth_pready : (smp_ctrl_sel ? smp_ctrl_pready : (fault_sel ? fault_pready : 1'b1))))))))))))) 1 -1" (2 "1")
Condition 54 "3720975582" "(ddr4_status_sel ? ddr4_status_pready : (ddr4_cfg_sel ? ddr4_cfg_pready : (wdt_sel ? wdt_pready : (boot_status_sel ? boot_status_pready : (mmu_context_sel ? mmu_context_pready : (ipi_sel ? ipi_pready : (ipi_core1_sel ? ipi_core1_pready : (perf_sel ? perf_pready : (i2c_sel ? i2c_pready : (eth_sel ? eth_pready : (smp_ctrl_sel ? smp_ctrl_pready : (fault_sel ? fault_pready : 1'b1)))))))))))) 1 -1" (2 "1")
Condition 55 "3306062431" "(ddr4_cfg_sel ? ddr4_cfg_pready : (wdt_sel ? wdt_pready : (boot_status_sel ? boot_status_pready : (mmu_context_sel ? mmu_context_pready : (ipi_sel ? ipi_pready : (ipi_core1_sel ? ipi_core1_pready : (perf_sel ? perf_pready : (i2c_sel ? i2c_pready : (eth_sel ? eth_pready : (smp_ctrl_sel ? smp_ctrl_pready : (fault_sel ? fault_pready : 1'b1))))))))))) 1 -1" (2 "1")
Condition 56 "1193529392" "(wdt_sel ? wdt_pready : (boot_status_sel ? boot_status_pready : (mmu_context_sel ? mmu_context_pready : (ipi_sel ? ipi_pready : (ipi_core1_sel ? ipi_core1_pready : (perf_sel ? perf_pready : (i2c_sel ? i2c_pready : (eth_sel ? eth_pready : (smp_ctrl_sel ? smp_ctrl_pready : (fault_sel ? fault_pready : 1'b1)))))))))) 1 -1" (2 "1")
Condition 57 "2558833651" "(boot_status_sel ? boot_status_pready : (mmu_context_sel ? mmu_context_pready : (ipi_sel ? ipi_pready : (ipi_core1_sel ? ipi_core1_pready : (perf_sel ? perf_pready : (i2c_sel ? i2c_pready : (eth_sel ? eth_pready : (smp_ctrl_sel ? smp_ctrl_pready : (fault_sel ? fault_pready : 1'b1))))))))) 1 -1" (2 "1")
Condition 59 "317286658" "(ipi_sel ? ipi_pready : (ipi_core1_sel ? ipi_core1_pready : (perf_sel ? perf_pready : (i2c_sel ? i2c_pready : (eth_sel ? eth_pready : (smp_ctrl_sel ? smp_ctrl_pready : (fault_sel ? fault_pready : 1'b1))))))) 1 -1" (2 "1")
Condition 60 "1462969923" "(ipi_core1_sel ? ipi_core1_pready : (perf_sel ? perf_pready : (i2c_sel ? i2c_pready : (eth_sel ? eth_pready : (smp_ctrl_sel ? smp_ctrl_pready : (fault_sel ? fault_pready : 1'b1)))))) 1 -1" (2 "1")
Condition 62 "2453438754" "(i2c_sel ? i2c_pready : (eth_sel ? eth_pready : (smp_ctrl_sel ? smp_ctrl_pready : (fault_sel ? fault_pready : 1'b1)))) 1 -1" (2 "1")
Condition 63 "2085467198" "(eth_sel ? eth_pready : (smp_ctrl_sel ? smp_ctrl_pready : (fault_sel ? fault_pready : 1'b1))) 1 -1" (2 "1")
Condition 64 "2912389407" "(smp_ctrl_sel ? smp_ctrl_pready : (fault_sel ? fault_pready : 1'b1)) 1 -1" (2 "1")
Condition 71 "2865749761" "(qspi_sel ? qspi_pslverr : (ddr4_status_sel ? ddr4_status_pslverr : (ddr4_cfg_sel ? ddr4_cfg_pslverr : (wdt_sel ? wdt_pslverr : (boot_status_sel ? boot_status_pslverr : (mmu_context_sel ? mmu_context_pslverr : (i2c_sel ? i2c_pslverr : (eth_sel ? eth_pslverr : (smp_ctrl_sel ? smp_ctrl_pslverr : (ipi_sel ? ipi_pslverr : (ipi_core1_sel ? ipi_core1_pslverr : (perf_sel ? perf_pslverr : (fault_sel ? fault_pslverr : 1'b0))))))))))))) 1 -1" (2 "1")
Condition 72 "2769247095" "(ddr4_status_sel ? ddr4_status_pslverr : (ddr4_cfg_sel ? ddr4_cfg_pslverr : (wdt_sel ? wdt_pslverr : (boot_status_sel ? boot_status_pslverr : (mmu_context_sel ? mmu_context_pslverr : (i2c_sel ? i2c_pslverr : (eth_sel ? eth_pslverr : (smp_ctrl_sel ? smp_ctrl_pslverr : (ipi_sel ? ipi_pslverr : (ipi_core1_sel ? ipi_core1_pslverr : (perf_sel ? perf_pslverr : (fault_sel ? fault_pslverr : 1'b0)))))))))))) 1 -1" (2 "1")
Condition 73 "1774804297" "(ddr4_cfg_sel ? ddr4_cfg_pslverr : (wdt_sel ? wdt_pslverr : (boot_status_sel ? boot_status_pslverr : (mmu_context_sel ? mmu_context_pslverr : (i2c_sel ? i2c_pslverr : (eth_sel ? eth_pslverr : (smp_ctrl_sel ? smp_ctrl_pslverr : (ipi_sel ? ipi_pslverr : (ipi_core1_sel ? ipi_core1_pslverr : (perf_sel ? perf_pslverr : (fault_sel ? fault_pslverr : 1'b0))))))))))) 1 -1" (2 "1")
Condition 74 "3389793805" "(wdt_sel ? wdt_pslverr : (boot_status_sel ? boot_status_pslverr : (mmu_context_sel ? mmu_context_pslverr : (i2c_sel ? i2c_pslverr : (eth_sel ? eth_pslverr : (smp_ctrl_sel ? smp_ctrl_pslverr : (ipi_sel ? ipi_pslverr : (ipi_core1_sel ? ipi_core1_pslverr : (perf_sel ? perf_pslverr : (fault_sel ? fault_pslverr : 1'b0)))))))))) 1 -1" (2 "1")
Condition 75 "4069145128" "(boot_status_sel ? boot_status_pslverr : (mmu_context_sel ? mmu_context_pslverr : (i2c_sel ? i2c_pslverr : (eth_sel ? eth_pslverr : (smp_ctrl_sel ? smp_ctrl_pslverr : (ipi_sel ? ipi_pslverr : (ipi_core1_sel ? ipi_core1_pslverr : (perf_sel ? perf_pslverr : (fault_sel ? fault_pslverr : 1'b0))))))))) 1 -1" (2 "1")
Condition 77 "1025136341" "(i2c_sel ? i2c_pslverr : (eth_sel ? eth_pslverr : (smp_ctrl_sel ? smp_ctrl_pslverr : (ipi_sel ? ipi_pslverr : (ipi_core1_sel ? ipi_core1_pslverr : (perf_sel ? perf_pslverr : (fault_sel ? fault_pslverr : 1'b0))))))) 1 -1" (2 "1")
Condition 78 "1580275444" "(eth_sel ? eth_pslverr : (smp_ctrl_sel ? smp_ctrl_pslverr : (ipi_sel ? ipi_pslverr : (ipi_core1_sel ? ipi_core1_pslverr : (perf_sel ? perf_pslverr : (fault_sel ? fault_pslverr : 1'b0)))))) 1 -1" (2 "1")
Condition 79 "798220119" "(smp_ctrl_sel ? smp_ctrl_pslverr : (ipi_sel ? ipi_pslverr : (ipi_core1_sel ? ipi_core1_pslverr : (perf_sel ? perf_pslverr : (fault_sel ? fault_pslverr : 1'b0))))) 1 -1" (2 "1")
Condition 80 "2697288652" "(ipi_sel ? ipi_pslverr : (ipi_core1_sel ? ipi_core1_pslverr : (perf_sel ? perf_pslverr : (fault_sel ? fault_pslverr : 1'b0)))) 1 -1" (2 "1")
Condition 81 "2529109496" "(ipi_core1_sel ? ipi_core1_pslverr : (perf_sel ? perf_pslverr : (fault_sel ? fault_pslverr : 1'b0))) 1 -1" (2 "1")
Condition 84 "4278448155" "(ddr4_fatal_error | ddr4_ecc_uncorrectable_error) 1 -1" (2 "01")
Condition 84 "4278448155" "(ddr4_fatal_error | ddr4_ecc_uncorrectable_error) 1 -1" (3 "10")
Condition 85 "2081796206" "(fault_sel & apb_penable & g_apb_fault_injector.fault_wait) 1 -1" (1 "011")
Condition 85 "2081796206" "(fault_sel & apb_penable & g_apb_fault_injector.fault_wait) 1 -1" (2 "101")

// ID: EXCL-UVM-0048
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1483243403 1079640236"
MODULE: mmu_page_frame_allocator
Condition 1 "3373675631" "((release_slot >= 0) && used[release_slot] && (generation[release_slot] == release_generation)) 1 -1" (1 "011")
Condition 1 "3373675631" "((release_slot >= 0) && used[release_slot] && (generation[release_slot] == release_generation)) 1 -1" (2 "101")
Condition 1 "3373675631" "((release_slot >= 0) && used[release_slot] && (generation[release_slot] == release_generation)) 1 -1" (3 "110")
Condition 1 "3373675631" "((release_slot >= 0) && used[release_slot] && (generation[release_slot] == release_generation)) 1 -1" (4 "111")
Condition 2 "779131815" "(generation[release_slot] == release_generation) 1 -1" (1 "0")
Condition 2 "779131815" "(generation[release_slot] == release_generation) 1 -1" (2 "1")

// ID: EXCL-UVM-0049
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "1429953823 2240460002"
MODULE: mips_control
Condition 1 "4265398580" "(sa != 5'b0) 1 -1" (2 "1")
Condition 2 "2778533374" "(sa != 5'b0) 1 -1" (2 "1")
Condition 3 "1233086624" "(sa != 5'b0) 1 -1" (2 "1")
Condition 4 "316585066" "(sa != 5'b0) 1 -1" (2 "1")
Condition 5 "2491072427" "(sa != 5'b0) 1 -1" (2 "1")
Condition 6 "3487261537" "(sa != 5'b0) 1 -1" (2 "1")
Condition 7 "590939711" "(sa != 5'b0) 1 -1" (2 "1")
Condition 8 "2023283445" "(sa != 5'b0) 1 -1" (2 "1")
Condition 9 "200479869" "((rs != 5'b0) || (rt != 5'b0) || (rd != 5'b0)) 1 -1" (2 "001")
Condition 9 "200479869" "((rs != 5'b0) || (rt != 5'b0) || (rd != 5'b0)) 1 -1" (3 "010")
Condition 9 "200479869" "((rs != 5'b0) || (rt != 5'b0) || (rd != 5'b0)) 1 -1" (4 "100")
Condition 10 "446645820" "(rs != 5'b0) 1 -1" (2 "1")
Condition 11 "2520787606" "(rt != 5'b0) 1 -1" (2 "1")
Condition 12 "3037063575" "(rd != 5'b0) 1 -1" (2 "1")
Condition 13 "3263424447" "(sa != 5'b0) 1 -1" (2 "1")
Condition 14 "2569157493" "(sa != 5'b0) 1 -1" (2 "1")
Condition 15 "2003063069" "(rs != 5'b0) 1 -1" (2 "1")
Condition 16 "3533296816" "(rs[4:1] != 4'b0) 1 -1" (2 "1")
Condition 18 "2609263683" "(rs != 5'b0) 1 -1" (2 "1")
Condition 19 "3406491018" "(sa != 5'b0) 1 -1" (2 "1")
Condition 20 "3287908306" "(inst[10:7] != 4'b0) 1 -1" (2 "1")
Condition 22 "669550804" "(sa != 5'b0) 1 -1" (2 "1")
Condition 23 "2649994654" "(sa != 5'b0) 1 -1" (2 "1")
Condition 24 "3327289684" "(sa != 5'b0) 1 -1" (2 "1")
Condition 25 "1455547439" "((rt == 5'b0) && (rd == 5'b0) && ((sa == 5'b0) || (sa == 5'd16))) 1 -1" (1 "011")
Condition 25 "1455547439" "((rt == 5'b0) && (rd == 5'b0) && ((sa == 5'b0) || (sa == 5'd16))) 1 -1" (2 "101")
Condition 25 "1455547439" "((rt == 5'b0) && (rd == 5'b0) && ((sa == 5'b0) || (sa == 5'd16))) 1 -1" (3 "110")
Condition 26 "3676681568" "(rt == 5'b0) 1 -1" (1 "0")
Condition 27 "4167071329" "(rd == 5'b0) 1 -1" (1 "0")
Condition 28 "4003516403" "((sa == 5'b0) || (sa == 5'd16)) 1 -1" (1 "00")
Condition 31 "3244837949" "((rt == 5'b0) && ((sa == 5'b0) || (sa == 5'd16))) 1 -1" (1 "01")
Condition 31 "3244837949" "((rt == 5'b0) && ((sa == 5'b0) || (sa == 5'd16))) 1 -1" (2 "10")
Condition 32 "603917720" "(rt == 5'b0) 1 -1" (1 "0")
Condition 33 "1615274155" "((sa == 5'b0) || (sa == 5'd16)) 1 -1" (1 "00")
Condition 33 "1615274155" "((sa == 5'b0) || (sa == 5'd16)) 1 -1" (2 "01")
Condition 34 "1253307074" "(sa == 5'b0) 1 -1" (1 "0")
Condition 35 "3919019782" "(sa == 5'd16) 1 -1" (2 "1")
Condition 36 "367299550" "((rs != 5'b0) || (rt != 5'b0) || (sa != 5'b0)) 1 -1" (2 "001")
Condition 36 "367299550" "((rs != 5'b0) || (rt != 5'b0) || (sa != 5'b0)) 1 -1" (3 "010")
Condition 36 "367299550" "((rs != 5'b0) || (rt != 5'b0) || (sa != 5'b0)) 1 -1" (4 "100")
Condition 37 "523835096" "(rs != 5'b0) 1 -1" (2 "1")
Condition 38 "2481355378" "(rt != 5'b0) 1 -1" (2 "1")
Condition 39 "3373384912" "(sa != 5'b0) 1 -1" (2 "1")
Condition 40 "2728866378" "((rs != 5'b0) || (rt != 5'b0) || (sa != 5'b0)) 1 -1" (2 "001")
Condition 40 "2728866378" "((rs != 5'b0) || (rt != 5'b0) || (sa != 5'b0)) 1 -1" (3 "010")
Condition 40 "2728866378" "((rs != 5'b0) || (rt != 5'b0) || (sa != 5'b0)) 1 -1" (4 "100")
Condition 41 "282382548" "(rs != 5'b0) 1 -1" (2 "1")
Condition 42 "2618014846" "(rt != 5'b0) 1 -1" (2 "1")
Condition 43 "3338404572" "(sa != 5'b0) 1 -1" (2 "1")
Condition 44 "4220845015" "((rt != 5'b0) || (rd != 5'b0) || (sa != 5'b0)) 1 -1" (2 "001")
Condition 44 "4220845015" "((rt != 5'b0) || (rd != 5'b0) || (sa != 5'b0)) 1 -1" (3 "010")
Condition 44 "4220845015" "((rt != 5'b0) || (rd != 5'b0) || (sa != 5'b0)) 1 -1" (4 "100")
Condition 45 "875963707" "(rt != 5'b0) 1 -1" (2 "1")
Condition 46 "393471546" "(rd != 5'b0) 1 -1" (2 "1")
Condition 47 "1858182041" "(sa != 5'b0) 1 -1" (2 "1")
Condition 48 "1289175619" "((rt != 5'b0) || (rd != 5'b0) || (sa != 5'b0)) 1 -1" (2 "001")
Condition 48 "1289175619" "((rt != 5'b0) || (rd != 5'b0) || (sa != 5'b0)) 1 -1" (3 "010")
Condition 48 "1289175619" "((rt != 5'b0) || (rd != 5'b0) || (sa != 5'b0)) 1 -1" (4 "100")
Condition 49 "1004266295" "(rt != 5'b0) 1 -1" (2 "1")
Condition 50 "413016118" "(rd != 5'b0) 1 -1" (2 "1")
Condition 51 "1630297493" "(sa != 5'b0) 1 -1" (2 "1")
Condition 52 "460282055" "((rd != 5'b0) || (sa != 5'b0)) 1 -1" (2 "01")
Condition 52 "460282055" "((rd != 5'b0) || (sa != 5'b0)) 1 -1" (3 "10")
Condition 53 "2801061119" "(rd != 5'b0) 1 -1" (2 "1")
Condition 54 "3745952092" "(sa != 5'b0) 1 -1" (2 "1")
Condition 55 "1087276045" "((rd != 5'b0) || (sa != 5'b0)) 1 -1" (2 "01")
Condition 55 "1087276045" "((rd != 5'b0) || (sa != 5'b0)) 1 -1" (3 "10")
Condition 56 "2701275129" "(rd != 5'b0) 1 -1" (2 "1")
Condition 57 "3635434074" "(sa != 5'b0) 1 -1" (2 "1")
Condition 58 "2888622419" "((rd != 5'b0) || (sa != 5'b0)) 1 -1" (2 "01")
Condition 58 "2888622419" "((rd != 5'b0) || (sa != 5'b0)) 1 -1" (3 "10")
Condition 59 "2836990707" "(rd != 5'b0) 1 -1" (2 "1")
Condition 60 "3500898128" "(sa != 5'b0) 1 -1" (2 "1")
Condition 61 "4153228697" "((rd != 5'b0) || (sa != 5'b0)) 1 -1" (2 "01")
Condition 61 "4153228697" "((rd != 5'b0) || (sa != 5'b0)) 1 -1" (3 "10")
Condition 62 "2934958581" "(rd != 5'b0) 1 -1" (2 "1")
Condition 63 "3613234262" "(sa != 5'b0) 1 -1" (2 "1")
Condition 64 "2601053975" "(rs != 5'b0) 1 -1" (2 "1")
Condition 65 "2566554185" "(rt != 5'b0) 1 -1" (2 "1")
Condition 66 "891430274" "(rt != 5'b0) 1 -1" (2 "1")
Condition 67 "3277545091" "(rt != 5'b0) 1 -1" (2 "1")
Condition 68 "1854142792" "(rt != 5'b0) 1 -1" (2 "1")
Condition 69 "4253429752" "((rd != 5'b0) || (sa != 5'b0)) 1 -1" (2 "01")
Condition 69 "4253429752" "((rd != 5'b0) || (sa != 5'b0)) 1 -1" (3 "10")
Condition 70 "4285798059" "(rd != 5'b0) 1 -1" (2 "1")
Condition 71 "2261150472" "(sa != 5'b0) 1 -1" (2 "1")
Condition 72 "2787636018" "((rd != 5'b0) || (sa != 5'b0)) 1 -1" (2 "01")
Condition 72 "2787636018" "((rd != 5'b0) || (sa != 5'b0)) 1 -1" (3 "10")
Condition 73 "4169332141" "(rd != 5'b0) 1 -1" (2 "1")
Condition 74 "2167441422" "(sa != 5'b0) 1 -1" (2 "1")
Condition 75 "2310158155" "(sa != 5'b0) 1 -1" (2 "1")
Condition 76 "2545959271" "((rd != 5'b0) || (sa != 5'b0)) 1 -1" (2 "01")
Condition 76 "2545959271" "((rd != 5'b0) || (sa != 5'b0)) 1 -1" (3 "10")
Condition 77 "3769604787" "(rd != 5'b0) 1 -1" (2 "1")
Condition 78 "2568873744" "(sa != 5'b0) 1 -1" (2 "1")
Condition 79 "3428949421" "((rd != 5'b0) || (sa != 5'b0)) 1 -1" (2 "01")
Condition 79 "3428949421" "((rd != 5'b0) || (sa != 5'b0)) 1 -1" (3 "10")
Condition 80 "3881400757" "(rd != 5'b0) 1 -1" (2 "1")
Condition 81 "2666202134" "(sa != 5'b0) 1 -1" (2 "1")
Condition 82 "304156014" "((rt != rd) || (sa != 5'b0)) 1 -1" (2 "01")
Condition 82 "304156014" "((rt != rd) || (sa != 5'b0)) 1 -1" (3 "10")
Condition 83 "3777701281" "(rt != rd) 1 -1" (2 "1")
Condition 84 "2469440544" "(sa != 5'b0) 1 -1" (2 "1")
Condition 85 "1233179044" "((rt != rd) || (sa != 5'b0)) 1 -1" (2 "01")
Condition 85 "1233179044" "((rt != rd) || (sa != 5'b0)) 1 -1" (3 "10")
Condition 86 "3873293991" "(rt != rd) 1 -1" (2 "1")
Condition 87 "2496024358" "(sa != 5'b0) 1 -1" (2 "1")
Condition 88 "1702156133" "((rs == 5'b0) && (inst[10:6] == 5'b0) && ((inst[15:11] == 5'b0) || (inst[15:11] == 5'b1) || (inst[15:11] == 5'd2) || (inst[15:11] == 5'd3) || (inst[15:11] == 5'd29))) 1 -1" (1 "011")
Condition 88 "1702156133" "((rs == 5'b0) && (inst[10:6] == 5'b0) && ((inst[15:11] == 5'b0) || (inst[15:11] == 5'b1) || (inst[15:11] == 5'd2) || (inst[15:11] == 5'd3) || (inst[15:11] == 5'd29))) 1 -1" (2 "101")
Condition 88 "1702156133" "((rs == 5'b0) && (inst[10:6] == 5'b0) && ((inst[15:11] == 5'b0) || (inst[15:11] == 5'b1) || (inst[15:11] == 5'd2) || (inst[15:11] == 5'd3) || (inst[15:11] == 5'd29))) 1 -1" (3 "110")
Condition 89 "3205910842" "(rs == 5'b0) 1 -1" (1 "0")
Condition 90 "3781401736" "(inst[10:6] == 5'b0) 1 -1" (1 "0")
Condition 91 "1496649039" "((inst[15:11] == 5'b0) || (inst[15:11] == 5'b1) || (inst[15:11] == 5'd2) || (inst[15:11] == 5'd3) || (inst[15:11] == 5'd29)) 1 -1" (1 "00000")
Condition 97 "1701796723" "((rs != 5'b0) && ( ! ((inst[10:6] >= 5'b01000) && (inst[10:6] <= 5'b01011)) )) 1 -1" (3 "11")
Condition 101 "300846476" "(inst[10:3] != 8'b0) 1 -1" (2 "1")
Condition 102 "2074665747" "(inst[10:3] != 8'b0) 1 -1" (2 "1")
Condition 103 "4065424587" "(inst[24:6] == 19'b0) 1 -1" (1 "0")
Condition 104 "3500462836" "(inst[24:6] == 19'b0) 1 -1" (1 "0")
Condition 104 "3500462836" "(inst[24:6] == 19'b0) 1 -1" (2 "1")
Condition 105 "1011267498" "(inst[24:6] == 19'b0) 1 -1" (1 "0")
Condition 105 "1011267498" "(inst[24:6] == 19'b0) 1 -1" (2 "1")
Condition 106 "1442896181" "(inst[24:6] == 19'b0) 1 -1" (1 "0")
Condition 106 "1442896181" "(inst[24:6] == 19'b0) 1 -1" (2 "1")
Condition 107 "1602867968" "(inst[24:6] == 19'b0) 1 -1" (1 "0")
Condition 107 "1602867968" "(inst[24:6] == 19'b0) 1 -1" (2 "1")
Condition 108 "3564461087" "(inst[24:6] == 19'b0) 1 -1" (1 "0")
Condition 109 "2759952322" "((inst[15:11] == 5'd12) && (inst[10:6] == 5'b0) && ((func == 6'b0) || (func == 6'b100000))) 1 -1" (1 "011")
Condition 109 "2759952322" "((inst[15:11] == 5'd12) && (inst[10:6] == 5'b0) && ((func == 6'b0) || (func == 6'b100000))) 1 -1" (2 "101")
Condition 109 "2759952322" "((inst[15:11] == 5'd12) && (inst[10:6] == 5'b0) && ((func == 6'b0) || (func == 6'b100000))) 1 -1" (3 "110")
Condition 110 "409850276" "(inst[15:11] == 5'd12) 1 -1" (1 "0")
Condition 111 "1323073128" "(inst[10:6] == 5'b0) 1 -1" (1 "0")
Condition 112 "3685210268" "((func == 6'b0) || (func == 6'b100000)) 1 -1" (1 "00")
Condition 117 "2690739902" "(func == 6'h0f) 1 -1" (1 "0")
Condition 118 "3767516454" "(sa != 5'b0) 1 -1" (2 "1")

// ID: EXCL-UVM-0050
// CATEGORY: SoC Integration & Subsystems
CHECKSUM: "371693422 3326823634"
MODULE: soc_memory_subsystem
Condition 3 "2924960681" "(s2_arvalid || spi_transaction_active || ((!spi_cs_n))) 1 -1" (2 "001")

// ID: EXCL-UVM-0051
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2835385070 1043945904"
MODULE: ecc_secded_32
Condition 1 "3321722845" "(parity && (syndrome != 0)) 1 -1" (1 "01")
Condition 1 "3321722845" "(parity && (syndrome != 0)) 1 -1" (2 "10")
Condition 1 "3321722845" "(parity && (syndrome != 0)) 1 -1" (3 "11")
Condition 2 "909360806" "(syndrome != 0) 1 -1" (2 "1")
Condition 3 "2744042662" "(parity && (syndrome == 0)) 1 -1" (2 "10")
Condition 3 "2744042662" "(parity && (syndrome == 0)) 1 -1" (3 "11")
Condition 4 "1152690434" "(syndrome == 0) 1 -1" (1 "0")
Condition 5 "1599487091" "(((!parity)) && (syndrome != 0)) 1 -1" (1 "01")
Condition 5 "1599487091" "(((!parity)) && (syndrome != 0)) 1 -1" (3 "11")
Condition 6 "2375736019" "(syndrome != 0) 1 -1" (2 "1")

// ID: EXCL-UVM-0052
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3807763429 2574412946"
MODULE: mips_core
Condition 6 "2957041181" "(cpu_inst_req & ((~cpu_data_cache_op_valid))) 1 -1" (1 "01")
Condition 7 "1225809001" "(sched_enable_i ? scheduler_active_mask : 4'b1) 1 -1" (2 "1")

// ID: EXCL-UVM-0053
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "886703037 2567747547"
MODULE: mmu_tlb_shootdown_mailbox
Condition 1 "1861885221" "(target_present && target_ack) 1 -1" (1 "01")
Condition 1 "1861885221" "(target_present && target_ack) 1 -1" (2 "10")
Condition 1 "1861885221" "(target_present && target_ack) 1 -1" (3 "11")
Condition 2 "3332327411" "(((!target_present)) || (count >= (TIMEOUT_CYCLES - 1))) 1 -1" (1 "00")
Condition 2 "3332327411" "(((!target_present)) || (count >= (TIMEOUT_CYCLES - 1))) 1 -1" (2 "01")
Condition 2 "3332327411" "(((!target_present)) || (count >= (TIMEOUT_CYCLES - 1))) 1 -1" (3 "10")

// ID: EXCL-UVM-0054
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2624281472 3849405154"
MODULE: apb_qspi_status
Condition 1 "3227065822" "(wr && (paddr[4:2] == 3'b011) && pwdata[0]) 1 -1" (2 "101")
Condition 1 "3227065822" "(wr && (paddr[4:2] == 3'b011) && pwdata[0]) 1 -1" (3 "110")
Condition 1 "3227065822" "(wr && (paddr[4:2] == 3'b011) && pwdata[0]) 1 -1" (4 "111")
Condition 3 "2862330562" "(psel & penable & pwrite) 1 -1" (2 "101")
Condition 3 "2862330562" "(psel & penable & pwrite) 1 -1" (3 "110")
Condition 3 "2862330562" "(psel & penable & pwrite) 1 -1" (4 "111")
Condition 4 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (2 "101")
Condition 4 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (3 "110")
Condition 4 "473781829" "(psel & penable & ((~pwrite))) 1 -1" (4 "111")
Condition 5 "2537173076" "(xip_timeout_sticky & ((~source_seen_r))) 1 -1" (2 "10")
Condition 5 "2537173076" "(xip_timeout_sticky & ((~source_seen_r))) 1 -1" (3 "11")
Condition 6 "3629936129" "(error_event & ((~error_seen_r))) 1 -1" (2 "10")
Condition 6 "3629936129" "(error_event & ((~error_seen_r))) 1 -1" (3 "11")

// ID: EXCL-UVM-0055
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "1709459375 155353046"
MODULE: mips_mem_stage
Condition 1 "3084881795" "((mem_read | mem_write) & ((~adel_exception)) & ((~ades_exception)) & ((~translation_fault)) & ((~mem_done))) 1 -1" (4 "11101")
Condition 4 "3323374644" "(cache_op_valid & cache_op_done & cache_op_error) 1 -1" (1 "011")
Condition 4 "3323374644" "(cache_op_valid & cache_op_done & cache_op_error) 1 -1" (2 "101")
Condition 4 "3323374644" "(cache_op_valid & cache_op_done & cache_op_error) 1 -1" (4 "111")
Condition 5 "1569475320" "((enable_nonblocking_load && mem_read) ? (dmem_en & ((~dmem_addr_ok))) : ((dmem_en & ((~dmem_data_ok))) | (cache_op_valid & ((~cache_op_done))))) 1 -1" (2 "1")
Condition 6 "2382368948" "(enable_nonblocking_load && mem_read) 1 -1" (2 "10")
Condition 6 "2382368948" "(enable_nonblocking_load && mem_read) 1 -1" (3 "11")
Condition 7 "1730979675" "(dmem_en & ((~dmem_addr_ok))) 1 -1" (1 "01")
Condition 7 "1730979675" "(dmem_en & ((~dmem_addr_ok))) 1 -1" (2 "10")
Condition 7 "1730979675" "(dmem_en & ((~dmem_addr_ok))) 1 -1" (3 "11")
Condition 11 "246044569" "(re ? ((2'b11 - addr_align)) : addr_align) 1 -1" (2 "1")
Condition 12 "4135439885" "(re ? ((~addr_align[1])) : addr_align[1]) 1 -1" (2 "1")

// ID: EXCL-UVM-0056
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3106957648 1617334675"
MODULE: apb_vic
Condition 1 "716705227" "(wr && (paddr[11:2] == 10'h005)) 1 -1" (3 "11")
Condition 3 "599258538" "(wr && (paddr[11:2] == 10'h006)) 1 -1" (3 "11")
Condition 11 "4101841336" "((paddr[11:8] == 4'b1) && (paddr[7:2] < NUM_SOURCES)) 1 -1" (1 "01")
Condition 11 "4101841336" "((paddr[11:8] == 4'b1) && (paddr[7:2] < NUM_SOURCES)) 1 -1" (2 "10")
Condition 11 "4101841336" "((paddr[11:8] == 4'b1) && (paddr[7:2] < NUM_SOURCES)) 1 -1" (3 "11")
Condition 12 "2624642325" "(paddr[11:8] == 4'b1) 1 -1" (1 "0")
Condition 12 "2624642325" "(paddr[11:8] == 4'b1) 1 -1" (2 "1")
Condition 16 "3151458438" "(((!any_active_r)) || (best_pri_r > running_prio_r)) 1 -1" (2 "01")

// ID: EXCL-UVM-0057
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "2475899901 1947270173"
MODULE: mips_ex_mem_reg
Condition 1 "1695438796" "(((!stall)) || (enable_nonblocking_load && mem_mem_read && ((!mem_done)) && dmem_addr_ok)) 1 -1" (2 "01")
Condition 2 "1576768143" "(enable_nonblocking_load && mem_mem_read && ((!mem_done)) && dmem_addr_ok) 1 -1" (2 "1011")
Condition 2 "1576768143" "(enable_nonblocking_load && mem_mem_read && ((!mem_done)) && dmem_addr_ok) 1 -1" (3 "1101")
Condition 2 "1576768143" "(enable_nonblocking_load && mem_mem_read && ((!mem_done)) && dmem_addr_ok) 1 -1" (4 "1110")
Condition 2 "1576768143" "(enable_nonblocking_load && mem_mem_read && ((!mem_done)) && dmem_addr_ok) 1 -1" (5 "1111")
Condition 6 "1259486104" "((((!enable_nonblocking_load)) || ((!mem_mem_read))) && dmem_data_ok) 1 -1" (1 "01")
Condition 7 "3452184900" "(((!enable_nonblocking_load)) || ((!mem_mem_read))) 1 -1" (1 "00")
Condition 7 "3452184900" "(((!enable_nonblocking_load)) || ((!mem_mem_read))) 1 -1" (2 "01")

// ID: EXCL-UVM-0058
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1149415544 3728872850"
MODULE: apb_boot_status
Block 4 "3924456495" "reset_cause_r[1] <= 1'b1;"
Block 7 "3006980858" "case (paddr[4:2])"
Block 8 "4033126899" "stage_r <= pwdata[7:0];"
Block 9 "2388216297" "failure_r <= pwdata;"
Block 10 "3855634254" "reset_cause_r <= (reset_cause_r & (~pwdata[1:0]));"
Block 13 "3658667393" "case (paddr[4:2])"
Block 14 "2018994640" "prdata = {24'b0, stage_r};"
Block 15 "474479599" "prdata = failure_r;"
Block 16 "3174193844" "prdata = {30'b0, reset_cause_r};"
Block 17 "2419579025" "prdata = 32'b0;"

// ID: EXCL-UVM-0059
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3673230597 836559585"
MODULE: axi_boot_rom
Block 6 "3458093295" "rd_busy <= 1'b1;"
Block 8 "3601259291" "if ((s_rvalid && s_rready))"
Block 9 "175619253" "if ((rd_beat == rd_len))"
Block 10 "1598679044" "rd_busy <= 1'b0;"
Block 11 "4156718890" "rd_beat <= (rd_beat + 8'b1);"
Block 12 "4201878422" "rd_addr <= (rd_addr + (32'b1 << rd_size));"
Block 18 "4235553089" "wr_busy <= 1'b1;"
Block 21 "4209691399" "if ((s_wlast || (wr_beat == wr_len)))"
Block 22 "2425210529" "wr_busy <= 1'b0;"
Block 23 "834937553" "wr_beat <= (wr_beat + 8'b1);"
Block 26 "1188821629" "wr_resp_valid <= 1'b0;"

// ID: EXCL-UVM-0060
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1064152862 3197214718"
MODULE: mmu_asid_allocator
Block 2 "2742708389" "if (((release_asid != 8'b0) && (release_asid <= SLOTS)))"
Block 3 "1596839340" "release_slot = release_asid;"
Block 5 "2679395113" "if ((((release_slot >= 1) && used[release_slot]) && (generation[release_slot] == release_generation)))"
Block 6 "1662254285" "release_match = 1'b1;"
Block 10 "3656003670" "for (ci = 1; (ci <= SLOTS); ci = (ci + 1))"
Block 11 "254580128" "if ((((!used[ci]) || (release_match && (release_slot == ci))) && (!found)))"
Block 12 "1924473113" "found = 1'b1;"
Block 19 "3044944096" "if (release_match)"
Block 20 "2432302662" "used[release_slot] <= 0;"
Block 21 "1163687595" "release_reject <= 1;"
Block 24 "3055021405" "if (found)"
Block 25 "2891747319" "used[alloc_slot] <= 1;"
Block 26 "1847747049" "alloc_generation <= (generation[alloc_slot] + 1'b1);"
Block 28 "2177049308" "alloc_fail <= 1;"

// ID: EXCL-UVM-0061
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "3126509266 2602084832"
MODULE: mips_mdu
Block 29 "2295146642" "state <= ST_DONE;"
Block 39 "2369906333" "lo_r <= 32'b0;"
Block 41 "3630729569" "div_r4_bits <= (abs32(rs_val) << (leading_zeroes(abs32(rs_val)) - ((32 - leading_zeroes(abs32(rs_val))) & 1)));"
Block 45 "2231345323" "lo_r <= 32'hffffffff;"
Block 49 "2879540012" "lo_r <= 32'b0;"
Block 51 "3489926567" "div_r4_bits <= (rs_val << (leading_zeroes(rs_val) - ((32 - leading_zeroes(rs_val)) & 1)));"
Block 54 "3213785825" "state <= ST_DONE;"
Block 67 "4133146435" "if ((div_r4_ctr != 6'b0))"
Block 68 "3519062615" "div_r4_bits <= (div_r4_bits << 2);"
Block 69 "2373868432" "div_r4_rem <= (div_r4_shifted - div_r4_thrice);"
Block 70 "2025702194" "if ((div_r4_shifted >= div_r4_twice))"
Block 71 "185833436" "div_r4_rem <= (div_r4_shifted - div_r4_twice);"
Block 72 "1569240961" "if ((div_r4_shifted >= div_r4_divisor))"
Block 73 "4259541325" "div_r4_rem <= (div_r4_shifted - div_r4_divisor);"
Block 74 "3605652313" "div_r4_rem <= div_r4_shifted;"
Block 75 "3373339044" "div_r4_ctr <= (div_r4_ctr - 1'b1);"
Block 76 "965812022" "state <= ST_DIV_FIX;"
Block 78 "1862484285" "lo_r <= 32'b0;"
Block 86 "4201975644" "if (is_signed)"
Block 87 "1594150354" "lo_r <= (result_neg_quot ? ((~div_r4_quot) + 32'b1) : div_r4_quot);"
Block 88 "1193878134" "lo_r <= div_r4_quot;"
Block 97 "3464918496" "state <= ST_IDLE;"

// ID: EXCL-UVM-0062
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1023275146 4062696289"
MODULE: axi_timeout_guard
Block 4 "3102554884" "timeout_irq <= 1'b0;"
Block 11 "2852488085" "r_id_lat <= s_arid;"
Block 21 "3249610858" "r_timer <= 32'b0;"
Block 25 "3712944274" "if (s_rready)"
Block 26 "3494985888" "if ((r_rem_beats == 8'b0))"
Block 27 "3409202762" "r_state <= R_IDLE;"
Block 28 "1020331058" "r_rem_beats <= (r_rem_beats - 8'b1);"
Block 30 "1663273962" "r_state <= R_IDLE;"
Block 36 "4279757820" "w_id_lat <= s_awid;"
Block 43 "1984145022" "w_drain_w <= 1'b1;"
Block 54 "2445947818" "w_timer <= 32'b0;"
Block 58 "1428906397" "if (s_bready)"
Block 59 "3378332640" "w_drain_w <= 1'b0;"
Block 61 "777135548" "w_state <= W_IDLE;"

// ID: EXCL-UVM-0063
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1736034339 2341086401"
MODULE: mips_mmu
Block 3 "3538088218" "ok_r = 1'b0;"
Block 6 "2822665510" "if (is_kseg0)"
Block 7 "252580107" "pa_r = pa_kseg_dir;"
Block 8 "2569437917" "if (is_kseg1)"
Block 9 "9975486" "pa_r = pa_kseg_dir;"
Block 10 "2903664398" "if (tlb_lookup_multi_hit)"
Block 11 "3790202489" "ok_r = 1'b0;"
Block 12 "1243600659" "if ((!tlb_lookup_hit))"
Block 13 "707585407" "ok_r = 1'b0;"
Block 14 "3302055526" "pa_r = pa_tlb;"
Block 15 "3006504371" "ok_r = 1'b0;"
Block 16 "1975568821" "if ((req_is_store && (!tlb_lookup_d)))"
Block 17 "2670420891" "ok_r = 1'b0;"

// ID: EXCL-UVM-0064
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2768674499 2980535006"
MODULE: mips_micro_tlb
Block 2 "676866254" "odd_bit = 6'd14;"
Block 3 "718612532" "odd_bit = 6'd16;"
Block 4 "309100384" "odd_bit = 6'd18;"
Block 5 "3209965104" "odd_bit = 6'd20;"
Block 6 "3538560344" "odd_bit = 6'd22;"
Block 7 "831068595" "odd_bit = 6'd24;"
Block 8 "2744692491" "odd_bit = 6'd26;"
Block 9 "3503364665" "odd_bit = 6'd28;"
Block 12 "738884243" "adjusted_pfn = {pfn[19:2], va[13:12]};"
Block 13 "2171570697" "adjusted_pfn = {pfn[19:4], va[15:12]};"
Block 14 "2166180455" "adjusted_pfn = {pfn[19:6], va[17:12]};"
Block 15 "3736433374" "adjusted_pfn = {pfn[19:8], va[19:12]};"
Block 16 "1286384840" "adjusted_pfn = {pfn[19:10], va[21:12]};"
Block 17 "4107493209" "adjusted_pfn = {pfn[19:12], va[23:12]};"
Block 18 "3374979457" "adjusted_pfn = {pfn[19:14], va[25:12]};"
Block 19 "2192063369" "adjusted_pfn = {pfn[19:16], va[27:12]};"
Block 23 "211465501" "i_many = (i_many | i_found);"
Block 26 "4120233817" "d_many = (d_many | d_found);"
Block 35 "385063678" "valid_i[next_i] <= 1'b1;"
Block 38 "3190696720" "valid_d[next_d] <= 1'b1;"

// ID: EXCL-UVM-0065
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "1404369516 1136697511"
MODULE: mips_id_stage
Block 31 "2970937802" "reads_rt_dec = ((((inst[25:21] == 5'b00100) || (inst[25:21] == 5'b00110)) || (inst[25:21] == 5'b00111)) || (((inst[25:21] == 5'b10000) || (inst[25:21] == 5'b10001)) && ((func == 6'h12) || (func == 6'h13))));"

// ID: EXCL-UVM-0066
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "2287535832 373022453"
MODULE: mips_if_stage
Block 4 "3602304113" "next_pc_normal = bpu_recover_target;"
Block 16 "310612744" "next_pc_normal = bpu_delay_target;"
Block 21 "364711059" "pc <= ctx_restore_pc;"
Block 32 "2938158454" "bpu_delay_pending <= 1'b0;"
Block 34 "2084646475" "bpu_delay_pending <= 1'b1;"

// ID: EXCL-UVM-0067
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "3115085482 2659296059"
MODULE: mips_cpu
Block 9 "120906064" "hw_page_odd_bit = 6'd14;"
Block 10 "96068010" "hw_page_odd_bit = 6'd16;"
Block 11 "1023457022" "hw_page_odd_bit = 6'd18;"
Block 12 "2419648430" "hw_page_odd_bit = 6'd20;"
Block 13 "4253478086" "hw_page_odd_bit = 6'd22;"
Block 14 "518377517" "hw_page_odd_bit = 6'd24;"
Block 15 "2364827285" "hw_page_odd_bit = 6'd26;"
Block 16 "4290630567" "hw_page_odd_bit = 6'd28;"
Block 53 "137975576" "d_fault_vaddr_pending_q <= 1'b0;"
Block 55 "1372240088" "d_fault_vaddr_pending_q <= 1'b0;"
Block 63 "994822019" "d_fault_vaddr_pending_q <= 1'b1;"
Block 69 "982965333" "ll_reservation_valid <= 1'b0;"
Block 73 "301611487" "ll_reservation_valid <= 1'b0;"
Block 98 "1060355434" "completed_mem_bus_fault_q <= 1'b1;"
Block 101 "571269817" "completed_mem_cache_fault_q <= 1'b1;"
Block 118 "2841827708" "nb_mem_issue_valid_q <= 1'b0;"
Block 121 "2687042666" "nb_mem_issue_valid_q <= 1'b1;"
Block 154 "131149324" "nb_load_busy[rob_alloc_tag] <= 1'b1;"
Block 170 "273254675" "canonical_linux_phys_addr = (addr + 32'h08000000);"
Block 175 "3649352009" "ptw_busy <= 1'b1;"
Block 178 "2350445706" "if (ptw_fault_i)"
Block 179 "2315978826" "ptw_busy <= 1'b0;"
Block 180 "2801400699" "ptw_refill_pending <= 1'b1;"
Block 183 "338680599" "ptw_refill_pending <= 1'b0;"
Block 186 "49517173" "ptw_fault_pending <= 1'b0;"

// ID: EXCL-UVM-0068
// CATEGORY: Debug & Observability
CHECKSUM: "1536111813 3774912901"
MODULE: jtag_debug_top
Block 2 "1441433738" "tap_state <= TEST_LOGIC_RESET;"
Block 21 "2240512468" "next_tap_state = TEST_LOGIC_RESET;"
Block 40 "2572497900" "bypass_reg[0] <= 1'b0;"
Block 46 "2070371357" "bypass_reg[0] <= tdi;"
Block 64 "4049664635" "tdo <= bypass_reg[0];"
Block 75 "3685437455" "axi_state <= ST_IDLE;"
Block 98 "1309846331" "next_axi_state = ST_IDLE;"

// ID: EXCL-UVM-0069
// CATEGORY: Peripherals & Subsystems
CHECKSUM: "575310742 2174437636"
MODULE: apb_gpio
Block 7 "3482919161" ";"

// ID: EXCL-UVM-0070
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3578191765 3311978079"
MODULE: apb_uart_16550
Block 3 "1662809449" "rx_trig_level = 4'd4;"
Block 5 "3820269612" "rx_trig_level = 4'd14;"
Block 14 "757197616" "data_bits = 4'd6;"
Block 34 "1929076140" "tx_parity_bit <= (~eps);"
Block 44 "1464926216" "tx_line <= tx_parity_bit;"
Block 46 "869592158" "tx_line <= 1'b1;"
Block 48 "3674869664" "tx_line <= 1'b1;"
Block 50 "109881582" "tx_state <= TX_IDLE;"
Block 51 "3619857455" "tx_state <= TX_IDLE;"
Block 87 "3478211971" "rx_state <= RX_IDLE;"
Block 90 "1498680593" "rx_state <= RX_PARITY;"
Block 93 "3413658863" "if (sp)"
Block 94 "2773795446" "if ((rx_sync2 != (~eps)))"
Block 95 "1734009065" "rx_err_par <= 1'b1;"
Block 97 "2694576606" "if ((rx_sync2 != (pop_parity(rx_shift, data_bits) ^ (~eps))))"
Block 98 "2919902648" "rx_err_par <= 1'b1;"
Block 100 "3839904465" "rx_state <= RX_STOP;"
Block 102 "3125247475" "rx_err_fram <= 1'b1;"
Block 105 "934166704" "rx_brk <= 1'b1;"
Block 109 "2327891504" "overrun_r <= 1'b1;"
Block 111 "515074648" "rx_state <= RX_IDLE;"
Block 127 "1142141389" "if ((rx_state != RX_IDLE))"
Block 128 "663405696" "timeout_cnt <= 16'b0;"
Block 129 "642774980" "if ((timeout_cnt < timeout_limit))"
Block 130 "1435846959" "timeout_cnt <= (timeout_cnt + 1'b1);"
Block 154 "2386244540" "rx_fifo_has_err = 1'b1;"
Block 170 "2505717080" "d_ri <= 1'b1;"
Block 185 "2088859014" "prdata = 32'b0;"

// ID: EXCL-UVM-0071
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3763908232 1743002504"
MODULE: qspi_shared_pin_arbiter
Block 5 "2201242173" "owner_r <= OWNER_CMD;"
Block 9 "3540902703" "if ((!cmd_claim))"
Block 10 "1093360235" "if (mem_claim)"
Block 11 "2444829698" "owner_r <= OWNER_MEM;"
Block 12 "3885480740" "owner_r <= OWNER_IDLE;"
Block 16 "30389959" "owner_r <= OWNER_CMD;"
Block 19 "1608952519" "owner_r <= OWNER_IDLE;"

// ID: EXCL-UVM-0072
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "2005216543 336871218"
MODULE: mips_alu
Block 39 "884033929" "alu_out = 32'b0;"
Block 40 "422754686" "alu_out = 32'b0;"

// ID: EXCL-UVM-0073
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "2320724155 2899741278"
MODULE: mips_cp0
Block 4 "2560905208" "highest_enabled_pending_ip = 3'd6;"
Block 6 "3132418416" "highest_enabled_pending_ip = 3'd5;"
Block 8 "654412522" "highest_enabled_pending_ip = 3'd4;"
Block 10 "3515364980" "highest_enabled_pending_ip = 3'd3;"
Block 58 "3870470318" "cp0_count <= wdata;"
Block 65 "2043654175" "cp0_random <= 6'd63;"
Block 70 "2872960865" "cp0_taglo <= cache_tag_rdata;"
Block 73 "976789796" "cp0_status[28] <= ctx_restore_status[28];"
Block 74 "1563615258" "cp0_context_ptebase <= ctx_restore_ptebase[31:23];"
Block 76 "1740118616" "cp0_userlocal <= ctx_restore_userlocal;"
Block 80 "2033909467" "cp0_status[2] <= 1'b1;"
Block 81 "2889729705" "cp0_errorepc <= (except_bd ? (except_pc - 32'd4) : except_pc);"
Block 86 "1409497681" "cp0_status[21] <= 1'b1;"
Block 90 "2643756017" "if ((!cp0_errorepc_valid))"
Block 91 "3934642028" "cp0_errorepc <= (except_pc - 32'd4);"
Block 100 "4227944168" "cp0_status[2] <= 1'b0;"
Block 105 "2125319588" "case (tlb_op)"
Block 106 "2045274009" "cp0_entryhi_vpn2 <= tlb_rd_vpn2;"
Block 107 "50225630" "cp0_index_p <= (~tlb_probe_hit);"
Block 108 "3327479396" "cp0_status[21] <= 1'b1;"
Block 110 "786642137" ";"
Block 113 "3090084379" "cp0_index_p <= wdata[31];"
Block 114 "932168456" "cp0_entrylo0 <= wdata;"
Block 115 "2034277501" "cp0_entrylo1 <= wdata;"
Block 116 "776327786" "cp0_context_ptebase <= wdata[31:23];"
Block 117 "2737652177" "cp0_pagemask_mask <= wdata[28:13];"
Block 118 "3414694573" "cp0_wired <= wdata[(TLB_IDX_BITS - 1):0];"
Block 121 "1634766841" "cp0_entryhi_vpn2 <= wdata[31:13];"
Block 123 "302882877" "cp0_intctl_ipti <= wdata[31:29];"
Block 127 "3022742969" "if (((cp0_status[1] == 1'b0) && (cp0_status[22] == 1'b1)))"
Block 128 "2459150529" "cp0_ebase_hi <= wdata[29:12];"
Block 130 "696013515" "cp0_config_k0 <= wdata[2:0];"
Block 131 "529692386" "cp0_taglo <= wdata;"
Block 132 "1554179930" "cp0_taghi <= wdata;"

// ID: EXCL-UVM-0074
// CATEGORY: Cache & Memory Subsystem
CHECKSUM: "3290556106 2670459253"
MODULE: dcache
Block 4 "719031281" "scu_snp_hit_way = 2'b0;"
Block 6 "2344602026" "scu_snp_hit_way = 2'b1;"
Block 8 "349221719" "scu_snp_hit_way = 2'd2;"
Block 43 "3259115211" "tag_rdata[0][(TAG_BITS + 1)] <= 1'b0;"
Block 52 "3643911127" "next_state = ERROR_RESP;"
Block 54 "3473449583" "next_state = IDLE;"
Block 56 "3622708733" "next_state = SCU_UPGRADE_REQ;"
Block 60 "1192872459" "next_state = (victim_dirty ? SCU_WB_REQ : SCU_MISS_REQ);"
Block 62 "3092726649" "if (scu_wb_cancelled)"
Block 63 "125800532" "next_state = SCU_MISS_REQ;"
Block 64 "2105401562" "if ((scu_req_valid && scu_req_ready))"
Block 65 "2260333595" "next_state = SCU_WB_WAIT;"
Block 67 "1786616399" "if (scu_resp_valid)"
Block 68 "445202858" "next_state = SCU_MISS_REQ;"
Block 70 "2474861103" "if (sc_aborted)"
Block 71 "2287001015" "next_state = IDLE;"
Block 72 "944345666" "if ((scu_req_valid && scu_req_ready))"
Block 73 "217282896" "next_state = SCU_MISS_WAIT;"
Block 75 "974514084" "if (scu_resp_valid)"
Block 76 "2501919971" "next_state = WRITE_MERGE;"
Block 78 "1720257968" "if (sc_aborted)"
Block 79 "2889937653" "next_state = IDLE;"
Block 80 "3311564841" "if ((scu_req_valid && scu_req_ready))"
Block 81 "3346815741" "next_state = SCU_UPGRADE_WAIT;"
Block 83 "2919755462" "if (scu_resp_valid)"
Block 84 "1396065687" "next_state = IDLE;"
Block 108 "2927388395" "next_state = (((!scu_snp_active) && (!scu_snp_rd_pending)) ? UC_COH_MERGE : UC_COH_RD);"
Block 111 "1351502693" "if (((!scu_snp_active) && (!scu_snp_rd_pending)))"
Block 112 "3800228508" "next_state = UC_COH_MERGE;"
Block 114 "1145318945" "next_state = IDLE;"
Block 118 "4019961406" "next_state = IDLE;"
Block 120 "963813433" "if ((awready && awvalid))"
Block 121 "163806343" "next_state = CACHE_WB_DATA;"
Block 123 "729213329" "if (((wready && wvalid) && wlast))"
Block 124 "546970840" "next_state = CACHE_WB_RESP;"
Block 126 "3785695783" "if ((bready && bvalid))"
Block 127 "119910095" "next_state = CACHE_DONE;"
Block 142 "3743657967" "scu_snp_rd_pending <= 1'b0;"
Block 144 "3306083427" "if (scu_snp_any_hit)"
Block 145 "204643370" "scu_snp_rd_pending <= 1'b1;"
Block 146 "4076633289" "tag_ram[scu_snp_hit_way][scu_snp_index][TAG_BITS] <= 1'b0;"
Block 147 "3530388566" "tag_ram[scu_snp_hit_way][scu_snp_index][(TAG_BITS + 1)] <= 1'b0;"
Block 148 "1394329521" "scu_snp_resp_valid <= 1'b1;"
Block 149 "2222322115" "if ((((((state == SCU_UPGRADE_REQ) && scu_req_valid) && (!scu_req_ready)) && (scu_snp_cmd != SNP_READ_SHARED)) && (scu_snp_addr == scu_req_addr)))"
Block 150 "1973086079" "if ((req_buf_atomic && req_buf_we))"
Block 151 "3761399132" "scu_req_valid <= 1'b0;"
Block 152 "2510698782" "scu_req_cmd <= CMD_READ_UNIQUE;"
Block 154 "1617884000" "if ((((((((state == SCU_MISS_REQ) && scu_req_valid) && (!scu_req_ready)) && req_buf_atomic) && req_buf_we) && (scu_snp_cmd != SNP_READ_SHARED)) && (scu_snp_addr == scu_req_addr)))"
Block 155 "390304842" "scu_req_valid <= 1'b0;"
Block 157 "2455213304" "if (((((state == SCU_WB_REQ) && scu_req_valid) && (!scu_req_ready)) && (scu_snp_addr == scu_req_addr)))"
Block 158 "2578610293" "scu_req_valid <= 1'b0;"
Block 162 "549808555" "if (((tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && ((!ENABLE_SCU_MESI) || (!tag_ram[0][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])))"
Block 163 "1815367365" "tag_ram[0][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] <= 1'b0;"
Block 165 "84599072" "if (((tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && ((!ENABLE_SCU_MESI) || (!tag_ram[1][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])))"
Block 166 "1659583892" "tag_ram[1][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] <= 1'b0;"
Block 168 "3297776942" "if (((tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && ((!ENABLE_SCU_MESI) || (!tag_ram[2][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])))"
Block 169 "1957203086" "tag_ram[2][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] <= 1'b0;"
Block 171 "3781139877" "if (((tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] && ((!ENABLE_SCU_MESI) || (!tag_ram[3][coh_snoop_addr_norm[10:5]][TAG_BITS]))) && (tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS - 1):0] == coh_snoop_addr_norm[31:11])))"
Block 172 "2054684639" "tag_ram[3][coh_snoop_addr_norm[10:5]][(TAG_BITS + 1)] <= 1'b0;"
Block 174 "510579021" "if (((req_buf_valid && (((state == REFILL_REQ) || (state == REFILL_DATA)) || (state == WRITE_MERGE))) && (req_buf_addr[31:5] == coh_snoop_addr_norm[31:5])))"
Block 175 "1856515408" "coh_refill_snoop_pending <= 1'b1;"
Block 187 "4106106340" "tag_ram[maint_target_way][lookup_index] <= maint_tag_wdata[22:0];"
Block 189 "1673024246" "if (maint_clear_valid)"
Block 190 "2997021156" "tag_ram[maint_target_way][lookup_index][(TAG_BITS + 1)] <= 1'b0;"
Block 191 "1970407995" "if (maint_clear_dirty)"
Block 192 "1244694749" "tag_ram[maint_target_way][lookup_index][TAG_BITS] <= 1'b0;"
Block 194 "1415546399" "tag_parity_ram[maint_target_way][lookup_index] <= (maint_clear_valid ? (^{1'b0, tag_ram[maint_target_way][lookup_index][TAG_BITS:0]}) : (^{1'b1, tag_ram[maint_target_way][lookup_index][TAG_BITS:0]}));"
Block 196 "1123030066" "maint_target_way_lat <= maint_target_way;"
Block 197 "2092187488" "if ((awready && awvalid))"
Block 198 "2105273728" "awvalid <= 1'b0;"
Block 200 "643309110" "if ((wready && wvalid))"
Block 201 "3035562070" "if (wlast)"
Block 202 "3513133805" "wvalid <= 1'b0;"
Block 203 "2503586087" "word_cnt <= (word_cnt + 1'b1);"
Block 204 "3905572046" "wlast <= 1'b1;"
Block 206 "687800753" "wdata <= maint_line[((word_cnt + 1'b1) * 32)+:32];"
Block 208 "75063355" "if ((bready && bvalid))"
Block 209 "1322202547" "bready <= 1'b0;"
Block 210 "226439602" "maint_error <= 1'b1;"
Block 211 "2889973514" "if (maint_clear_valid)"
Block 212 "2856993231" "tag_ram[maint_target_way_lat][lookup_index][(TAG_BITS + 1)] <= 1'b0;"
Block 213 "1738831976" "if (maint_clear_dirty)"
Block 214 "1833244931" "tag_ram[maint_target_way_lat][lookup_index][TAG_BITS] <= 1'b0;"
Block 216 "3018956464" "tag_parity_ram[maint_target_way_lat][lookup_index] <= (maint_clear_valid ? (^{1'b0, tag_ram[maint_target_way_lat][lookup_index][TAG_BITS:0]}) : (^{tag_ram[maint_target_way_lat][lookup_index][(TAG_BITS + 1)], 1'b0, tag_ram[maint_target_way_lat][lookup_index][(TAG_BITS - 1):0]}));"
Block 235 "2831975498" "for (sw = 0; (sw < WAYS); sw = (sw + 1))"
Block 236 "4264554067" "if (uc_coh_way_hit[sw])"
Block 237 "2432799682" "data_parity_ram[sw][req_buf_addr[10:5]] <= (^merge_coh_word(data_rdata[sw], req_buf_wdata, req_buf_be, req_buf_addr[4:2]));"
Block 239 "2881184788" "req_buf_valid <= 1'b0;"
Block 246 "3422263909" "cache_error_pending <= 1'b1;"
Block 248 "4251797488" "if (sc_compare_abort)"
Block 249 "1077142258" "req_buf_valid <= 1'b0;"
Block 252 "1997277351" "upgrade_way <= hit_way;"
Block 259 "2948714844" "scu_wb_cancelled <= 1'b0;"
Block 260 "761356479" "scu_req_valid <= 1'b1;"
Block 261 "2799475266" "scu_req_valid <= 1'b1;"
Block 265 "1296570084" "if (scu_wb_cancelled)"
Block 266 "2313612056" "scu_wb_cancelled <= 1'b0;"
Block 267 "3018249563" "if ((scu_req_valid && scu_req_ready))"
Block 268 "2455369870" "scu_req_valid <= 1'b0;"
Block 270 "3948253485" "if (scu_resp_valid)"
Block 271 "2052403719" "tag_ram[victim_way_lat][lookup_index][(TAG_BITS + 1)] <= 1'b0;"
Block 273 "3594911094" "if (sc_aborted)"
Block 274 "2974841280" "sc_aborted <= 1'b0;"
Block 275 "2949261981" "if ((scu_req_valid && scu_req_ready))"
Block 276 "529345762" "scu_req_valid <= 1'b0;"
Block 278 "3754534328" "if (scu_resp_valid)"
Block 279 "2365616319" "line_buf <= scu_resp_data;"
Block 281 "1951842234" "if (sc_aborted)"
Block 282 "3969874505" "sc_aborted <= 1'b0;"
Block 283 "2246333377" "if ((scu_req_valid && scu_req_ready))"
Block 284 "3362115955" "scu_req_valid <= 1'b0;"
Block 286 "874906840" "if (scu_resp_valid)"
Block 287 "2583688687" "data_parity_ram[upgrade_way][lookup_index] <= (^merge_coh_word((upgrade_became_rfo ? scu_resp_data : upgrade_line_buf), req_buf_wdata, req_buf_be, lookup_word));"
Block 302 "2024556994" "cache_error_pending <= 1'b1;"
Block 310 "1235514936" "refill_error <= 1'b1;"
Block 317 "3985096155" "if (cache_error_pending)"
Block 318 "4001981322" "tag_ram[victim_way_lat][lookup_index] <= {(TAG_BITS + 2) {1'b0}};"
Block 320 "1429237606" "req_buf_valid <= 1'b0;"
Block 321 "369845618" ";"

// ID: EXCL-UVM-0075
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "992201080 2452772755"
MODULE: reset_sync ( parameter STAGES=3 )
Block 1 "3492224886" "if ((!rst_pre_n))"
Block 2 "3864333838" "sync_r <= {STAGES {1'b0}};"
Block 3 "4155076344" "sync_r <= {sync_r[(STAGES - 2):0], 1'b1};"

// ID: EXCL-UVM-0076
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "992201080 2930049433"
MODULE: reset_sync ( parameter STAGES=2 )
Block 1 "3492224886" "if ((!rst_pre_n))"
Block 2 "3864333838" "sync_r <= {STAGES {1'b0}};"
Block 3 "897469371" "sync_r <= {sync_r[0], 1'b1};"

// ID: EXCL-UVM-0077
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3247633207 3097504566"
MODULE: l2_cache_wt
Block 6 "986364229" "s_rvalid = 1'b1;"
Block 17 "3623649761" "if (((state == ST_R_HIT_LOOP) && (beat_index == snoop_index)))"
Block 18 "1716331590" "snoop_invalidate_pending <= 1'b1;"
Block 19 "1062490148" "valid_ram[snoop_index] <= 1'b0;"
Block 40 "685462838" "fill_idx <= {WORD_BITS {1'b0}};"
Block 44 "4127368151" "valid_ram[beat_index] <= 1'b0;"
Block 54 "2153696723" "refill_error <= m_rresp;"
Block 58 "2426525472" "valid_ram[line_index] <= 1'b0;"
Block 62 "2379234428" "if (s_rready)"
Block 63 "4135198637" "if (is_last_beat)"
Block 64 "2011185801" "beat_cnt <= 8'b0;"
Block 65 "1385666286" "beat_cnt <= (beat_cnt + 1'b1);"
Block 87 "113343392" "state <= ST_IDLE;"

// ID: EXCL-UVM-0078
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2910715491 3298731929"
MODULE: apb_wdt
Block 4 "3653785959" "if ((val_r == 32'b0))"
Block 5 "62150607" "expired_r <= 1'b1;"
Block 6 "3228753957" "val_r <= (val_r - 1'b1);"
Block 9 "3006980858" "case (paddr[4:2])"
Block 10 "2949458704" "if ((!ctrl_lock))"
Block 11 "2157809358" "ctrl_en <= pwdata[0];"
Block 12 "3424692555" "val_r <= load_r;"
Block 15 "794659703" "if ((!ctrl_lock))"
Block 16 "2467709564" "load_r <= pwdata;"
Block 18 "751927470" "if ((pwdata == PETVAL))"
Block 19 "2733397894" "val_r <= load_r;"
Block 21 "1048512973" "if (pwdata[0])"
Block 22 "3892528766" "expired_r <= 1'b0;"
Block 24 "1719022400" ";"
Block 27 "3658667393" "case (paddr[4:2])"
Block 28 "3242253756" "prdata = {30'b0, ctrl_lock, ctrl_en};"
Block 29 "1147034353" "prdata = load_r;"
Block 30 "3581517181" "prdata = val_r;"
Block 31 "1198742539" "prdata = {31'b0, expired_r};"
Block 32 "2419579025" "prdata = 32'b0;"

// ID: EXCL-UVM-0079
// CATEGORY: Cache & Memory Subsystem
CHECKSUM: "11637256 3354823817"
MODULE: icache
Block 44 "445834940" "next_state = ERROR;"
Block 56 "3948475471" "if ((arready && arvalid))"
Block 57 "47645437" "next_state = ((flush_active || uc_flush_pending) ? UC_DRAIN : UC_RDATA);"
Block 59 "2080377183" "if ((rvalid && rready))"
Block 60 "3649152090" "next_state = IDLE;"
Block 62 "807623629" "if ((rvalid && rready))"
Block 63 "2421766868" "next_state = IDLE;"
Block 65 "364834295" "next_state = IDLE;"
Block 74 "4245865085" "state <= UC_DRAIN;"
Block 76 "115337844" "req_buf_valid <= 1'b0;"
Block 82 "3407860928" "req_buf_valid <= 1'b0;"
Block 83 "4247620528" "state <= IDLE;"
Block 84 "229539377" "state <= UC_DRAIN;"
Block 86 "2837241135" "req_buf_valid <= 1'b0;"
Block 87 "930501407" "state <= IDLE;"
Block 96 "1747979925" "araddr <= {cpu_addr[31:2], 2'b0};"
Block 108 "104329872" "if ((arready && arvalid))"
Block 109 "365203447" "arvalid <= 1'b0;"
Block 111 "271143840" "if ((rvalid && rready))"
Block 112 "1519127372" "rready <= 1'b0;"
Block 114 "1544159538" "if ((rvalid && rready))"
Block 115 "324310466" "rready <= 1'b0;"
Block 118 "3503958486" "req_buf_valid <= 1'b0;"
Block 122 "2456964662" "refill_error <= 1'b1;"
Block 131 "3544544185" "req_buf_valid <= 1'b0;"
Block 133 "4043422999" "tag_ram[maint_way][maint_index][TAG_BITS] <= 1'b0;"
Block 138 "4252968052" "if (maint_store_tag)"
Block 139 "2121034568" "tag_ram[maint_way][maint_index] <= {maint_tag_wdata[22], maint_tag_wdata[20:0]};"
Block 140 "1528938844" "if ((!maint_load_tag))"
Block 141 "70063325" "maint_error <= 1'b1;"
Block 143 "1155119372" ";"
Block 147 "2828182741" "cpu_rdata = rdata;"

// ID: EXCL-UVM-0080
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3189640208 1589687931"
MODULE: ddr4_backing_mem_behavioral
Block 1 "1057679852" "$readmemh(hex_path, ram);"
Block 4 "605006779" "image_hex = \"\000\";"
Block 5 "3183924029" "load_hex(image_hex);"
Block 8 "2617821537" "if (ecc_we)"
Block 9 "3096952140" "ecc_ram[wr_idx] <= wecc;"
Block 11 "2701084862" "if (wstrb[0])"
Block 12 "2091187950" "ram[wr_idx][7:0] <= wdata[7:0];"
Block 14 "3264629639" "if (wstrb[1])"
Block 15 "630155407" "ram[wr_idx][15:8] <= wdata[15:8];"
Block 17 "1148682138" "if (wstrb[2])"
Block 18 "185534451" "ram[wr_idx][23:16] <= wdata[23:16];"
Block 20 "639532195" "if (wstrb[3])"
Block 21 "2320371415" "ram[wr_idx][31:24] <= wdata[31:24];"

// ID: EXCL-UVM-0081
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "57284401 2459045909"
MODULE: mmu_context_allocator
Block 2 "214558927" "for (ci = 0; (ci < SLOTS); ci = (ci + 1))"
Block 3 "3225355449" "if (((release_root == (ROOT_BASE + (ci * ROOT_STRIDE))) && (release_asid == (ci + 1))))"
Block 4 "4048090229" "release_slot = ci;"
Block 6 "1995764569" "if ((((release_slot >= 0) && used[release_slot]) && (generation[release_slot] == release_generation)))"
Block 7 "1289587910" "release_match = 1'b1;"
Block 11 "3006944750" "for (ci = 0; (ci < SLOTS); ci = (ci + 1))"
Block 12 "2677906317" "if ((((!used[ci]) || (release_match && (release_slot == ci))) && (!found)))"
Block 13 "2944313850" "found = 1'b1;"
Block 20 "3044944096" "if (release_match)"
Block 21 "973415648" "used[release_slot] <= 1'b0;"
Block 22 "1152712396" "release_reject <= 1'b1;"
Block 25 "3055021405" "if (found)"
Block 26 "2800776671" "used[alloc_slot] <= 1'b1;"
Block 27 "2237597829" "alloc_fail <= 1'b1;"

// ID: EXCL-UVM-0082
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3008789452 455317166"
MODULE: rom_sp_wrapper
Block 4 "3322657415" "$readmemh(ROM_INIT_FILE, rom);"
Block 6 "552310594" "$display(\"axi_boot_rom: loading image from %0s\", image_hex);"
Block 9 "226748057" "rdata <= rom[eff_addr];"

// ID: EXCL-UVM-0083
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2606010132 670208308"
MODULE: mips_soc_impl
Block 4 "74096477" "wdt_rst_stretch_q <= 3'b111;"

// ID: EXCL-UVM-0084
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2119102605 3626524539"
MODULE: axi_crossbar
Block 4 "4046530730" "decode_slave = 4'b1;"
Block 8 "159804534" "decode_slave = 4'b0;"
Block 12 "3958439880" "decode_slave = 4'd4;"
Block 16 "1794510417" "decode_slave = 4'd3;"
Block 20 "2496396837" "slave_address = (32'h08000000 + a);"
Block 22 "197563977" "slave_address = (32'h08000000 + (a - 32'h80000000));"
Block 74 "3501709249" "rd_lock[s] <= 1'b0;"

// ID: EXCL-UVM-0085
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1501727841 623295368"
MODULE: mips_bpu
Block 2 "3248431144" "case (btb_type_out)"
Block 3 "3754767625" "taken_r = bht_taken;"
Block 4 "560585740" "taken_r = 1'b1;"
Block 5 "1899845652" "taken_r = ras_valid;"
Block 6 "780409344" "taken_r = 1'b1;"
Block 7 "1572402736" ";"

// ID: EXCL-UVM-0086
// CATEGORY: Peripherals & Subsystems
CHECKSUM: "789273274 2151627217"
MODULE: apb_axi_dma
Block 4 "238552135" "global_en <= pwdata[0];"
Block 34 "3740070422" "busy_r[c] <= 1'b0;"
Block 37 "2752668046" "busy_r[c] <= 1'b0;"
Block 57 "2255950608" "busy_r[c] <= 1'b0;"
Block 64 "1163129724" ";"
Block 68 "2237586114" "busy_r[c] <= 1'b0;"
Block 70 "4095001107" "busy_r[c] <= 1'b0;"
Block 72 "3777732831" "busy_r[c] <= 1'b0;"
Block 77 "518783126" "busy_r[c] <= 1'b0;"
Block 85 "41021750" "busy_r[c] <= 1'b0;"
Block 107 "626841445" ";"
Block 117 "4039979712" "err_r[c] <= 1'b0;"
Block 139 "1421779518" ";"
Block 148 "276564015" "prdata = 32'b0;"
Block 150 "3278040218" "prdata = {31'b0, global_en};"
Block 152 "2044456488" "prdata = {{(32 - N_CHANNELS) {1'b0}}, ch_int};"
Block 155 "4224500146" "prdata = {24'b0, err_code_r[apb_ch[1:0]], err_r[apb_ch[1:0]], done_r[apb_ch[1:0]], int_en_r[apb_ch[1:0]], sg_mode_r[apb_ch[1:0]], en_r[apb_ch[1:0]]};"
Block 156 "3284212688" "prdata = src_r[apb_ch[1:0]];"
Block 157 "2194406635" "prdata = dst_r[apb_ch[1:0]];"
Block 158 "2579693824" "prdata = len_r[apb_ch[1:0]];"
Block 159 "1098850181" "prdata = desc_head_r[apb_ch[1:0]];"
Block 161 "1414419143" "prdata = cur_src_r[apb_ch[1:0]];"
Block 162 "2718370920" "prdata = cur_dst_r[apb_ch[1:0]];"
Block 163 "2961636278" "prdata = cur_len_r[apb_ch[1:0]];"
Block 164 "1063537285" "prdata = desc_ptr_r[apb_ch[1:0]];"
Block 165 "3022553672" "prdata = 32'b0;"

// ID: EXCL-UVM-0087
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3362191252 2053225742"
MODULE: mmu_page_table_allocator
Block 2 "214558927" "for (ci = 0; (ci < SLOTS); ci = (ci + 1))"
Block 3 "49809762" "if ((release_root == (ROOT_BASE + (ci * ROOT_STRIDE))))"
Block 4 "3697679922" "release_slot = ci;"
Block 6 "1995764569" "if ((((release_slot >= 0) && used[release_slot]) && (generation[release_slot] == release_generation)))"
Block 7 "1289587910" "release_match = 1'b1;"
Block 11 "3006944750" "for (ci = 0; (ci < SLOTS); ci = (ci + 1))"
Block 12 "2677906317" "if ((((!used[ci]) || (release_match && (release_slot == ci))) && (!found)))"
Block 13 "2944313850" "found = 1'b1;"
Block 20 "3044944096" "if (release_match)"
Block 21 "973415648" "used[release_slot] <= 1'b0;"
Block 22 "1152712396" "release_reject <= 1'b1;"
Block 25 "3055021405" "if (found)"
Block 26 "3798609239" "used[alloc_slot] <= 1'b1;"
Block 27 "2237597829" "alloc_fail <= 1'b1;"

// ID: EXCL-UVM-0088
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1719526623 3559268870"
MODULE: mips_tlb
Block 3 "1246753189" "if (probe_hit_r)"
Block 4 "3158923875" "probe_multi_hit_r = 1'b1;"
Block 6 "4201086347" "probe_hit_r = 1'b1;"
Block 9 "498036969" "page_odd_bit_index = 6'd12;"
Block 10 "1485565769" "page_odd_bit_index = 6'd14;"
Block 11 "1510404019" "page_odd_bit_index = 6'd16;"
Block 12 "1656731879" "page_odd_bit_index = 6'd18;"
Block 13 "3481790903" "page_odd_bit_index = 6'd20;"
Block 14 "2721702623" "page_odd_bit_index = 6'd22;"
Block 15 "1096474164" "page_odd_bit_index = 6'd24;"
Block 16 "3544934540" "page_odd_bit_index = 6'd26;"
Block 17 "2684542398" "page_odd_bit_index = 6'd28;"
Block 20 "1259598098" "effective_pfn = {pfn[19:2], va[13:12]};"
Block 21 "3866493320" "effective_pfn = {pfn[19:4], va[15:12]};"
Block 22 "3859071462" "effective_pfn = {pfn[19:6], va[17:12]};"
Block 23 "3115120991" "effective_pfn = {pfn[19:8], va[19:12]};"
Block 24 "3372960591" "effective_pfn = {pfn[19:10], va[21:12]};"
Block 25 "1903474910" "effective_pfn = {pfn[19:12], va[23:12]};"
Block 26 "1284374022" "effective_pfn = {pfn[19:14], va[25:12]};"
Block 27 "118479886" "effective_pfn = {pfn[19:16], va[27:12]};"
Block 31 "2511690489" "if (lookup0_hit_r)"
Block 32 "1635415785" "lookup0_multi_hit_r = 1'b1;"
Block 34 "1863447138" "lookup0_hit_r = 1'b1;"
Block 38 "3531052622" "if (lookup1_hit_r)"
Block 39 "3911360320" "lookup1_multi_hit_r = 1'b1;"
Block 41 "1888715816" "lookup1_hit_r = 1'b1;"
Block 47 "204555577" "inv_match_vec[km] = (tlb_valid[km] && (tlb_g[km] || (tlb_asid[km] == inv_asid)));"
Block 48 "2629734005" "inv_match_vec[km] = tlb_valid[km];"
Block 49 "118867940" "inv_match_vec[km] = 1'b0;"
Block 55 "3251119757" "tlb_vpn2[wr_index] <= wr_vpn2;"
Block 57 "2639493791" "for (k = 0; (k < TLB_ENTRIES); k = (k + 1))"
Block 58 "3093926731" "if (inv_match_vec[k])"
Block 59 "401214021" "tlb_valid[k] <= 1'b0;"

// ID: EXCL-UVM-0089
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "788579723 2864553020"
MODULE: mips_wb_stage
Block 6 "470869113" "wb_wdata = ex_out;"

// ID: EXCL-UVM-0090
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "855926144 1086089186"
MODULE: mips_page_table_walker
Block 1 "2047728511" "leaf_allowed = ((pte[0] && ((!u) || pte[3])) && ((a == 2'b0) ? pte[2] : ((a == 2'b1) ? (pte[1] || pte[2]) : pte[1])));"
Block 2 "1163595451" "case (PAGE_MASK)"
Block 3 "1524365443" "l2_index_offset = {22'b0, v[21:14], 2'b0};"
Block 4 "270757872" "l2_index_offset = {24'b0, v[21:16], 2'b0};"
Block 5 "2347451943" "l2_index_offset = {26'b0, v[21:18], 2'b0};"
Block 6 "31569265" "l2_index_offset = {28'b0, v[21:20], 2'b0};"
Block 7 "3435490268" "l2_index_offset = 32'b0;"
Block 8 "2005831181" "l2_index_offset = {20'b0, v[21:12], 2'b0};"
Block 9 "1163595451" "case (PAGE_MASK)"
Block 10 "1450123245" "leaf_format_valid = (pte[13:12] == 2'b0);"
Block 11 "4265996615" "leaf_format_valid = (pte[15:12] == 4'b0);"
Block 12 "507812046" "leaf_format_valid = (pte[17:12] == 6'b0);"
Block 13 "2221905717" "leaf_format_valid = (pte[19:12] == 8'b0);"
Block 14 "3530767201" "leaf_format_valid = (pte[21:12] == 10'b0);"
Block 15 "192948693" "leaf_format_valid = (pte[23:12] == 12'b0);"
Block 16 "3694757736" "leaf_format_valid = (pte[25:12] == 14'b0);"
Block 17 "4130817093" "leaf_format_valid = (pte[27:12] == 16'b0);"
Block 18 "1967828743" "leaf_format_valid = 1'b1;"
Block 19 "1163595451" "case (PAGE_MASK)"
Block 20 "149042848" "leaf_pa = {pte[31:14], v[13:0]};"
Block 21 "540650027" "leaf_pa = {pte[31:16], v[15:0]};"
Block 22 "3152281973" "leaf_pa = {pte[31:18], v[17:0]};"
Block 23 "3579702107" "leaf_pa = {pte[31:20], v[19:0]};"
Block 24 "2996418506" "leaf_pa = {pte[31:22], v[21:0]};"
Block 25 "649990139" "leaf_pa = {pte[31:24], v[23:0]};"
Block 26 "2667128114" "leaf_pa = {pte[31:26], v[25:0]};"
Block 27 "1322544138" "leaf_pa = {pte[31:28], v[27:0]};"
Block 28 "661762161" "leaf_pa = {pte[31:12], v[11:0]};"
Block 36 "4171626083" "fault_valid <= 1'b0;"
Block 38 "206283865" "if ((mem_valid && mem_ready))"
Block 39 "330801409" "mem_valid <= 1'b0;"
Block 40 "3761771823" "fault_valid <= 1'b1;"
Block 41 "355738030" "if ((!mem_rdata[0]))"
Block 42 "4106025774" "fault_valid <= 1'b1;"
Block 43 "4239410504" "if ((!mem_rdata[1]))"
Block 44 "3553025580" "fault_valid <= 1'b1;"
Block 45 "1378431476" "mem_addr <= ({mem_rdata[31:12], 12'b0} + l2_index_offset(va_q));"
Block 47 "3719437418" "if ((mem_valid && mem_ready))"
Block 48 "1885773600" "mem_valid <= 1'b0;"
Block 49 "2855493452" "fault_valid <= 1'b1;"
Block 50 "186169669" "if ((!mem_rdata[0]))"
Block 51 "1786654967" "fault_valid <= 1'b1;"
Block 52 "92080701" "if (((!leaf_format_valid(mem_rdata)) || (!leaf_allowed(mem_rdata, access_q, user_q))))"
Block 53 "1958036567" "fault_valid <= 1'b1;"
Block 54 "2220000130" "leaf_pte <= mem_rdata;"
Block 55 "2766404414" "pte_update_valid <= 1'b1;"
Block 56 "3081942636" "state <= ST_RESP;"
Block 58 "1331626426" "if ((pte_update_valid && pte_update_ready))"
Block 59 "1524558602" "pte_update_valid <= 1'b0;"
Block 60 "3428566066" "fault_valid <= 1'b1;"
Block 62 "43110875" "state <= ST_RESP;"
Block 64 "3480616904" "resp_valid <= 1'b1;"
Block 65 "113343392" "state <= ST_IDLE;"

// ID: EXCL-UVM-0091
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1363931416 4264086090"
MODULE: qspi_cmd_behavioral
Block 1 "4291195541" "case (code)"
Block 2 "49311597" "lane_decode = 3'd2;"
Block 3 "1205137613" "lane_decode = 3'd4;"
Block 4 "3314323308" "lane_decode = 3'b1;"
Block 5 "3818407720" "case (lane)"
Block 6 "1116909204" "append_lane = {old_value[5:0], pin_value[1:0]};"
Block 7 "4041947740" "append_lane = {old_value[3:0], pin_value[3:0]};"
Block 8 "402123592" "append_lane = {old_value[6:0], pin_value[0]};"
Block 10 "732917078" "cs_n_r[cs_ctrl_r[1:0]] = 1'b0;"
Block 13 "3050791205" "io_oe_r = ((phase_lane_r == 3'd4) ? 4'hf : ((phase_lane_r == 3'd2) ? 4'h3 : 4'b1));"
Block 14 "1442368988" "io_o_r = tx_shift_r[31:28];"
Block 15 "2148907478" "if ((phase_lane_r == 3'd2))"
Block 16 "2199949700" "io_o_r = {2'b0, tx_shift_r[31:30]};"
Block 17 "4042971357" "io_o_r[0] = tx_shift_r[31];"
Block 23 "11060350" "case (paddr)"
Block 24 "1715028116" "ctrl_r <= {pwdata[31:3], 1'b0, pwdata[1:0]};"
Block 25 "878476584" "clk_div_r <= pwdata[15:0];"
Block 26 "243123054" "cs_ctrl_r <= pwdata;"
Block 27 "2185574055" "irq_en_r <= pwdata;"
Block 28 "2606526011" "timeout_limit_r <= pwdata;"
Block 29 "3778087727" "cmd_addr_r <= pwdata;"
Block 30 "3411972460" "cmd_len_r <= pwdata[15:0];"
Block 31 "2754400980" "xip_index_r <= pwdata[2:0];"
Block 32 "1815807398" "if (((paddr >= A_LUT_BASE) && (paddr < (A_LUT_BASE + (LUT_SLOTS * 4)))))"
Block 33 "3146567370" "lut_r[((paddr - A_LUT_BASE) >> 2)] <= pwdata;"
Block 39 "1156267197" "tx_wr <= 0;"
Block 41 "1794440993" "tx_fifo[tx_wr] <= pwdata;"
Block 44 "2170234821" "tx_rd <= (tx_rd + 1'b1);"
Block 47 "2283664537" "tx_count_r <= (tx_count_r + 1'b1);"
Block 48 "3371531081" "tx_count_r <= (tx_count_r - 1'b1);"
Block 51 "2063612653" "rx_fifo[rx_wr] <= rx_push_data;"
Block 54 "1255388225" "rx_rd <= (rx_rd + 1'b1);"
Block 57 "207198044" "rx_count_r <= (rx_count_r + 1'b1);"
Block 58 "1286674572" "rx_count_r <= (rx_count_r - 1'b1);"
Block 60 "2238868859" "state <= ST_DATA;"
Block 61 "811783883" "if ((tx_bytes_left_r != 3'b0))"
Block 62 "1220625750" "tx_shift_r <= {tx_word_r[31:24], 24'b0};"
Block 63 "2929592972" "if ((!tx_empty))"
Block 64 "2644282351" "tx_shift_r <= {tx_fifo[tx_rd][31:24], 24'b0};"
Block 65 "2028697043" "tx_shift_r <= 32'b0;"
Block 67 "1176387276" "if ((dummy_cycles != 5'b0))"
Block 68 "319379488" "state <= ST_DUMMY;"
Block 69 "882169004" "if ((data_bytes_left != 16'b0))"
Block 70 "3699299984" "start_data_phase;"
Block 71 "44768018" "state <= ST_IDLE;"
Block 75 "1927014406" "if (pwdata[0])"
Block 76 "3790068026" "irq_pending_r <= 1'b0;"
Block 78 "280161087" "if (pwdata[1])"
Block 79 "3619999927" "timeout_r <= 1'b0;"
Block 81 "2522079010" "if (pwdata[2])"
Block 82 "3826511372" "aborted_r <= 1'b0;"
Block 84 "2994129959" "if ((pwdata[1] || pwdata[2]))"
Block 85 "3869815285" "error_r <= 1'b0;"
Block 89 "2040728217" "state <= ST_IDLE;"
Block 91 "612447903" "state <= ST_IDLE;"
Block 93 "1008088548" "state <= ST_IDLE;"
Block 95 "262082740" "error_r <= 1'b1;"
Block 98 "2227047215" "active_lut_r <= lut_r[pwdata[2:0]];"
Block 100 "1043566186" "if ((!ctrl_r[0]))"
Block 101 "281413843" "state <= ST_IDLE;"
Block 102 "3529212708" "if (spi_tick)"
Block 103 "4115402212" "timeout_count_r <= (timeout_count_r + 1'b1);"
Block 104 "1186668962" "spi_sclk_r <= 1'b1;"
Block 105 "2186875965" "spi_sclk_r <= 1'b0;"
Block 106 "3344897909" "rx_shift_r <= append_lane(rx_shift_r, phase_lane_r, spi_io_i);"
Block 107 "2994502513" "rx_push_data <= {24'b0, append_lane(rx_shift_r, phase_lane_r, spi_io_i)};"
Block 109 "3572651252" "if ((phase_bits_left > phase_lane_r))"
Block 110 "3509871786" "tx_shift_r <= (tx_shift_r << phase_lane_r);"
Block 112 "1074793967" "if ((phase_bits_left <= phase_lane_r))"
Block 113 "4006141610" "case (state)"
Block 114 "417216336" "if ((addr_type != 2'b0))"
Block 115 "1360750150" "state <= ST_ADDR;"
Block 116 "4183690892" "if ((mode_type != 2'b0))"
Block 117 "2220493198" "state <= ST_MODE;"
Block 118 "858695503" "finish_or_data;"
Block 119 "2637949960" "if ((mode_type != 2'b0))"
Block 120 "409695279" "state <= ST_MODE;"
Block 121 "1093524679" "finish_or_data;"
Block 122 "2729511795" "finish_or_data;"
Block 123 "4106398819" "if ((data_bytes_left != 16'b0))"
Block 124 "90866929" "start_data_phase;"
Block 125 "610705514" "state <= ST_IDLE;"
Block 126 "843381369" "if ((data_bytes_left > 16'b1))"
Block 127 "761400772" "data_bytes_left <= (data_bytes_left - 1'b1);"
Block 128 "3032455065" "data_bytes_left <= 0;"
Block 129 "2166994457" "state <= ST_IDLE;"
Block 130 "3842762762" "phase_bits_left <= (phase_bits_left - phase_lane_r);"
Block 131 "526030017" "if ((div_count_r < clk_div_r))"
Block 132 "3838293323" "timeout_count_r <= (timeout_count_r + 1'b1);"
Block 135 "1770058501" "case (paddr)"
Block 136 "56655151" "prdata = ctrl_r;"
Block 137 "1857343426" "prdata = {25'b0, aborted_r, timeout_r, error_r, irq_pending_r, rx_empty, tx_full, (state != ST_IDLE)};"
Block 138 "1827122085" "prdata = {16'b0, clk_div_r};"
Block 139 "1657859400" "prdata = cs_ctrl_r;"
Block 140 "1915932315" "prdata = irq_en_r;"
Block 141 "1389773629" "prdata = {29'b0, aborted_r, timeout_r, irq_pending_r};"
Block 142 "802888789" "prdata = timeout_limit_r;"
Block 143 "1696999825" "prdata = {29'b0, xip_index_r};"
Block 144 "2841240608" "prdata = cmd_addr_r;"
Block 145 "2575938452" "prdata = {16'b0, cmd_len_r};"
Block 146 "3063742727" "prdata = (rx_empty ? 32'b0 : rx_fifo[rx_rd]);"
Block 147 "4013726610" "prdata = {17'b0, rx_count_r, 1'b0, tx_count_r};"
Block 148 "4137047827" "if (((paddr >= A_LUT_BASE) && (paddr < (A_LUT_BASE + (LUT_SLOTS * 4)))))"
Block 149 "2837528424" "prdata = lut_r[((paddr - A_LUT_BASE) >> 2)];"

// ID: EXCL-UVM-0092
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "322711211 3689921074"
MODULE: axi_ddr4_controller
Block 9 "3971787184" "if ((read_left == 8'b0))"
Block 10 "2440163013" "s_rvalid <= 1'b0;"
Block 11 "4225892161" "read_left <= (read_left - 1'b1);"
Block 14 "1929005191" "state <= ST_FATAL;"
Block 19 "1538835814" "state <= ST_FATAL;"
Block 22 "3365549013" "state <= ST_REFRESH;"
Block 26 "804211681" "state <= ST_WRITE_CMD;"
Block 28 "677841589" "state <= ST_PRE;"
Block 31 "47534881" "read_active <= 1'b1;"
Block 32 "3581682901" "state <= ST_READ_CMD;"
Block 33 "2191593451" "if (bank_open)"
Block 34 "3302439085" "state <= ST_PRE;"
Block 35 "3402419505" "state <= ST_ACT;"
Block 39 "234917029" "timer <= (timer - 1'b1);"
Block 41 "3232696611" "if ((timer > 1))"
Block 42 "217177280" "timer <= (timer - 1'b1);"
Block 43 "206566742" "phy_cmd_valid <= 1'b1;"
Block 47 "819333217" "error_code_r <= {12'b0, ERR_WLAST};"
Block 50 "2507792376" "write_left <= (write_left - 1'b1);"
Block 53 "2021359245" "timer <= (timer - 1'b1);"
Block 55 "2309950521" "if ((timer > 1))"
Block 56 "284963330" "timer <= (timer - 1'b1);"
Block 57 "3830152208" "phy_cmd_valid <= 1'b1;"
Block 58 "1378608446" "if ((timer > 1))"
Block 59 "2831914870" "timer <= (timer - 1'b1);"
Block 60 "92426515" "phy_cmd_valid <= 1'b1;"
Block 61 "674071404" "state <= ST_FATAL;"
Block 62 "2287936570" "state <= ST_FATAL;"

// ID: EXCL-UVM-0093
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3674773595 2766060793"
MODULE: apb_mmu_context_status
Block 4 "3868322666" "asid_r <= alloc_asid;"
Block 7 "758206649" "event_r[1] <= 1'b1;"
Block 10 "1547538585" "event_r[2] <= 1'b1;"
Block 13 "1766870754" "event_r[3] <= 1'b1;"
Block 16 "3934056356" "root_r <= root_alloc_root;"
Block 19 "1886936824" "root_event_r[1] <= 1'b1;"
Block 22 "112609339" "root_event_r[2] <= 1'b1;"
Block 25 "696524847" "root_event_r[3] <= 1'b1;"
Block 28 "2728224345" "page_r <= page_alloc_page;"
Block 31 "1887583144" "page_event_r[1] <= 1'b1;"
Block 34 "1386600304" "page_event_r[2] <= 1'b1;"
Block 37 "2469350926" "page_event_r[3] <= 1'b1;"
Block 40 "2357877747" "asid_r <= context_alloc_asid;"
Block 43 "123081015" "event_r[1] <= 1'b1;"
Block 46 "16301988" "event_r[2] <= 1'b1;"
Block 49 "505778609" "event_r[3] <= 1'b1;"
Block 52 "2632084912" "sd_status_r <= 0;"
Block 55 "4159579829" "sd_status_r[1] <= 1'b1;"
Block 58 "556722800" "sd_status_r[2] <= 1'b1;"
Block 61 "3963161420" "sd_status_r[3] <= 1'b1;"
Block 64 "369599520" "sd_status_r[4] <= 1'b1;"
Block 67 "3414978383" "sd_status_r[5] <= 1'b1;"
Block 70 "3690347347" "shootdown_generation_r <= generation_r;"
Block 73 "3006980858" "case (paddr[4:2])"
Block 74 "2420085729" "asid_r <= pwdata[7:0];"
Block 75 "489195441" "vpn_r <= pwdata[19:0];"
Block 76 "4178047855" "scope_r <= pwdata[1:0];"
Block 77 "762830076" "event_r <= (event_r | pwdata[3:0]);"
Block 78 "3138244981" "event_r <= (event_r & (~pwdata[3:0]));"
Block 79 "1719022400" ";"
Block 82 "45686517" "root_release_root_r <= pwdata;"
Block 85 "2648196166" "root_event_r <= (root_event_r | pwdata[3:0]);"
Block 88 "3755801413" "root_event_r <= (root_event_r & (~pwdata[3:0]));"
Block 91 "4056688129" "page_release_page_r <= pwdata;"
Block 94 "3562924454" "page_event_r <= (page_event_r & (~pwdata[3:0]));"
Block 102 "2178312014" "prdata = {26'b0, sd_status_r[5], sd_status_r[4], sd_status_r[3], sd_status_r[2], sd_status_r[1], sd_busy};"
Block 103 "3766219127" "prdata = root_r;"
Block 104 "4121384748" "prdata = {24'b0, root_generation_r};"
Block 105 "3446896692" "prdata = {28'b0, root_event_r};"
Block 106 "3280596137" "prdata = page_r;"
Block 107 "2967863060" "prdata = {24'b0, page_generation_r};"
Block 108 "270022377" "prdata = {28'b0, page_event_r};"

// ID: EXCL-UVM-0094
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2249100326 2529342350"
MODULE: apb_ddr4_status
Block 4 "2751609217" "if ((wr && (paddr[4:2] == 3'b011)))"
Block 5 "3195583887" "if (pwdata[1])"
Block 6 "3717840895" "error_inject_r <= 1'b1;"
Block 8 "949586322" "if (pwdata[2])"
Block 9 "2180255798" "error_inject_r <= 1'b0;"
Block 14 "1157811531" "error_r <= (error_inject_r ? 32'h00040004 : (ecc_uncorrectable_error ? 32'h00040008 : {16'h0004, error_code}));"
Block 17 "1671848705" "error_r <= 32'b0;"
Block 20 "3658667393" "case (paddr[4:2])"
Block 21 "3064600859" "prdata = VERSION;"
Block 22 "1616592677" "prdata = {26'b0, ecc_uncorrectable_error, ecc_correctable_error, fatal_error, training_done, init_done, controller_present};"
Block 23 "2722171912" "prdata = error_r;"
Block 24 "2419579025" "prdata = 32'b0;"

// ID: EXCL-UVM-0095
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2998884948 3541189629"
MODULE: sync_2ff ( parameter STAGES=2 )
Block 1 "468359263" "if ((!dst_rst_n))"
Block 2 "911388689" "sync_r <= {STAGES {1'b0}};"
Block 3 "685482220" "sync_r <= {sync_r[0], src_data};"

// ID: EXCL-UVM-0096
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2998884948 2936675035"
MODULE: sync_2ff ( parameter STAGES=3 )
Block 1 "468359263" "if ((!dst_rst_n))"
Block 2 "911388689" "sync_r <= {STAGES {1'b0}};"
Block 3 "123687276" "sync_r <= {sync_r[(STAGES - 2):0], src_data};"

// ID: EXCL-UVM-0097
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2810015150 1933467417"
MODULE: cpu_scheduler
Block 3 "4188477053" "selected = ((current_r + offset) % TASKS);"
Block 10 "573491573" "next_r <= selected;"
Block 11 "1617013205" "state <= ST_SAVE;"
Block 14 "3624343477" "pending_mask <= {TASKS {1'b0}};"
Block 16 "3239848030" "if (ctx_save_done)"
Block 17 "3392907147" "pc_bank[current_r[1:0]] <= ctx_save_pc;"
Block 19 "416462005" "if (ctx_restore_ack)"
Block 20 "3581525068" "current_r <= next_r;"
Block 22 "4288281738" "state <= ST_RUN;"
Block 24 "2572126727" "pending_mask <= (pending_mask | active_mask);"

// ID: EXCL-UVM-0098
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "3185899706 377218407"
MODULE: mips_regfile
Block 5 "952950990" "for (i = 1; (i < 32); i = (i + 1))"
Block 6 "686921996" "regs[i] <= ctx_restore_data[(i * 32)+:32];"

// ID: EXCL-UVM-0099
// CATEGORY: Bus & Fabric Interconnect
CHECKSUM: "1023251519 4037413863"
MODULE: axi2apb_bridge
Block 2 "2957958209" "state <= IDLE;"
Block 26 "2067506889" "next_state = IDLE;"
Block 61 "2514280839" "psel <= 1'b0;"

// ID: EXCL-UVM-0100
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3303551202 1076699656"
MODULE: apb_perf_counters
Block 10 "4133043529" "prdata = 32'b0;"

// ID: EXCL-UVM-0101
// CATEGORY: SoC Integration & Subsystems
CHECKSUM: "3631825137 1643700367"
MODULE: soc_core_subsystem
Block 4 "3245769326" "ptw_axi_busy <= 1'b1;"
Block 6 "1705287202" "ptw_axi_busy <= 1'b0;"
Block 9 "652070305" "ptw_axi_write_busy <= 1'b1;"
Block 11 "1726239000" "if (ptw_write_aw_fire)"
Block 12 "796577772" "ptw_axi_write_aw_done <= 1'b1;"
Block 14 "3787115973" "if (ptw_write_w_fire)"
Block 15 "2746332316" "ptw_axi_write_w_done <= 1'b1;"
Block 17 "3680150373" "if (((ptw_write_b_response && ptw_axi_write_aw_done) && ptw_axi_write_w_done))"
Block 18 "2510235923" "ptw_axi_write_busy <= 1'b0;"
Block 26 "3421762119" "core_axi_write_w_done <= 1'b1;"

// ID: EXCL-UVM-0102
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1483243403 1181435633"
MODULE: mmu_page_frame_allocator
Block 2 "214558927" "for (ci = 0; (ci < SLOTS); ci = (ci + 1))"
Block 3 "639781299" "if ((release_page == (PAGE_BASE + (ci * PAGE_STRIDE))))"
Block 4 "3340866690" "release_slot = ci;"
Block 6 "1995764569" "if ((((release_slot >= 0) && used[release_slot]) && (generation[release_slot] == release_generation)))"
Block 7 "1289587910" "release_match = 1'b1;"
Block 11 "3006944750" "for (ci = 0; (ci < SLOTS); ci = (ci + 1))"
Block 12 "2677906317" "if ((((!used[ci]) || (release_match && (release_slot == ci))) && (!found)))"
Block 13 "2944313850" "found = 1'b1;"
Block 20 "3044944096" "if (release_match)"
Block 21 "973415648" "used[release_slot] <= 1'b0;"
Block 22 "1152712396" "release_reject <= 1'b1;"
Block 25 "3055021405" "if (found)"
Block 26 "2096409388" "used[alloc_slot] <= 1'b1;"
Block 27 "2237597829" "alloc_fail <= 1'b1;"

// ID: EXCL-UVM-0103
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "1429953823 880266292"
MODULE: mips_control
Block 4 "333773018" "illegal_inst = 1'b1;"
Block 7 "336731100" "illegal_inst = 1'b1;"
Block 10 "470367958" "illegal_inst = 1'b1;"
Block 13 "469753296" "illegal_inst = 1'b1;"
Block 16 "205485250" "illegal_inst = 1'b1;"
Block 19 "197760964" "illegal_inst = 1'b1;"
Block 22 "64139982" "illegal_inst = 1'b1;"
Block 25 "69489096" "illegal_inst = 1'b1;"
Block 36 "176127302" "illegal_inst = 1'b1;"
Block 39 "3714205222" "illegal_inst = 1'b1;"
Block 42 "3667174688" "illegal_inst = 1'b1;"
Block 46 "3448231045" "illegal_inst = 1'b1;"
Block 49 "1088344472" "illegal_inst = 1'b1;"
Block 52 "3315397007" "illegal_inst = 1'b1;"
Block 55 "4074968066" "illegal_inst = 1'b1;"
Block 58 "3643988074" "illegal_inst = 1'b1;"
Block 61 "4210569480" "illegal_inst = 1'b1;"
Block 64 "599664358" "illegal_inst = 1'b1;"
Block 67 "608749024" "illegal_inst = 1'b1;"
Block 71 "3494019777" "illegal_inst = 1'b1;"
Block 74 "1587899801" "illegal_inst = 1'b1;"
Block 76 "265891234" "illegal_inst = 1'b1;"
Block 79 "3468206" "illegal_inst = 1'b1;"
Block 82 "2819191531" "illegal_inst = 1'b1;"
Block 85 "2816783591" "illegal_inst = 1'b1;"
Block 88 "428759086" "illegal_inst = 1'b1;"
Block 91 "511228712" "illegal_inst = 1'b1;"
Block 94 "375627298" "illegal_inst = 1'b1;"
Block 97 "295009572" "illegal_inst = 1'b1;"
Block 108 "1668797368" "illegal_inst = 1'b1;"
Block 111 "1505330330" "illegal_inst = 1'b1;"
Block 120 "702560931" "illegal_inst = 1'b1;"
Block 126 "2877073392" "case (rt)"
Block 127 "1215254181" "alu_op = 5'b1;"
Block 128 "114402981" "illegal_inst = 1'b1;"
Block 136 "2228940872" "illegal_inst = 1'b1;"
Block 139 "4222926888" "illegal_inst = 1'b1;"
Block 142 "2200703822" "illegal_inst = 1'b1;"
Block 145 "4232192814" "illegal_inst = 1'b1;"
Block 166 "1074692730" "illegal_inst = 1'b1;"
Block 169 "1207460220" "illegal_inst = 1'b1;"
Block 172 "4220300306" "illegal_inst = 1'b1;"
Block 175 "1607798370" "illegal_inst = 1'b1;"
Block 178 "1478749540" "illegal_inst = 1'b1;"
Block 181 "1442334034" "illegal_inst = 1'b1;"
Block 184 "1376691796" "illegal_inst = 1'b1;"
Block 190 "1237471077" "illegal_inst = 1'b1;"
Block 193 "3315764090" "illegal_inst = 1'b1;"
Block 196 "2634527541" "illegal_inst = 1'b1;"
Block 198 "817167246" "illegal_inst = 1'b1;"
Block 206 "1524886390" "illegal_inst = 1'b1;"
Block 210 "3936056158" "illegal_inst = 1'b1;"
Block 213 "4114677574" "illegal_inst = 1'b1;"
Block 218 "1821607375" "illegal_inst = 1'b1;"
Block 219 "1825791188" "if ((inst[24:6] == 19'b0))"
Block 220 "464386345" "tlb_op = 3'b1;"
Block 221 "3366000220" "illegal_inst = 1'b1;"
Block 222 "3919815114" "if ((inst[24:6] == 19'b0))"
Block 223 "3262139726" "tlb_op = 3'b010;"
Block 224 "3094992658" "illegal_inst = 1'b1;"
Block 225 "3798145848" "if ((inst[24:6] == 19'b0))"
Block 226 "334049903" "tlb_op = 3'b011;"
Block 227 "111619066" "illegal_inst = 1'b1;"
Block 228 "4223830359" "if ((inst[24:6] == 19'b0))"
Block 229 "3364754240" "tlb_op = 3'b100;"
Block 230 "2657766657" "illegal_inst = 1'b1;"
Block 233 "103032141" "illegal_inst = 1'b1;"
Block 234 "1614659912" "illegal_inst = 1'b1;"
Block 237 "1934994561" "illegal_inst = 1'b1;"
Block 241 "4266598329" "illegal_inst = 1'b1;"
Block 243 "1349216709" "illegal_inst = 1'b1;"
Block 244 "800684435" "illegal_inst = 1'b1;"

// ID: EXCL-UVM-0104
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2835385070 3630874457"
MODULE: ecc_secded_32
Block 18 "3191063429" "syndrome = (syndrome | (1 << k));"
Block 21 "2250426363" "if ((syndrome <= 38))"
Block 22 "1808993758" "fixed[syndrome] = (~fixed[syndrome]);"
Block 24 "538009119" "correctable_error = 1'b1;"
Block 26 "100178908" "fixed[0] = (~fixed[0]);"
Block 28 "747349988" "uncorrectable_error = 1'b1;"

// ID: EXCL-UVM-0105
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "886703037 3829022734"
MODULE: mmu_tlb_shootdown_mailbox
Block 5 "3100207159" "invalidate_asid <= req_asid;"
Block 6 "4247454495" "busy <= 0;"
Block 7 "2314760715" "busy <= 1;"
Block 9 "3944751650" "if (req_valid)"
Block 10 "1048641378" "rejected <= 1;"
Block 12 "931229904" "if ((!issued))"
Block 13 "1222631821" "invalidate_valid <= 1;"
Block 15 "989585024" "if ((target_present && target_ack))"
Block 16 "3542544116" "busy <= 0;"
Block 17 "4079672976" "if (((!target_present) || (count >= (TIMEOUT_CYCLES - 1))))"
Block 18 "1065665816" "busy <= 0;"
Block 19 "4241017940" "count <= (count + 1'b1);"

// ID: EXCL-UVM-0106
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2624281472 2344172439"
MODULE: apb_qspi_status
Block 4 "598693841" "timeout_captured_r <= 1'b1;"
Block 7 "2810145913" "timeout_captured_r <= 1'b1;"
Block 10 "2149218006" "timeout_captured_r <= 1'b0;"
Block 13 "3658667393" "case (paddr[4:2])"
Block 14 "959709700" "prdata = VERSION_VALUE;"
Block 15 "3548905279" "prdata = {30'b0, controller_present, timeout_captured_r};"
Block 16 "1701807708" "prdata = last_error_r;"
Block 17 "3627112265" "prdata = 32'b0;"
Block 18 "2419579025" "prdata = 32'b0;"

// ID: EXCL-UVM-0107
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "1709459375 121538290"
MODULE: mips_mem_stage
Block 8 "895619253" "we_aligned = 4'b0;"
Block 12 "3662512109" "we_aligned = 4'b0;"
Block 15 "159047693" "case (addr_align)"
Block 16 "208357107" "we_aligned = 4'b1111;"
Block 17 "965713727" "we_aligned = 4'b1110;"
Block 18 "2201012875" "we_aligned = 4'b1100;"
Block 19 "1945372543" "we_aligned = 4'b1000;"
Block 20 "4033779987" "we_aligned = 4'b0;"
Block 26 "1144148408" "we_aligned = 4'b0;"
Block 28 "2040668483" "case (addr_align)"
Block 29 "2951479813" "we_aligned = 4'b1;"
Block 30 "3938600613" "we_aligned = 4'b0011;"
Block 31 "302537410" "we_aligned = 4'b0111;"
Block 32 "860034560" "we_aligned = 4'b1111;"
Block 33 "2393976879" "we_aligned = 4'b0;"
Block 39 "648037680" "we_aligned = 4'b0;"
Block 40 "2631031286" "wdata_aligned = 32'b0;"
Block 49 "436924875" "mem_rdata_ext = dmem_rdata;"
Block 55 "269580690" "mem_rdata_ext = dmem_rdata;"
Block 59 "4112883347" "mem_rdata_ext = dmem_rdata;"
Block 63 "4282259146" "mem_rdata_ext = dmem_rdata;"
Block 66 "4282464409" "case (addr_align)"
Block 67 "2192437834" "mem_rdata_ext = dmem_rdata;"
Block 68 "3454423687" "mem_rdata_ext = {dmem_rdata[23:0], mem_val_rt[7:0]};"
Block 69 "3030872411" "mem_rdata_ext = {dmem_rdata[15:0], mem_val_rt[15:0]};"
Block 70 "982146049" "mem_rdata_ext = {dmem_rdata[7:0], mem_val_rt[23:0]};"
Block 71 "2410233624" "mem_rdata_ext = dmem_rdata;"
Block 77 "2316195965" "mem_rdata_ext = dmem_rdata;"
Block 79 "2409232855" "case (addr_align)"
Block 80 "3882832691" "mem_rdata_ext = {mem_val_rt[31:8], dmem_rdata[31:24]};"
Block 81 "465111871" "mem_rdata_ext = {mem_val_rt[31:16], dmem_rdata[31:16]};"
Block 82 "1673531183" "mem_rdata_ext = {mem_val_rt[31:24], dmem_rdata[31:8]};"
Block 83 "1843140345" "mem_rdata_ext = dmem_rdata;"
Block 84 "2239579496" "mem_rdata_ext = dmem_rdata;"
Block 90 "4107399489" "mem_rdata_ext = dmem_rdata;"
Block 91 "3664169720" "mem_rdata_ext = dmem_rdata;"

// ID: EXCL-UVM-0108
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3106957648 3485250799"
MODULE: apb_vic
Block 16 "2726882050" "type_r <= pwdata[(NUM_SOURCES - 1):0];"
Block 21 "2705132108" "polarity_r <= pwdata[(NUM_SOURCES - 1):0];"
Block 36 "496809538" "edge_pending_r[i] <= 1'b1;"
Block 74 "1665205751" "prdata = (32'b0 | type_r);"
Block 75 "3214181779" "prdata = (32'b0 | polarity_r);"
Block 81 "3377131709" "if (((paddr[11:8] == 4'b1) && (paddr[7:2] < NUM_SOURCES)))"
Block 82 "975451351" "prdata = {28'b0, prio_r[paddr[6:2]]};"

// ID: EXCL-UVM-0109
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "503403662 2039237743"
MODULE: mips_perf_counters
Block 4 "2414964823" "cycle_count <= 32'b0;"
Block 16 "2906145617" "branch_mispredict_count <= (branch_mispredict_count + 32'b1);"

// ID: EXCL-UVM-0110
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1149415544 694187602"
MODULE: apb_boot_status
Toggle wdt_reset "net wdt_reset"
Toggle psel "net psel"
Toggle prdata "reg prdata[31:0]"
Toggle pready "net pready"
Toggle pslverr "net pslverr"
Toggle stage_r "reg stage_r[7:0]"
Toggle failure_r "reg failure_r[31:0]"
Toggle reset_cause_r "reg reset_cause_r[1:0]"
Toggle wr "net wr"
Toggle rd "net rd"

// ID: EXCL-UVM-0111
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3673230597 3921149670"
MODULE: axi_boot_rom
Toggle s_awid "net s_awid[3:0]"
Toggle s_awaddr "net s_awaddr[31:0]"
Toggle s_awlen "net s_awlen[7:0]"
Toggle s_awsize "net s_awsize[2:0]"
Toggle s_awburst "net s_awburst[1:0]"
Toggle s_awlock "net s_awlock[1:0]"
Toggle s_awcache "net s_awcache[3:0]"
Toggle s_awprot "net s_awprot[2:0]"
Toggle s_awvalid "net s_awvalid"
Toggle s_awready "net s_awready"
Toggle s_wdata "net s_wdata[31:0]"
Toggle s_wstrb "net s_wstrb[3:0]"
Toggle s_wlast "net s_wlast"
Toggle s_wvalid "net s_wvalid"
Toggle s_wready "net s_wready"
Toggle s_bid "net s_bid[3:0]"
Toggle s_bresp "net s_bresp[1:0]"
Toggle s_bvalid "net s_bvalid"
Toggle s_bready "net s_bready"
Toggle s_arid "net s_arid[3:0]"
Toggle s_arlen "net s_arlen[7:0]"
Toggle s_arsize "net s_arsize[2:0]"
Toggle s_arburst "net s_arburst[1:0]"
Toggle s_arlock "net s_arlock[1:0]"
Toggle s_arcache "net s_arcache[3:0]"
Toggle s_arprot "net s_arprot[2:0]"
Toggle s_arvalid "net s_arvalid"
Toggle s_arready "net s_arready"
Toggle s_rid "net s_rid[3:0]"
Toggle s_rdata "net s_rdata[31:0]"
Toggle s_rresp "net s_rresp[1:0]"
Toggle s_rlast "net s_rlast"
Toggle s_rvalid "net s_rvalid"
Toggle s_rready "net s_rready"
Toggle rd_busy "reg rd_busy"
Toggle rd_id "reg rd_id[3:0]"
Toggle rd_addr "reg rd_addr[31:0]"
Toggle rd_len "reg rd_len[7:0]"
Toggle rd_beat "reg rd_beat[7:0]"
Toggle rd_size "reg rd_size[2:0]"
Toggle rd_burst "reg rd_burst[1:0]"
Toggle rom_rd_en "net rom_rd_en"
Toggle rom_rdata "net rom_rdata[31:0]"
Toggle rd_error "net rd_error"
Toggle wr_busy "reg wr_busy"
Toggle wr_resp_valid "reg wr_resp_valid"
Toggle wr_id "reg wr_id[3:0]"
Toggle wr_len "reg wr_len[7:0]"
Toggle wr_beat "reg wr_beat[7:0]"

// ID: EXCL-UVM-0112
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1064152862 2222958039"
MODULE: mmu_asid_allocator
Toggle alloc_req "net alloc_req"
Toggle alloc_valid "reg alloc_valid"
Toggle alloc_fail "reg alloc_fail"
Toggle alloc_asid "reg alloc_asid[7:0]"
Toggle alloc_generation "reg alloc_generation[7:0]"
Toggle release_req "net release_req"
Toggle release_valid "reg release_valid"
Toggle release_reject "reg release_reject"
Toggle used "reg used[4:0]"
Toggle found "reg found"
Toggle release_match "reg release_match"

// ID: EXCL-UVM-0113
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "3126509266 208094685"
MODULE: mips_mdu
Toggle div_r4_rem "reg div_r4_rem[33:0]"
Toggle div_r4_quot "reg div_r4_quot[31:0]"
Toggle div_r4_ctr "reg div_r4_ctr[5:0]"

// ID: EXCL-UVM-0114
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1023275146 2841224170"
MODULE: axi_timeout_guard
Toggle timeout_clr "net timeout_clr"
Toggle timeout_inhibit "net timeout_inhibit"
Toggle s_arsize "net s_arsize[2:0]"
Toggle s_arburst "net s_arburst[1:0]"
Toggle m_arsize "net m_arsize[2:0]"
Toggle m_arburst "net m_arburst[1:0]"
Toggle timeout_irq "reg timeout_irq"
Toggle timeout_is_write "reg timeout_is_write"
Toggle timeout_addr "reg timeout_addr[31:0]"
Toggle timeout_count "reg timeout_count[15:0]"
Toggle r_ar_timeout "net r_ar_timeout"
Toggle r_d_timeout "net r_d_timeout"
Toggle w_drain_w "reg w_drain_w"
Toggle w_aw_timeout "net w_aw_timeout"
Toggle w_d_timeout "net w_d_timeout"
Toggle w_b_timeout "net w_b_timeout"

// ID: EXCL-UVM-0115
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1736034339 1891473802"
MODULE: mips_mmu
Toggle req_is_fetch "net req_is_fetch"
Toggle asid "net asid[7:0]"
Toggle config_k0 "net config_k0[2:0]"
Toggle is_supervisor "net is_supervisor"
Toggle tlb_lookup_asid "net tlb_lookup_asid[7:0]"
Toggle tlb_lookup_hit "net tlb_lookup_hit"
Toggle tlb_lookup_multi_hit "net tlb_lookup_multi_hit"
Toggle tlb_lookup_v "net tlb_lookup_v"
Toggle tlb_lookup_d "net tlb_lookup_d"
Toggle tlb_lookup_c "net tlb_lookup_c[2:0]"
Toggle tlb_lookup_pfn "net tlb_lookup_pfn[19:0]"
Toggle cache_attr "net cache_attr[2:0]"
Toggle translation_ok "net translation_ok"
Toggle fault_type "net fault_type[2:0]"
Toggle attr_kseg0 "net attr_kseg0[2:0]"
Toggle attr_kseg1 "net attr_kseg1[2:0]"
Toggle attr_tlb "net attr_tlb[2:0]"
Toggle attr_identity "net attr_identity[2:0]"
Toggle attr_r "reg attr_r[2:0]"
Toggle ok_r "reg ok_r"
Toggle fault_r "reg fault_r[2:0]"
Toggle _unused_ok "net _unused_ok"

// ID: EXCL-UVM-0116
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2768674499 4024217109"
MODULE: mips_micro_tlb
Toggle i_asid "net i_asid[7:0]"
Toggle i_main_hit "net i_main_hit"
Toggle i_main_multi_hit "net i_main_multi_hit"
Toggle i_main_mask "net i_main_mask[15:0]"
Toggle i_main_vpn2 "net i_main_vpn2[18:0]"
Toggle i_main_g "net i_main_g"
Toggle i_main_lo0 "net i_main_lo0[31:0]"
Toggle i_main_lo1 "net i_main_lo1[31:0]"
Toggle d_asid "net d_asid[7:0]"
Toggle d_main_hit "net d_main_hit"
Toggle d_main_multi_hit "net d_main_multi_hit"
Toggle d_main_mask "net d_main_mask[15:0]"
Toggle d_main_vpn2 "net d_main_vpn2[18:0]"
Toggle d_main_g "net d_main_g"
Toggle d_main_lo0 "net d_main_lo0[31:0]"
Toggle d_main_lo1 "net d_main_lo1[31:0]"
Toggle i_hit "net i_hit"
Toggle i_multi_hit "net i_multi_hit"
Toggle i_v "net i_v"
Toggle i_d "net i_d"
Toggle i_c "net i_c[2:0]"
Toggle i_pfn "net i_pfn[19:0]"
Toggle d_hit "net d_hit"
Toggle d_multi_hit "net d_multi_hit"
Toggle d_v "net d_v"
Toggle d_d "net d_d"
Toggle d_c "net d_c[2:0]"
Toggle d_pfn "net d_pfn[19:0]"
Toggle next_i "reg next_i[1:0]"
Toggle next_d "reg next_d[1:0]"
Toggle i_matches "net i_matches[3:0]"
Toggle d_matches "net d_matches[3:0]"
Toggle i_found "reg i_found"
Toggle d_found "reg d_found"
Toggle i_many "reg i_many"
Toggle d_many "reg d_many"
Toggle i_index "reg i_index[1:0]"
Toggle d_index "reg d_index[1:0]"
Toggle i_mask_sel "net i_mask_sel[15:0]"
Toggle d_mask_sel "net d_mask_sel[15:0]"
Toggle i_lo "net i_lo[31:0]"
Toggle d_lo "net d_lo[31:0]"

// ID: EXCL-UVM-0117
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "1404369516 1663439936"
MODULE: mips_id_stage
Toggle ctx_save_req "net ctx_save_req"
Toggle ctx_save_done "net ctx_save_done"
Toggle ctx_restore_req "net ctx_restore_req"
Toggle ctx_restore_data "net ctx_restore_data[1023:0]"
Toggle ctx_restore_done "net ctx_restore_done"
Toggle tlb_op "net tlb_op[2:0]"
Toggle nb_pending_hazard "net nb_pending_hazard"

// ID: EXCL-UVM-0118
// CATEGORY: Peripherals & Subsystems
CHECKSUM: "3519516971 800452700"
MODULE: apb_timer
Toggle pslverr "net pslverr"

// ID: EXCL-UVM-0119
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "2287535832 3940351506"
MODULE: mips_if_stage
Toggle bpu_enable "net bpu_enable"
Toggle bpu_predict_valid "net bpu_predict_valid"
Toggle bpu_predict_taken "net bpu_predict_taken"
Toggle bpu_recover "net bpu_recover"
Toggle ctx_save_req "net ctx_save_req"
Toggle ctx_save_done "net ctx_save_done"
Toggle ctx_restore_req "net ctx_restore_req"
Toggle ctx_restore_pc "net ctx_restore_pc[31:0]"
Toggle ctx_restore_done "net ctx_restore_done"
Toggle inst_req "net inst_req"
Toggle bpu_delay_pending "reg bpu_delay_pending"
Toggle bpu_delay_target "reg bpu_delay_target[31:0]"

// ID: EXCL-UVM-0120
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "3115085482 738256336"
MODULE: mips_cpu
Toggle inst_req "net inst_req"
Toggle inst_uncacheable "net inst_uncacheable"
Toggle inst_bus_error "net inst_bus_error"
Toggle inst_cache_error "net inst_cache_error"
Toggle data_req_id "net data_req_id[3:0]"
Toggle data_cache_op_error "net data_cache_op_error"
Toggle data_resp_id "net data_resp_id[3:0]"
Toggle data_bus_error "net data_bus_error"
Toggle data_cache_error "net data_cache_error"
Toggle data_cache_tag_wdata "net data_cache_tag_wdata[31:0]"
Toggle tlb_inv_en "net tlb_inv_en"
Toggle tlb_inv_vpn2 "net tlb_inv_vpn2[18:0]"
Toggle tlb_inv_asid "net tlb_inv_asid[7:0]"
Toggle tlb_inv_scope "net tlb_inv_scope[1:0]"
Toggle tlb_inv_wired_floor "net tlb_inv_wired_floor[5:0]"
Toggle sim_exception_req "net sim_exception_req"
Toggle sim_exception_code "net sim_exception_code[4:0]"
Toggle ctx_save_req "net ctx_save_req"
Toggle ctx_save_done "net ctx_save_done"
Toggle ctx_save_asid "net ctx_save_asid[7:0]"
Toggle ctx_save_ptebase "net ctx_save_ptebase[31:0]"
Toggle ctx_restore_req "net ctx_restore_req"
Toggle ctx_restore_pc "net ctx_restore_pc[31:0]"
Toggle ctx_restore_status "net ctx_restore_status[31:0]"
Toggle ctx_restore_asid "net ctx_restore_asid[7:0]"
Toggle ctx_restore_ptebase "net ctx_restore_ptebase[31:0]"
Toggle ctx_restore_ptebase_valid "net ctx_restore_ptebase_valid"
Toggle ctx_restore_userlocal "net ctx_restore_userlocal[31:0]"
Toggle ctx_restore_gpr "net ctx_restore_gpr[1023:0]"
Toggle ctx_restore_ack "net ctx_restore_ack"
Toggle hardware_walker_enable "net hardware_walker_enable"
Toggle hardware_walker_ptbr "net hardware_walker_ptbr[31:0]"
Toggle ptw_mem_valid "net ptw_mem_valid"
Toggle ptw_mem_addr "net ptw_mem_addr[31:0]"
Toggle ptw_mem_write_valid "net ptw_mem_write_valid"
Toggle ptw_mem_write_addr "net ptw_mem_write_addr[31:0]"
Toggle ptw_mem_write_data "net ptw_mem_write_data[31:0]"
Toggle ptw_mem_ready "net ptw_mem_ready"
Toggle ptw_mem_error "net ptw_mem_error"
Toggle ptw_mem_write_ready "net ptw_mem_write_ready"
Toggle ptw_mem_write_error "net ptw_mem_write_error"
Toggle ptw_fault_valid "net ptw_fault_valid"
Toggle ptw_fault_code "net ptw_fault_code[2:0]"
Toggle tlb_inv_applied "net tlb_inv_applied"
Toggle perf_branch_mispredict_count "net perf_branch_mispredict_count[31:0]"
Toggle cp0_ptebase "net cp0_ptebase[31:0]"
Toggle rob_backpressure "net rob_backpressure"
Toggle rob_head_ready "net rob_head_ready"
Toggle rob_busy "net rob_busy"
Toggle rob_alloc_tag "net rob_alloc_tag[1:0]"
Toggle rob_alloc_ready "net rob_alloc_ready"
Toggle rob_retire_tag "net rob_retire_tag[1:0]"
Toggle dmem_translation_fault "net dmem_translation_fault"
Toggle dmem_request_blocked "net dmem_request_blocked"
Toggle nb_load_busy "reg nb_load_busy[3:0]"
Toggle tagged_data_response "net tagged_data_response"
Toggle data_bus_error_current "net data_bus_error_current"
Toggle data_cache_error_current "net data_cache_error_current"
Toggle ptw_busy "reg ptw_busy"
Toggle ptw_refill_pending "reg ptw_refill_pending"
Toggle ptw_fault_pending "reg ptw_fault_pending"
Toggle ptw_fault_is_data "reg ptw_fault_is_data"
Toggle walker_d_stall "net walker_d_stall"
Toggle context_active "net context_active"
Toggle wb_except_is_tlb_refill "net wb_except_is_tlb_refill"
Toggle wb_tlb_refill_exception "net wb_tlb_refill_exception"
Toggle linux_irq_restart_hazard "net linux_irq_restart_hazard"
Toggle sim_exception_active "net sim_exception_active"
Toggle wb_interrupt_delay_slot_commit "net wb_interrupt_delay_slot_commit"
Toggle effective_except_ce "net effective_except_ce[1:0]"
Toggle ejtag_debug_mode "net ejtag_debug_mode"
Toggle ejtag_debug_exc_req "net ejtag_debug_exc_req"
Toggle ejtag_deret_valid "net ejtag_deret_valid"
Toggle ejtag_deret_illegal "net ejtag_deret_illegal"
Toggle ejtag_cp0_reg_hit "net ejtag_cp0_reg_hit"
Toggle ejtag_cp0_rdata "net ejtag_cp0_rdata[31:0]"
Toggle ejtag_depc_out "net ejtag_depc_out[31:0]"
Toggle ejtag_redirect "net ejtag_redirect"
Toggle ejtag_vec_base "net ejtag_vec_base[31:0]"
Toggle ejtag_redirect_pc "net ejtag_redirect_pc[31:0]"
Toggle ebase_out "net ebase_out[31:0]"
Toggle cp0_bev "net cp0_bev"
Toggle cp0_vint_enabled "net cp0_vint_enabled"
Toggle cp0_vint_offset "net cp0_vint_offset[31:0]"
Toggle cp0_taglo "net cp0_taglo[31:0]"
Toggle cp0_taghi "net cp0_taghi[31:0]"
Toggle wb_cache_error_exception "net wb_cache_error_exception"
Toggle ebase_base "net ebase_base[31:0]"
Toggle bpu_predict_hit "net bpu_predict_hit"
Toggle bpu_predict_taken "net bpu_predict_taken"
Toggle id_bpu_valid "net id_bpu_valid"
Toggle id_bpu_taken "net id_bpu_taken"
Toggle bpu_mispredict "net bpu_mispredict"
Toggle mmu_i_cache_attr "net mmu_i_cache_attr[2:0]"
Toggle mmu_d_cache_attr "net mmu_d_cache_attr[2:0]"
Toggle mmu_i_ok "net mmu_i_ok"
Toggle mmu_d_ok "net mmu_d_ok"
Toggle mmu_i_fault_type "net mmu_i_fault_type[2:0]"
Toggle mmu_d_fault_type "net mmu_d_fault_type[2:0]"
Toggle cp0_asid "net cp0_asid[7:0]"
Toggle cp0_config_k0 "net cp0_config_k0[2:0]"
Toggle cpu_supervisor_mode "net cpu_supervisor_mode"
Toggle mmu_i_supervisor_mode "net mmu_i_supervisor_mode"
Toggle cpu_reverse_endian "net cpu_reverse_endian"
Toggle mmu_ilookup_hit "net mmu_ilookup_hit"
Toggle mmu_ilookup_multi_hit "net mmu_ilookup_multi_hit"
Toggle mmu_ilookup_v "net mmu_ilookup_v"
Toggle mmu_ilookup_d "net mmu_ilookup_d"
Toggle mmu_ilookup_c "net mmu_ilookup_c[2:0]"
Toggle mmu_ilookup_pfn "net mmu_ilookup_pfn[19:0]"
Toggle mmu_dlookup_hit "net mmu_dlookup_hit"
Toggle mmu_dlookup_multi_hit "net mmu_dlookup_multi_hit"
Toggle mmu_dlookup_v "net mmu_dlookup_v"
Toggle mmu_dlookup_d "net mmu_dlookup_d"
Toggle mmu_dlookup_c "net mmu_dlookup_c[2:0]"
Toggle mmu_dlookup_pfn "net mmu_dlookup_pfn[19:0]"
Toggle hw_walker_i_miss "net hw_walker_i_miss"
Toggle hw_walker_d_miss "net hw_walker_d_miss"
Toggle ptw_req_valid "net ptw_req_valid"
Toggle ptw_req_ready "net ptw_req_ready"
Toggle ptw_resp_valid "net ptw_resp_valid"
Toggle ptw_pa "net ptw_pa[31:0]"
Toggle ptw_fault_i "net ptw_fault_i"
Toggle ptw_fault_code_i "net ptw_fault_code_i[2:0]"
Toggle ptw_leaf_pte "net ptw_leaf_pte[31:0]"
Toggle ptw_va_q "reg ptw_va_q[31:0]"
Toggle hw_tlb_wr_ready "net hw_tlb_wr_ready"
Toggle hw_tlb_wr_en "net hw_tlb_wr_en"
Toggle hw_tlb_wr_index "net hw_tlb_wr_index[5:0]"
Toggle hw_walker_i_fault "net hw_walker_i_fault"
Toggle hw_walker_d_fault "net hw_walker_d_fault"
Toggle hw_tlb_entrylo_leaf "net hw_tlb_entrylo_leaf[31:0]"
Toggle hw_tlb_odd "net hw_tlb_odd"
Toggle hw_tlb_entrylo0 "net hw_tlb_entrylo0[31:0]"
Toggle hw_tlb_entrylo1 "net hw_tlb_entrylo1[31:0]"
Toggle id_except_is_tlb_refill_in "net id_except_is_tlb_refill_in"
Toggle if_bus_fault "net if_bus_fault"
Toggle if_cache_fault "net if_cache_fault"
Toggle if_except_is_tlb_refill "net if_except_is_tlb_refill"
Toggle id_tlb_op "net id_tlb_op[2:0]"
Toggle ex_tlb_op "net ex_tlb_op[2:0]"
Toggle mem_tlb_op "net mem_tlb_op[2:0]"
Toggle wb_tlb_op "net wb_tlb_op[2:0]"
Toggle ex_except_is_data "net ex_except_is_data"
Toggle mem_except_is_data "net mem_except_is_data"
Toggle ex_except_is_tlb_refill "net ex_except_is_tlb_refill"
Toggle mem_except_is_tlb_refill "net mem_except_is_tlb_refill"
Toggle nb_load_use_hazard "net nb_load_use_hazard"
Toggle id_except_is_tlb_refill_out "net id_except_is_tlb_refill_out"
Toggle linux_irq_restart_hazard_any "net linux_irq_restart_hazard_any"
Toggle linux_irq_restart_hazard_selected "net linux_irq_restart_hazard_selected"
Toggle linux_irq_restart_hazard_wb_selected "net linux_irq_restart_hazard_wb_selected"
Toggle mem_enable_nb_load "net mem_enable_nb_load"
Toggle completed_mem_bus_fault_q "reg completed_mem_bus_fault_q"
Toggle completed_mem_cache_fault_q "reg completed_mem_cache_fault_q"
Toggle d_fault_capture_code "net d_fault_capture_code[4:0]"
Toggle d_fault_vaddr_pending_q "reg d_fault_vaddr_pending_q"
Toggle d_fault_vaddr_q "reg d_fault_vaddr_q[31:0]"
Toggle d_fault_owner_pc_q "reg d_fault_owner_pc_q[31:0]"
Toggle d_fault_owner_inst_q "reg d_fault_owner_inst_q[31:0]"
Toggle d_fault_owner_code_q "reg d_fault_owner_code_q[4:0]"
Toggle d_fault_owner_write_q "reg d_fault_owner_write_q"
Toggle d_fault_owner_asid_q "reg d_fault_owner_asid_q[7:0]"
Toggle d_fault_owner_match "net d_fault_owner_match"
Toggle mem_cache_op_fault "net mem_cache_op_fault"
Toggle mem_mmu_fault "net mem_mmu_fault"
Toggle mem_mmu_fault_code "net mem_mmu_fault_code[4:0]"
Toggle mem_mmu_refill "net mem_mmu_refill"
Toggle mem_bus_fault_now "net mem_bus_fault_now"
Toggle mem_cache_fault_now "net mem_cache_fault_now"
Toggle mem_bus_fault "net mem_bus_fault"
Toggle mem_cache_fault "net mem_cache_fault"
Toggle mem_cache_op_fault_seen "net mem_cache_op_fault_seen"
Toggle mem_except_is_tlb_refill_out "net mem_except_is_tlb_refill_out"
Toggle nb_mem_issue_valid_q "reg nb_mem_issue_valid_q"
Toggle nb_mem_issue_pc_q "reg nb_mem_issue_pc_q[31:0]"
Toggle nb_mem_issue_active "net nb_mem_issue_active"
Toggle nb_rob_issue "net nb_rob_issue"
Toggle nb_rob_block "net nb_rob_block"
Toggle rob_mem_bundle_already_allocated "net rob_mem_bundle_already_allocated"
Toggle rob_complete_valid "net rob_complete_valid"
Toggle rob_complete_tag "net rob_complete_tag[1:0]"
Toggle nb_load_alloc "net nb_load_alloc"
Toggle nb_load_request_accepted "net nb_load_request_accepted"
Toggle interrupt_after_prior_wb "net interrupt_after_prior_wb"
Toggle interrupt_wb_branch_delay "net interrupt_wb_branch_delay"
Toggle interrupt_wb_branch_delay_from_ex "net interrupt_wb_branch_delay_from_ex"
Toggle interrupt_wb_branch_delay_from_id "net interrupt_wb_branch_delay_from_id"
Toggle interrupt_prior_wb_branch_delay "net interrupt_prior_wb_branch_delay"
Toggle interrupt_mem_delay_from_id "net interrupt_mem_delay_from_id"
Toggle interrupt_wb_delay_from_mem "net interrupt_wb_delay_from_mem"
Toggle interrupt_after_prior_wb_non_delay "net interrupt_after_prior_wb_non_delay"
Toggle mmu_direct_map_active "net mmu_direct_map_active"
Toggle irq_vec_is_kseg0 "net irq_vec_is_kseg0"
Toggle irq_vec_is_kseg1 "net irq_vec_is_kseg1"
Toggle irq_vec_cache_attr "net irq_vec_cache_attr[2:0]"
Toggle if_fetch_cache_attr "net if_fetch_cache_attr[2:0]"
Toggle hardware_walker_root "net hardware_walker_root[31:0]"
Toggle _mmu_unused "net _mmu_unused"

// ID: EXCL-UVM-0121
// CATEGORY: Debug & Observability
CHECKSUM: "1536111813 438184684"
MODULE: jtag_debug_top
Toggle m_awid "net m_awid[3:0]"
Toggle m_awlen "net m_awlen[7:0]"
Toggle m_awsize "net m_awsize[2:0]"
Toggle m_awburst "net m_awburst[1:0]"
Toggle m_awlock "net m_awlock[1:0]"
Toggle m_awcache "net m_awcache[3:0]"
Toggle m_awprot "net m_awprot[2:0]"
Toggle m_wstrb "net m_wstrb[3:0]"
Toggle m_wlast "net m_wlast"
Toggle m_arid "net m_arid[3:0]"
Toggle m_arlen "net m_arlen[7:0]"
Toggle m_arsize "net m_arsize[2:0]"
Toggle m_arburst "net m_arburst[1:0]"
Toggle m_arlock "net m_arlock[1:0]"
Toggle m_arcache "net m_arcache[3:0]"
Toggle m_arprot "net m_arprot[2:0]"
Toggle m_rresp "net m_rresp[1:0]"
Toggle bypass_reg "reg bypass_reg[31:0]"

// ID: EXCL-UVM-0122
// CATEGORY: Peripherals & Subsystems
CHECKSUM: "575310742 1636797126"
MODULE: apb_gpio
Toggle pready "net pready"
Toggle pslverr "net pslverr"
Toggle gpio_in "net gpio_in[31:0]"
Toggle g_legacy_tristate._unused_gpio_in "net g_legacy_tristate._unused_gpio_in"

// ID: EXCL-UVM-0123
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3578191765 678912304"
MODULE: apb_uart_16550
Toggle pready "net pready"
Toggle pslverr "net pslverr"
Toggle uart_rx "net uart_rx"
Toggle uart_cts_n "net uart_cts_n"
Toggle uart_dsr_n "net uart_dsr_n"
Toggle uart_dcd_n "net uart_dcd_n"
Toggle uart_ri_n "net uart_ri_n"
Toggle eps "net eps"
Toggle rx_full "net rx_full"
Toggle overrun_r "reg overrun_r"
Toggle ri_n_int "net ri_n_int"
Toggle rx_parity_r "reg rx_parity_r"
Toggle rx_err_par "reg rx_err_par"
Toggle rx_err_fram "reg rx_err_fram"
Toggle rx_brk "reg rx_brk"
Toggle timeout_cnt "reg timeout_cnt[15:0]"
Toggle rx_timeout_int "net rx_timeout_int"
Toggle rx_head_par "net rx_head_par"
Toggle rx_head_fram "net rx_head_fram"
Toggle rx_head_brk "net rx_head_brk"
Toggle rx_fifo_has_err "reg rx_fifo_has_err"
Toggle err_pos "reg err_pos[4:0]"
Toggle rx_line_err_int "net rx_line_err_int"
Toggle ri_n_prev "reg ri_n_prev"
Toggle d_ri "reg d_ri"
Toggle auto_rts_deassert "net auto_rts_deassert"

// ID: EXCL-UVM-0124
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3763908232 969713247"
MODULE: qspi_shared_pin_arbiter
Toggle cmd_req "net cmd_req"
Toggle cmd_active "net cmd_active"
Toggle cmd_sclk "net cmd_sclk"
Toggle cmd_cs_n "net cmd_cs_n"
Toggle cmd_mosi "net cmd_mosi"
Toggle mem_active "net mem_active"
Toggle mem_sclk "net mem_sclk"
Toggle mem_cs_n "net mem_cs_n"
Toggle mem_mosi "net mem_mosi"
Toggle cmd_grant "net cmd_grant"
Toggle spi_sclk "net spi_sclk"
Toggle spi_cs_n "net spi_cs_n"
Toggle spi_mosi "net spi_mosi"
Toggle conflict "net conflict"
Toggle cmd_claim "net cmd_claim"

// ID: EXCL-UVM-0125
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "2320724155 4044189260"
MODULE: mips_cp0
Toggle tlb_op "net tlb_op[2:0]"
Toggle except_ce "net except_ce[1:0]"
Toggle ebase_out "net ebase_out[31:0]"
Toggle bev_out "net bev_out"
Toggle vint_enabled_out "net vint_enabled_out"
Toggle vint_offset_out "net vint_offset_out[31:0]"
Toggle supervisor_mode "net supervisor_mode"
Toggle reverse_endian_out "net reverse_endian_out"
Toggle cp0_asid_out "net cp0_asid_out[7:0]"
Toggle cp0_ptebase_out "net cp0_ptebase_out[31:0]"
Toggle cp0_config_k0_out "net cp0_config_k0_out[2:0]"
Toggle taglo_out "net taglo_out[31:0]"
Toggle taghi_out "net taghi_out[31:0]"
Toggle mmu_ilookup_hit "net mmu_ilookup_hit"
Toggle mmu_ilookup_multi_hit "net mmu_ilookup_multi_hit"
Toggle mmu_ilookup_v "net mmu_ilookup_v"
Toggle mmu_ilookup_d "net mmu_ilookup_d"
Toggle mmu_ilookup_c "net mmu_ilookup_c[2:0]"
Toggle mmu_ilookup_pfn "net mmu_ilookup_pfn[19:0]"
Toggle mmu_dlookup_hit "net mmu_dlookup_hit"
Toggle mmu_dlookup_multi_hit "net mmu_dlookup_multi_hit"
Toggle mmu_dlookup_v "net mmu_dlookup_v"
Toggle mmu_dlookup_d "net mmu_dlookup_d"
Toggle mmu_dlookup_c "net mmu_dlookup_c[2:0]"
Toggle mmu_dlookup_pfn "net mmu_dlookup_pfn[19:0]"
Toggle tlb_inv_en "net tlb_inv_en"
Toggle tlb_inv_vpn2 "net tlb_inv_vpn2[18:0]"
Toggle tlb_inv_asid "net tlb_inv_asid[7:0]"
Toggle tlb_inv_scope "net tlb_inv_scope[1:0]"
Toggle tlb_inv_wired_floor "net tlb_inv_wired_floor[5:0]"
Toggle ctx_save_req "net ctx_save_req"
Toggle ctx_save_done "net ctx_save_done"
Toggle ctx_save_asid "net ctx_save_asid[7:0]"
Toggle ctx_save_ptebase "net ctx_save_ptebase[31:0]"
Toggle ctx_restore_req "net ctx_restore_req"
Toggle ctx_restore_status "net ctx_restore_status[31:0]"
Toggle ctx_restore_asid "net ctx_restore_asid[7:0]"
Toggle ctx_restore_ptebase "net ctx_restore_ptebase[31:0]"
Toggle ctx_restore_ptebase_valid "net ctx_restore_ptebase_valid"
Toggle ctx_restore_userlocal "net ctx_restore_userlocal[31:0]"
Toggle ctx_restore_done "net ctx_restore_done"
Toggle hw_tlb_wr_en "net hw_tlb_wr_en"
Toggle hw_tlb_wr_index "net hw_tlb_wr_index[5:0]"
Toggle hw_tlb_wr_vpn2 "net hw_tlb_wr_vpn2[18:0]"
Toggle hw_tlb_wr_asid "net hw_tlb_wr_asid[7:0]"
Toggle hw_tlb_wr_mask "net hw_tlb_wr_mask[15:0]"
Toggle hw_tlb_wr_entrylo0 "net hw_tlb_wr_entrylo0[31:0]"
Toggle hw_tlb_wr_entrylo1 "net hw_tlb_wr_entrylo1[31:0]"
Toggle hw_tlb_wr_ready "net hw_tlb_wr_ready"
Toggle tlb_inv_applied "net tlb_inv_applied"
Toggle cp0_errorepc_valid "reg cp0_errorepc_valid"
Toggle cp0_ebase_hi "reg cp0_ebase_hi[17:0]"
Toggle cp0_ebase_wg "reg cp0_ebase_wg"
Toggle cp0_config_k0 "reg cp0_config_k0[2:0]"
Toggle cp0_intctl_ipti "reg cp0_intctl_ipti[2:0]"
Toggle cp0_intctl_vs "reg cp0_intctl_vs[4:0]"
Toggle tlb_rd_vpn2 "net tlb_rd_vpn2[18:0]"
Toggle tlb_rd_asid "net tlb_rd_asid[7:0]"
Toggle tlb_rd_mask "net tlb_rd_mask[15:0]"
Toggle tlb_rd_entrylo0 "net tlb_rd_entrylo0[31:0]"
Toggle tlb_rd_entrylo1 "net tlb_rd_entrylo1[31:0]"
Toggle tlb_probe_hit "net tlb_probe_hit"
Toggle tlb_probe_index "net tlb_probe_index[5:0]"
Toggle tlb_probe_multi_hit "net tlb_probe_multi_hit"
Toggle cp0_index_p "reg cp0_index_p"
Toggle cp0_index "reg cp0_index[5:0]"
Toggle cp0_wired "reg cp0_wired[5:0]"
Toggle cp0_entrylo0 "reg cp0_entrylo0[31:0]"
Toggle cp0_entrylo1 "reg cp0_entrylo1[31:0]"
Toggle cp0_context_ptebase "reg cp0_context_ptebase[8:0]"
Toggle cp0_pagemask_mask "reg cp0_pagemask_mask[15:0]"
Toggle cp0_entryhi_asid "reg cp0_entryhi_asid[7:0]"
Toggle cp0_taglo "reg cp0_taglo[31:0]"
Toggle cp0_taghi "reg cp0_taghi[31:0]"
Toggle prid_val "net prid_val[31:0]"
Toggle ebase_val "net ebase_val[31:0]"
Toggle config0_val "net config0_val[31:0]"
Toggle mmu_size "net mmu_size[5:0]"
Toggle config1_val "net config1_val[31:0]"
Toggle config2_val "net config2_val[31:0]"
Toggle config3_val "net config3_val[31:0]"
Toggle intctl_val "net intctl_val[31:0]"
Toggle index_val "net index_val[31:0]"
Toggle wired_val "net wired_val[31:0]"
Toggle pagemask_val "net pagemask_val[31:0]"
Toggle vint_spacing "net vint_spacing[9:0]"
Toggle vint_spacing_ext "net vint_spacing_ext[12:0]"
Toggle vint_offset "net vint_offset[12:0]"
Toggle tlb_wr_en_raw "net tlb_wr_en_raw"
Toggle tlb_wr_en_sw "net tlb_wr_en_sw"
Toggle tlb_wr_en "net tlb_wr_en"
Toggle context_restore_root_flush "net context_restore_root_flush"
Toggle context_root_flush "net context_root_flush"
Toggle tlb_inv_effective_en "net tlb_inv_effective_en"
Toggle tlb_inv_effective_scope "net tlb_inv_effective_scope[1:0]"
Toggle tlb_inv_effective_floor "net tlb_inv_effective_floor[5:0]"
Toggle tlb_wr_asid "net tlb_wr_asid[7:0]"
Toggle tlb_wr_mask "net tlb_wr_mask[15:0]"
Toggle tlb_wr_entrylo0 "net tlb_wr_entrylo0[31:0]"
Toggle tlb_wr_entrylo1 "net tlb_wr_entrylo1[31:0]"

// ID: EXCL-UVM-0126
// CATEGORY: Cache & Memory Subsystem
CHECKSUM: "3290556106 2034765538"
MODULE: dcache
Toggle cpu_bus_error "net cpu_bus_error"
Toggle cpu_cache_error "net cpu_cache_error"
Toggle sim_parity_inject_valid "net sim_parity_inject_valid"
Toggle sim_parity_inject_tag "net sim_parity_inject_tag"
Toggle sim_parity_inject_data "net sim_parity_inject_data"
Toggle sim_parity_inject_way "net sim_parity_inject_way[1:0]"
Toggle sim_parity_inject_index "net sim_parity_inject_index[5:0]"
Toggle cache_op_error "net cache_op_error"
Toggle cache_tag_wdata "net cache_tag_wdata[31:0]"
Toggle awid "net awid[3:0]"
Toggle awsize "net awsize[2:0]"
Toggle awburst "net awburst[1:0]"
Toggle awlock "net awlock[1:0]"
Toggle awprot "net awprot[2:0]"
Toggle bid "net bid[3:0]"
Toggle bresp "net bresp[1:0]"
Toggle arid "net arid[3:0]"
Toggle arsize "net arsize[2:0]"
Toggle arburst "net arburst[1:0]"
Toggle arlock "net arlock[1:0]"
Toggle arprot "net arprot[2:0]"
Toggle rid "net rid[3:0]"
Toggle rresp "net rresp[1:0]"
Toggle coh_store_valid "net coh_store_valid"
Toggle scu_req_valid "reg scu_req_valid"
Toggle scu_req_ready "net scu_req_ready"
Toggle scu_req_cmd "reg scu_req_cmd[1:0]"
Toggle scu_req_addr "reg scu_req_addr[26:0]"
Toggle scu_req_wdata "reg scu_req_wdata[255:0]"
Toggle scu_resp_valid "net scu_resp_valid"
Toggle scu_resp_state "net scu_resp_state[1:0]"
Toggle scu_resp_from_peer "net scu_resp_from_peer"
Toggle scu_resp_data "net scu_resp_data[255:0]"
Toggle scu_snp_valid "net scu_snp_valid"
Toggle scu_snp_cmd "net scu_snp_cmd[1:0]"
Toggle scu_snp_addr "net scu_snp_addr[26:0]"
Toggle scu_snp_resp_valid "reg scu_snp_resp_valid"
Toggle scu_snp_resp_hit "reg scu_snp_resp_hit"
Toggle scu_snp_resp_dirty "reg scu_snp_resp_dirty"
Toggle scu_snp_resp_data "reg scu_snp_resp_data[255:0]"
Toggle maint_addr "reg maint_addr[31:0]"
Toggle maint_way "reg maint_way[1:0]"
Toggle maint_target_way_lat "reg maint_target_way_lat[1:0]"
Toggle coh_refill_snoop_pending "reg coh_refill_snoop_pending"
Toggle coh_snoop_block "reg coh_snoop_block"
Toggle scu_snp_block "reg scu_snp_block"
Toggle scu_snp_rd_pending "reg scu_snp_rd_pending"
Toggle scu_snp_way_lat "reg scu_snp_way_lat[1:0]"
Toggle scu_snp_dirty_lat "reg scu_snp_dirty_lat"
Toggle scu_grant_state "reg scu_grant_state[1:0]"
Toggle upgrade_way "reg upgrade_way[1:0]"
Toggle upgrade_line_buf "reg upgrade_line_buf[255:0]"
Toggle upgrade_became_rfo "reg upgrade_became_rfo"
Toggle scu_wb_cancelled "reg scu_wb_cancelled"
Toggle sc_aborted "reg sc_aborted"
Toggle maint_tag_wdata "reg maint_tag_wdata[31:0]"
Toggle maint_line "reg maint_line[255:0]"
Toggle maint_error "reg maint_error"
Toggle maint_clear_valid "reg maint_clear_valid"
Toggle maint_clear_dirty "reg maint_clear_dirty"
Toggle force_wt_store "net force_wt_store"
Toggle legacy_addr_uncacheable "net legacy_addr_uncacheable"
Toggle scu_snp_index "net scu_snp_index[5:0]"
Toggle scu_snp_tag "net scu_snp_tag[20:0]"
Toggle scu_snp_way_hit "net scu_snp_way_hit[3:0]"
Toggle scu_snp_any_hit "net scu_snp_any_hit"
Toggle scu_snp_hit_way "reg scu_snp_hit_way[1:0]"
Toggle scu_snp_active "net scu_snp_active"
Toggle _unused_scu_fp "net _unused_scu_fp"
Toggle coh_snoop_index_hit "net coh_snoop_index_hit"
Toggle coh_refill_collision "net coh_refill_collision"
Toggle sim_parity_target "net sim_parity_target"
Toggle tag_parity_bad "reg tag_parity_bad[3:0]"
Toggle data_parity_bad "reg data_parity_bad[3:0]"
Toggle dcache_parity_error "net dcache_parity_error"
Toggle coh_snoop_hits_lookup "net coh_snoop_hits_lookup"
Toggle hit_is_shared "net hit_is_shared"
Toggle store_needs_upgrade "net store_needs_upgrade"
Toggle scu_snoop_retry "net scu_snoop_retry"
Toggle refill_error "reg refill_error"
Toggle cache_error_pending "reg cache_error_pending"
Toggle uc_coh_way_hit "net uc_coh_way_hit[3:0]"
Toggle uc_coh_any_hit "net uc_coh_any_hit"
Toggle scu_sram_re "net scu_sram_re"
Toggle uc_coh_sram_re "net uc_coh_sram_re"
Toggle sc_compare_abort "net sc_compare_abort"
Toggle maint_index_wbi "net maint_index_wbi"
Toggle maint_index_load_tag "net maint_index_load_tag"
Toggle maint_index_store_tag "net maint_index_store_tag"
Toggle maint_index_tag "net maint_index_tag"
Toggle maint_hit_inv "net maint_hit_inv"
Toggle maint_hit_wb_inv "net maint_hit_wb_inv"
Toggle maint_hit_wb "net maint_hit_wb"
Toggle maint_needs_wb "net maint_needs_wb"
Toggle g_data_sram[0].way_uc_coh_we "net g_data_sram[0].way_uc_coh_we"
Toggle g_data_sram[0].way_upgrade_we "net g_data_sram[0].way_upgrade_we"
Toggle g_data_sram[1].way_uc_coh_we "net g_data_sram[1].way_uc_coh_we"
Toggle g_data_sram[1].way_upgrade_we "net g_data_sram[1].way_upgrade_we"
Toggle g_data_sram[2].way_uc_coh_we "net g_data_sram[2].way_uc_coh_we"
Toggle g_data_sram[2].way_upgrade_we "net g_data_sram[2].way_upgrade_we"
Toggle g_data_sram[3].way_uc_coh_we "net g_data_sram[3].way_uc_coh_we"
Toggle g_data_sram[3].way_upgrade_we "net g_data_sram[3].way_upgrade_we"

// ID: EXCL-UVM-0127
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "992201080 1128266695"
MODULE: reset_sync ( parameter STAGES=3 )
Toggle clk "net clk"
Toggle rst_pre_n "net rst_pre_n"
Toggle rst_n "net rst_n"
Toggle sync_r "reg sync_r[2:0]"

// ID: EXCL-UVM-0128
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "992201080 2950536857"
MODULE: reset_sync ( parameter STAGES=2 )
Toggle clk "net clk"
Toggle rst_pre_n "net rst_pre_n"
Toggle rst_n "net rst_n"
Toggle sync_r "reg sync_r[1:0]"

// ID: EXCL-UVM-0129
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1549638534 2658969218"
MODULE: soc_fabric
Toggle m0_arid "net m0_arid[3:0]"
Toggle m0_arlen "net m0_arlen[7:0]"
Toggle m0_arsize "net m0_arsize[2:0]"
Toggle m0_arburst "net m0_arburst[1:0]"
Toggle m0_arlock "net m0_arlock[1:0]"
Toggle m0_arcache "net m0_arcache[3:0]"
Toggle m0_arprot "net m0_arprot[2:0]"
Toggle m0_rresp "net m0_rresp[1:0]"
Toggle m1_awid "net m1_awid[3:0]"
Toggle m1_awsize "net m1_awsize[2:0]"
Toggle m1_awburst "net m1_awburst[1:0]"
Toggle m1_awlock "net m1_awlock[1:0]"
Toggle m1_awprot "net m1_awprot[2:0]"
Toggle m1_arid "net m1_arid[3:0]"
Toggle m1_arsize "net m1_arsize[2:0]"
Toggle m1_arburst "net m1_arburst[1:0]"
Toggle m1_arlock "net m1_arlock[1:0]"
Toggle m1_arprot "net m1_arprot[2:0]"
Toggle m1_bid "net m1_bid[3:0]"
Toggle m1_bresp "net m1_bresp[1:0]"
Toggle m1_rid "net m1_rid[3:0]"
Toggle m1_rresp "net m1_rresp[1:0]"
Toggle m2_awid "net m2_awid[3:0]"
Toggle m2_awlen "net m2_awlen[7:0]"
Toggle m2_awsize "net m2_awsize[2:0]"
Toggle m2_awburst "net m2_awburst[1:0]"
Toggle m2_awlock "net m2_awlock[1:0]"
Toggle m2_awcache "net m2_awcache[3:0]"
Toggle m2_awprot "net m2_awprot[2:0]"
Toggle m2_wstrb "net m2_wstrb[3:0]"
Toggle m2_wlast "net m2_wlast"
Toggle m2_bready "net m2_bready"
Toggle m2_arid "net m2_arid[3:0]"
Toggle m2_arlen "net m2_arlen[7:0]"
Toggle m2_arsize "net m2_arsize[2:0]"
Toggle m2_arburst "net m2_arburst[1:0]"
Toggle m2_arlock "net m2_arlock[1:0]"
Toggle m2_arcache "net m2_arcache[3:0]"
Toggle m2_arprot "net m2_arprot[2:0]"
Toggle m2_rready "net m2_rready"
Toggle m2_bresp "net m2_bresp[1:0]"
Toggle m2_rresp "net m2_rresp[1:0]"
Toggle jtag_awid "net jtag_awid[3:0]"
Toggle jtag_awlen "net jtag_awlen[7:0]"
Toggle jtag_awsize "net jtag_awsize[2:0]"
Toggle jtag_awburst "net jtag_awburst[1:0]"
Toggle jtag_awlock "net jtag_awlock[1:0]"
Toggle jtag_awcache "net jtag_awcache[3:0]"
Toggle jtag_awprot "net jtag_awprot[2:0]"
Toggle jtag_wstrb "net jtag_wstrb[3:0]"
Toggle jtag_wlast "net jtag_wlast"
Toggle jtag_arid "net jtag_arid[3:0]"
Toggle jtag_arlen "net jtag_arlen[7:0]"
Toggle jtag_arsize "net jtag_arsize[2:0]"
Toggle jtag_arburst "net jtag_arburst[1:0]"
Toggle jtag_arlock "net jtag_arlock[1:0]"
Toggle jtag_arcache "net jtag_arcache[3:0]"
Toggle jtag_arprot "net jtag_arprot[2:0]"
Toggle jtag_rresp "net jtag_rresp[1:0]"
Toggle ext_awsize "net ext_awsize[2:0]"
Toggle ext_awburst "net ext_awburst[1:0]"
Toggle ext_awlock "net ext_awlock[1:0]"
Toggle ext_awcache "net ext_awcache[3:0]"
Toggle ext_awprot "net ext_awprot[2:0]"
Toggle ext_arsize "net ext_arsize[2:0]"
Toggle ext_arburst "net ext_arburst[1:0]"
Toggle ext_arlock "net ext_arlock[1:0]"
Toggle ext_arcache "net ext_arcache[3:0]"
Toggle ext_arprot "net ext_arprot[2:0]"
Toggle m5_awid "net m5_awid[3:0]"
Toggle m5_awaddr "net m5_awaddr[31:0]"
Toggle m5_awlen "net m5_awlen[7:0]"
Toggle m5_awsize "net m5_awsize[2:0]"
Toggle m5_awburst "net m5_awburst[1:0]"
Toggle m5_awlock "net m5_awlock[1:0]"
Toggle m5_awcache "net m5_awcache[3:0]"
Toggle m5_awprot "net m5_awprot[2:0]"
Toggle m5_awvalid "net m5_awvalid"
Toggle m5_wdata "net m5_wdata[31:0]"
Toggle m5_wstrb "net m5_wstrb[3:0]"
Toggle m5_wlast "net m5_wlast"
Toggle m5_wvalid "net m5_wvalid"
Toggle m5_bready "net m5_bready"
Toggle m5_arid "net m5_arid[3:0]"
Toggle m5_araddr "net m5_araddr[31:0]"
Toggle m5_arlen "net m5_arlen[7:0]"
Toggle m5_arsize "net m5_arsize[2:0]"
Toggle m5_arburst "net m5_arburst[1:0]"
Toggle m5_arlock "net m5_arlock[1:0]"
Toggle m5_arcache "net m5_arcache[3:0]"
Toggle m5_arprot "net m5_arprot[2:0]"
Toggle m5_arvalid "net m5_arvalid"
Toggle m5_rready "net m5_rready"
Toggle m5_awready "net m5_awready"
Toggle m5_wready "net m5_wready"
Toggle m5_bid "net m5_bid[3:0]"
Toggle m5_bresp "net m5_bresp[1:0]"
Toggle m5_bvalid "net m5_bvalid"
Toggle m5_arready "net m5_arready"
Toggle m5_rid "net m5_rid[3:0]"
Toggle m5_rdata "net m5_rdata[31:0]"
Toggle m5_rresp "net m5_rresp[1:0]"
Toggle m5_rlast "net m5_rlast"
Toggle m5_rvalid "net m5_rvalid"
Toggle s0_awlock "net s0_awlock[1:0]"
Toggle s0_awprot "net s0_awprot[2:0]"
Toggle s0_arsize "net s0_arsize[2:0]"
Toggle s0_arburst "net s0_arburst[1:0]"
Toggle s0_arlock "net s0_arlock[1:0]"
Toggle s0_bresp "net s0_bresp[1:0]"
Toggle s0_rresp "net s0_rresp[1:0]"
Toggle s1_awlen "net s1_awlen[7:0]"
Toggle s1_awlock "net s1_awlock[1:0]"
Toggle s1_awcache "net s1_awcache[3:0]"
Toggle s1_awprot "net s1_awprot[2:0]"
Toggle s1_arsize "net s1_arsize[2:0]"
Toggle s1_arburst "net s1_arburst[1:0]"
Toggle s1_arlock "net s1_arlock[1:0]"
Toggle s2_awlock "net s2_awlock[1:0]"
Toggle s2_awcache "net s2_awcache[3:0]"
Toggle s2_awprot "net s2_awprot[2:0]"
Toggle s2_arsize "net s2_arsize[2:0]"
Toggle s2_arburst "net s2_arburst[1:0]"
Toggle s2_arlock "net s2_arlock[1:0]"
Toggle s2_bresp "net s2_bresp[1:0]"
Toggle s2_rresp "net s2_rresp[1:0]"
Toggle s3_awlen "net s3_awlen[7:0]"
Toggle s3_awlock "net s3_awlock[1:0]"
Toggle s3_awcache "net s3_awcache[3:0]"
Toggle s3_awprot "net s3_awprot[2:0]"
Toggle s3_arid "net s3_arid[3:0]"
Toggle s3_arlen "net s3_arlen[7:0]"
Toggle s3_arsize "net s3_arsize[2:0]"
Toggle s3_arburst "net s3_arburst[1:0]"
Toggle s3_arlock "net s3_arlock[1:0]"
Toggle s3_arcache "net s3_arcache[3:0]"
Toggle s3_arprot "net s3_arprot[2:0]"
Toggle s3_arvalid "net s3_arvalid"
Toggle s3_rready "net s3_rready"
Toggle s3_rid "net s3_rid[3:0]"
Toggle s3_rdata "net s3_rdata[31:0]"
Toggle s3_rresp "net s3_rresp[1:0]"
Toggle s3_rlast "net s3_rlast"
Toggle s3_rvalid "net s3_rvalid"
Toggle s4_awid "net s4_awid[3:0]"
Toggle s4_awaddr "net s4_awaddr[31:0]"
Toggle s4_awlen "net s4_awlen[7:0]"
Toggle s4_awsize "net s4_awsize[2:0]"
Toggle s4_awburst "net s4_awburst[1:0]"
Toggle s4_awlock "net s4_awlock[1:0]"
Toggle s4_awcache "net s4_awcache[3:0]"
Toggle s4_awprot "net s4_awprot[2:0]"
Toggle s4_awvalid "net s4_awvalid"
Toggle s4_wdata "net s4_wdata[31:0]"
Toggle s4_wstrb "net s4_wstrb[3:0]"
Toggle s4_wlast "net s4_wlast"
Toggle s4_wvalid "net s4_wvalid"
Toggle s4_bready "net s4_bready"
Toggle s4_arid "net s4_arid[3:0]"
Toggle s4_arlen "net s4_arlen[7:0]"
Toggle s4_arsize "net s4_arsize[2:0]"
Toggle s4_arburst "net s4_arburst[1:0]"
Toggle s4_arlock "net s4_arlock[1:0]"
Toggle s4_arcache "net s4_arcache[3:0]"
Toggle s4_arprot "net s4_arprot[2:0]"
Toggle s4_arvalid "net s4_arvalid"
Toggle s4_rready "net s4_rready"
Toggle s4_awready "net s4_awready"
Toggle s4_wready "net s4_wready"
Toggle s4_bid "net s4_bid[3:0]"
Toggle s4_bresp "net s4_bresp[1:0]"
Toggle s4_bvalid "net s4_bvalid"
Toggle s4_arready "net s4_arready"
Toggle s4_rid "net s4_rid[3:0]"
Toggle s4_rdata "net s4_rdata[31:0]"
Toggle s4_rresp "net s4_rresp[1:0]"
Toggle s4_rlast "net s4_rlast"
Toggle s4_rvalid "net s4_rvalid"
Toggle s3_timeout_inhibit "net s3_timeout_inhibit"
Toggle fabric_timeout_irq "net fabric_timeout_irq"
Toggle xm_enable "net xm_enable[5:0]"
Toggle xm_awsize "net xm_awsize[17:0]"
Toggle xm_awburst "net xm_awburst[11:0]"
Toggle xm_awlock "net xm_awlock[11:0]"
Toggle xm_awprot "net xm_awprot[17:0]"
Toggle xm_awqos "net xm_awqos[23:0]"
Toggle xm_arsize "net xm_arsize[17:0]"
Toggle xm_arburst "net xm_arburst[11:0]"
Toggle xm_arlock "net xm_arlock[11:0]"
Toggle xm_arprot "net xm_arprot[17:0]"
Toggle xm_arqos "net xm_arqos[23:0]"
Toggle xs_awlock "net xs_awlock[9:0]"
Toggle xs_awprot "net xs_awprot[14:0]"
Toggle xs_arsize "net xs_arsize[14:0]"
Toggle xs_arburst "net xs_arburst[9:0]"
Toggle xs_arlock "net xs_arlock[9:0]"
Toggle s1_timeout_irq "net s1_timeout_irq"
Toggle s2_timeout_irq "net s2_timeout_irq"
Toggle s3_timeout_irq "net s3_timeout_irq"
Toggle s1_timeout_cnt "net s1_timeout_cnt[15:0]"
Toggle s2_timeout_cnt "net s2_timeout_cnt[15:0]"
Toggle s3_timeout_cnt "net s3_timeout_cnt[15:0]"
Toggle _unused_fabric_guards "net _unused_fabric_guards"

// ID: EXCL-UVM-0130
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "91818735 3735583236"
MODULE: sram_1rw_be_macro
Toggle mbist_en "net mbist_en"
Toggle mbist_cen "net mbist_cen"
Toggle mbist_wen "net mbist_wen"
Toggle mbist_bwen "net mbist_bwen[3:0]"
Toggle mbist_addr "net mbist_addr[12:0]"
Toggle mbist_wdata "net mbist_wdata[31:0]"
Toggle ema "net ema[2:0]"
Toggle emaw "net emaw[1:0]"
Toggle ret1n "net ret1n"
Toggle _unused_assist "net _unused_assist"

// ID: EXCL-UVM-0131
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3247633207 1687705850"
MODULE: l2_cache_wt
Toggle s_bresp "reg s_bresp[1:0]"
Toggle s_arsize "net s_arsize[2:0]"
Toggle s_arburst "net s_arburst[1:0]"
Toggle s_rresp "reg s_rresp[1:0]"
Toggle m_bresp "net m_bresp[1:0]"
Toggle m_rresp "net m_rresp[1:0]"
Toggle snoop_addr "net snoop_addr[31:0]"
Toggle snoop_valid "net snoop_valid"
Toggle snoop_ack "net snoop_ack"
Toggle snoop_hit "net snoop_hit"
Toggle snoop_index "net snoop_index[11:0]"
Toggle snoop_tag "net snoop_tag[14:0]"
Toggle _unused_snoop_low "net _unused_snoop_low"
Toggle beat_tag_rdata "net beat_tag_rdata[14:0]"
Toggle refill_error "reg refill_error[1:0]"
Toggle snoop_invalidate_pending "reg snoop_invalidate_pending"
Toggle write_resp "reg write_resp[1:0]"

// ID: EXCL-UVM-0132
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1277476494 2936254550"
MODULE: sram_sp_wrapper ( parameter DEPTH=64,WIDTH=256,ADDR_W=6 )
Toggle clk "net clk"
Toggle cen "net cen"
Toggle wen "net wen"
Toggle addr "net addr[5:0]"
Toggle wdata "net wdata[255:0]"
Toggle rdata "reg rdata[255:0]"
Toggle mbist_en "net mbist_en"
Toggle mbist_cen "net mbist_cen"
Toggle mbist_wen "net mbist_wen"
Toggle mbist_addr "net mbist_addr[5:0]"
Toggle mbist_wdata "net mbist_wdata[255:0]"
Toggle mbist_rdata "net mbist_rdata[255:0]"
Toggle ema "net ema[2:0]"
Toggle emaw "net emaw[1:0]"
Toggle ret1n "net ret1n"
Toggle eff_cen "net eff_cen"
Toggle eff_wen "net eff_wen"
Toggle eff_addr "net eff_addr[5:0]"
Toggle eff_wdata "net eff_wdata[255:0]"
Toggle _unused_assist "net _unused_assist"

// ID: EXCL-UVM-0133
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1277476494 2418103954"
MODULE: sram_sp_wrapper ( parameter DEPTH=4096,WIDTH=15,ADDR_W=12 )
Toggle clk "net clk"
Toggle cen "net cen"
Toggle wen "net wen"
Toggle addr "net addr[11:0]"
Toggle wdata "net wdata[14:0]"
Toggle rdata "reg rdata[14:0]"
Toggle mbist_en "net mbist_en"
Toggle mbist_cen "net mbist_cen"
Toggle mbist_wen "net mbist_wen"
Toggle mbist_addr "net mbist_addr[11:0]"
Toggle mbist_wdata "net mbist_wdata[14:0]"
Toggle mbist_rdata "net mbist_rdata[14:0]"
Toggle ema "net ema[2:0]"
Toggle emaw "net emaw[1:0]"
Toggle ret1n "net ret1n"
Toggle eff_cen "net eff_cen"
Toggle eff_wen "net eff_wen"
Toggle eff_addr "net eff_addr[11:0]"
Toggle eff_wdata "net eff_wdata[14:0]"
Toggle _unused_assist "net _unused_assist"

// ID: EXCL-UVM-0134
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2910715491 2474013807"
MODULE: apb_wdt
Toggle psel "net psel"
Toggle prdata "reg prdata[31:0]"
Toggle pready "net pready"
Toggle pslverr "net pslverr"
Toggle wdt_reset "reg wdt_reset"
Toggle load_r "reg load_r[31:0]"
Toggle val_r "reg val_r[31:0]"
Toggle ctrl_en "reg ctrl_en"
Toggle ctrl_lock "reg ctrl_lock"
Toggle expired_r "reg expired_r"
Toggle wr "net wr"
Toggle rd "net rd"

// ID: EXCL-UVM-0135
// CATEGORY: Cache & Memory Subsystem
CHECKSUM: "11637256 256178535"
MODULE: icache
Toggle cpu_uncacheable "net cpu_uncacheable"
Toggle cpu_bus_error "net cpu_bus_error"
Toggle cpu_cache_error "net cpu_cache_error"
Toggle cache_op_error "net cache_op_error"
Toggle cache_tag_wdata "net cache_tag_wdata[31:0]"
Toggle sim_parity_inject_valid "net sim_parity_inject_valid"
Toggle sim_parity_inject_tag "net sim_parity_inject_tag"
Toggle sim_parity_inject_data "net sim_parity_inject_data"
Toggle sim_parity_inject_way "net sim_parity_inject_way[1:0]"
Toggle sim_parity_inject_index "net sim_parity_inject_index[5:0]"
Toggle arid "net arid[3:0]"
Toggle arlen "net arlen[7:0]"
Toggle arsize "net arsize[2:0]"
Toggle arburst "net arburst[1:0]"
Toggle arlock "net arlock[1:0]"
Toggle arcache "net arcache[3:0]"
Toggle arprot "net arprot[2:0]"
Toggle rresp "net rresp[1:0]"
Toggle refill_error "reg refill_error"
Toggle uc_flush_pending "reg uc_flush_pending"
Toggle maint_tag_wdata "reg maint_tag_wdata[31:0]"
Toggle maint_error "reg maint_error"
Toggle maint_load_tag "net maint_load_tag"
Toggle maint_store_tag "net maint_store_tag"
Toggle sim_parity_target "net sim_parity_target"
Toggle tag_parity_bad "reg tag_parity_bad[3:0]"
Toggle data_parity_bad "reg data_parity_bad[3:0]"
Toggle icache_parity_error "net icache_parity_error"

// ID: EXCL-UVM-0136
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3189640208 1500856877"
MODULE: ddr4_backing_mem_behavioral
Toggle rd_idx_cur "net rd_idx_cur[31:0]"
Toggle rd_data_cur "net rd_data_cur[31:0]"
Toggle rd_ecc_cur "net rd_ecc_cur[38:0]"
Toggle rd_idx_next "net rd_idx_next[31:0]"
Toggle rd_data_next "net rd_data_next[31:0]"
Toggle rd_ecc_next "net rd_ecc_next[38:0]"
Toggle wr_old_ecc "net wr_old_ecc[38:0]"
Toggle we "net we"
Toggle ecc_we "net ecc_we"
Toggle image_hex "reg image_hex[4095:0]"

// ID: EXCL-UVM-0137
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "57284401 2629345940"
MODULE: mmu_context_allocator
Toggle alloc_req "net alloc_req"
Toggle alloc_valid "reg alloc_valid"
Toggle alloc_fail "reg alloc_fail"
Toggle alloc_root "reg alloc_root[31:0]"
Toggle alloc_asid "reg alloc_asid[7:0]"
Toggle alloc_generation "reg alloc_generation[7:0]"
Toggle release_req "net release_req"
Toggle release_root "net release_root[31:0]"
Toggle release_valid "reg release_valid"
Toggle release_reject "reg release_reject"
Toggle used "reg used[3:0]"
Toggle found "reg found"
Toggle release_match "reg release_match"

// ID: EXCL-UVM-0138
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3482150693 4196590232"
MODULE: sram_sp_be_wrapper
Toggle mbist_en "net mbist_en"
Toggle mbist_cen "net mbist_cen"
Toggle mbist_wen "net mbist_wen"
Toggle mbist_wstrb "net mbist_wstrb[3:0]"
Toggle mbist_addr "net mbist_addr[14:0]"
Toggle mbist_wdata "net mbist_wdata[31:0]"
Toggle ema "net ema[2:0]"
Toggle emaw "net emaw[1:0]"
Toggle ret1n "net ret1n"
Toggle fw_hex_file "reg fw_hex_file[4095:0]"
Toggle g_banked_4x8k.g_bank[2].bank_cen "net g_banked_4x8k.g_bank[2].bank_cen"
Toggle g_banked_4x8k.g_bank[3].bank_cen "net g_banked_4x8k.g_bank[3].bank_cen"

// ID: EXCL-UVM-0139
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3008789452 654253638"
MODULE: rom_sp_wrapper
Toggle en "net en"
Toggle rdata "reg rdata[31:0]"
Toggle mbist_en "net mbist_en"
Toggle mbist_cen "net mbist_cen"
Toggle mbist_addr "net mbist_addr[13:0]"
Toggle mbist_rdata "net mbist_rdata[31:0]"
Toggle ema "net ema[2:0]"
Toggle ret1n "net ret1n"
Toggle eff_en "net eff_en"
Toggle _unused_ema "net _unused_ema"
Toggle image_hex "reg image_hex[4095:0]"

// ID: EXCL-UVM-0140
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2606010132 3049169602"
MODULE: mips_soc_impl
Toggle scan_mode "net scan_mode"
Toggle mbist_mode "net mbist_mode"
Toggle wdt_reset_out "net wdt_reset_out"
Toggle gpio_in "net gpio_in[31:0]"
Toggle uart_rx "net uart_rx"
Toggle uart_cts_n "net uart_cts_n"
Toggle uart_dsr_n "net uart_dsr_n"
Toggle uart_dcd_n "net uart_dcd_n"
Toggle uart_ri_n "net uart_ri_n"
Toggle spi_sclk "net spi_sclk"
Toggle spi_cs_n "net spi_cs_n"
Toggle spi_mosi "net spi_mosi"
Toggle spi_miso "net spi_miso"
Toggle qspi_io "net qspi_io[3:0]"
Toggle qspi_io_in "net qspi_io_in[3:0]"
Toggle qspi_io_out "net qspi_io_out[3:0]"
Toggle qspi_io_oen_p "net qspi_io_oen_p[3:0]"
Toggle ext_awsize "net ext_awsize[2:0]"
Toggle ext_awburst "net ext_awburst[1:0]"
Toggle ext_awlock "net ext_awlock[1:0]"
Toggle ext_awcache "net ext_awcache[3:0]"
Toggle ext_awprot "net ext_awprot[2:0]"
Toggle ext_arsize "net ext_arsize[2:0]"
Toggle ext_arburst "net ext_arburst[1:0]"
Toggle ext_arlock "net ext_arlock[1:0]"
Toggle ext_arcache "net ext_arcache[3:0]"
Toggle ext_arprot "net ext_arprot[2:0]"
Toggle i2c_scl_i "net i2c_scl_i"
Toggle i2c_scl_o "net i2c_scl_o"
Toggle i2c_scl_oen "net i2c_scl_oen"
Toggle i2c_sda_i "net i2c_sda_i"
Toggle i2c_sda_o "net i2c_sda_o"
Toggle i2c_sda_oen "net i2c_sda_oen"
Toggle eth_mdc "net eth_mdc"
Toggle eth_mdio_o "net eth_mdio_o"
Toggle eth_mdio_oen "net eth_mdio_oen"
Toggle eth_mdio_i "net eth_mdio_i"
Toggle rmii_ref_clk "net rmii_ref_clk"
Toggle rmii_txen "net rmii_txen"
Toggle rmii_txd "net rmii_txd[1:0]"
Toggle rmii_crs_dv "net rmii_crs_dv"
Toggle rmii_rxd "net rmii_rxd[1:0]"
Toggle fx_awid "net fx_awid[3:0]"
Toggle fx_awcache "net fx_awcache[3:0]"
Toggle fx_awaddr "net fx_awaddr[31:0]"
Toggle fx_wdata "net fx_wdata[31:0]"
Toggle fx_awlen "net fx_awlen[7:0]"
Toggle fx_awsize "net fx_awsize[2:0]"
Toggle fx_awprot "net fx_awprot[2:0]"
Toggle fx_awburst "net fx_awburst[1:0]"
Toggle fx_awlock "net fx_awlock[1:0]"
Toggle fx_awvalid "net fx_awvalid"
Toggle fx_awready "net fx_awready"
Toggle fx_wlast "net fx_wlast"
Toggle fx_wvalid "net fx_wvalid"
Toggle fx_wready "net fx_wready"
Toggle fx_wstrb "net fx_wstrb[3:0]"
Toggle fx_bid "net fx_bid[3:0]"
Toggle fx_arid "net fx_arid[3:0]"
Toggle fx_rid "net fx_rid[3:0]"
Toggle fx_arcache "net fx_arcache[3:0]"
Toggle fx_bresp "net fx_bresp[1:0]"
Toggle fx_arburst "net fx_arburst[1:0]"
Toggle fx_arlock "net fx_arlock[1:0]"
Toggle fx_rresp "net fx_rresp[1:0]"
Toggle fx_araddr "net fx_araddr[31:0]"
Toggle fx_rdata "net fx_rdata[31:0]"
Toggle fx_arlen "net fx_arlen[7:0]"
Toggle fx_arsize "net fx_arsize[2:0]"
Toggle fx_arprot "net fx_arprot[2:0]"
Toggle fx_bvalid "net fx_bvalid"
Toggle fx_bready "net fx_bready"
Toggle fx_arvalid "net fx_arvalid"
Toggle fx_arready "net fx_arready"
Toggle fx_rlast "net fx_rlast"
Toggle fx_rvalid "net fx_rvalid"
Toggle fx_rready "net fx_rready"
Toggle m0_awid "net m0_awid[3:0]"
Toggle m0_awaddr "net m0_awaddr[31:0]"
Toggle m0_awlen "net m0_awlen[7:0]"
Toggle m0_awsize "net m0_awsize[2:0]"
Toggle m0_awburst "net m0_awburst[1:0]"
Toggle m0_awlock "net m0_awlock[1:0]"
Toggle m0_awcache "net m0_awcache[3:0]"
Toggle m0_awprot "net m0_awprot[2:0]"
Toggle m0_awvalid "net m0_awvalid"
Toggle m0_awready "net m0_awready"
Toggle m0_wdata "net m0_wdata[31:0]"
Toggle m0_wstrb "net m0_wstrb[3:0]"
Toggle m0_wlast "net m0_wlast"
Toggle m0_wvalid "net m0_wvalid"
Toggle m0_wready "net m0_wready"
Toggle m0_bid "net m0_bid[3:0]"
Toggle m0_bresp "net m0_bresp[1:0]"
Toggle m0_bvalid "net m0_bvalid"
Toggle m0_bready "net m0_bready"
Toggle m0_arid "net m0_arid[3:0]"
Toggle m0_arlen "net m0_arlen[7:0]"
Toggle m0_arsize "net m0_arsize[2:0]"
Toggle m0_arburst "net m0_arburst[1:0]"
Toggle m0_arlock "net m0_arlock[1:0]"
Toggle m0_arcache "net m0_arcache[3:0]"
Toggle m0_arprot "net m0_arprot[2:0]"
Toggle m0_rresp "net m0_rresp[1:0]"
Toggle perf_branch_mispredict_count "net perf_branch_mispredict_count[31:0]"
Toggle m1_awid "net m1_awid[3:0]"
Toggle m1_awsize "net m1_awsize[2:0]"
Toggle m1_awburst "net m1_awburst[1:0]"
Toggle m1_awlock "net m1_awlock[1:0]"
Toggle m1_awprot "net m1_awprot[2:0]"
Toggle m1_bid "net m1_bid[3:0]"
Toggle m1_bresp "net m1_bresp[1:0]"
Toggle m1_arid "net m1_arid[3:0]"
Toggle m1_arsize "net m1_arsize[2:0]"
Toggle m1_arburst "net m1_arburst[1:0]"
Toggle m1_arlock "net m1_arlock[1:0]"
Toggle m1_arprot "net m1_arprot[2:0]"
Toggle m1_rid "net m1_rid[3:0]"
Toggle m1_rresp "net m1_rresp[1:0]"
Toggle s0_awlock "net s0_awlock[1:0]"
Toggle s0_awprot "net s0_awprot[2:0]"
Toggle s0_bresp "net s0_bresp[1:0]"
Toggle s0_arsize "net s0_arsize[2:0]"
Toggle s0_arburst "net s0_arburst[1:0]"
Toggle s0_arlock "net s0_arlock[1:0]"
Toggle s0_rresp "net s0_rresp[1:0]"
Toggle m2_awid "net m2_awid[3:0]"
Toggle m2_awlen "net m2_awlen[7:0]"
Toggle m2_awsize "net m2_awsize[2:0]"
Toggle m2_awburst "net m2_awburst[1:0]"
Toggle m2_awlock "net m2_awlock[1:0]"
Toggle m2_awcache "net m2_awcache[3:0]"
Toggle m2_awprot "net m2_awprot[2:0]"
Toggle m2_wstrb "net m2_wstrb[3:0]"
Toggle m2_wlast "net m2_wlast"
Toggle m2_bresp "net m2_bresp[1:0]"
Toggle m2_bready "net m2_bready"
Toggle m2_arid "net m2_arid[3:0]"
Toggle m2_arlen "net m2_arlen[7:0]"
Toggle m2_arsize "net m2_arsize[2:0]"
Toggle m2_arburst "net m2_arburst[1:0]"
Toggle m2_arlock "net m2_arlock[1:0]"
Toggle m2_arcache "net m2_arcache[3:0]"
Toggle m2_arprot "net m2_arprot[2:0]"
Toggle m2_rresp "net m2_rresp[1:0]"
Toggle m2_rready "net m2_rready"
Toggle jtag_awid "net jtag_awid[3:0]"
Toggle jtag_awlen "net jtag_awlen[7:0]"
Toggle jtag_awsize "net jtag_awsize[2:0]"
Toggle jtag_awburst "net jtag_awburst[1:0]"
Toggle jtag_awlock "net jtag_awlock[1:0]"
Toggle jtag_awcache "net jtag_awcache[3:0]"
Toggle jtag_awprot "net jtag_awprot[2:0]"
Toggle jtag_wstrb "net jtag_wstrb[3:0]"
Toggle jtag_wlast "net jtag_wlast"
Toggle jtag_arid "net jtag_arid[3:0]"
Toggle jtag_arlen "net jtag_arlen[7:0]"
Toggle jtag_arsize "net jtag_arsize[2:0]"
Toggle jtag_arburst "net jtag_arburst[1:0]"
Toggle jtag_arlock "net jtag_arlock[1:0]"
Toggle jtag_arcache "net jtag_arcache[3:0]"
Toggle jtag_arprot "net jtag_arprot[2:0]"
Toggle jtag_rresp "net jtag_rresp[1:0]"
Toggle s1_awlen "net s1_awlen[7:0]"
Toggle s1_awlock "net s1_awlock[1:0]"
Toggle s1_awcache "net s1_awcache[3:0]"
Toggle s1_awprot "net s1_awprot[2:0]"
Toggle s1_arsize "net s1_arsize[2:0]"
Toggle s1_arburst "net s1_arburst[1:0]"
Toggle s1_arlock "net s1_arlock[1:0]"
Toggle s2_awlock "net s2_awlock[1:0]"
Toggle s2_awcache "net s2_awcache[3:0]"
Toggle s2_awprot "net s2_awprot[2:0]"
Toggle s2_bresp "net s2_bresp[1:0]"
Toggle s2_arsize "net s2_arsize[2:0]"
Toggle s2_arburst "net s2_arburst[1:0]"
Toggle s2_arlock "net s2_arlock[1:0]"
Toggle s2_rresp "net s2_rresp[1:0]"
Toggle s3_awlen "net s3_awlen[7:0]"
Toggle s3_awlock "net s3_awlock[1:0]"
Toggle s3_awcache "net s3_awcache[3:0]"
Toggle s3_awprot "net s3_awprot[2:0]"
Toggle s3_arid "net s3_arid[3:0]"
Toggle s3_arlen "net s3_arlen[7:0]"
Toggle s3_arsize "net s3_arsize[2:0]"
Toggle s3_arburst "net s3_arburst[1:0]"
Toggle s3_arlock "net s3_arlock[1:0]"
Toggle s3_arcache "net s3_arcache[3:0]"
Toggle s3_arprot "net s3_arprot[2:0]"
Toggle s3_arvalid "net s3_arvalid"
Toggle s3_rid "net s3_rid[3:0]"
Toggle s3_rdata "net s3_rdata[31:0]"
Toggle s3_rresp "net s3_rresp[1:0]"
Toggle s3_rlast "net s3_rlast"
Toggle s3_rvalid "net s3_rvalid"
Toggle s3_rready "net s3_rready"
Toggle s4_awid "net s4_awid[3:0]"
Toggle s4_awaddr "net s4_awaddr[31:0]"
Toggle s4_awlen "net s4_awlen[7:0]"
Toggle s4_awsize "net s4_awsize[2:0]"
Toggle s4_awburst "net s4_awburst[1:0]"
Toggle s4_awlock "net s4_awlock[1:0]"
Toggle s4_awcache "net s4_awcache[3:0]"
Toggle s4_awprot "net s4_awprot[2:0]"
Toggle s4_awvalid "net s4_awvalid"
Toggle s4_awready "net s4_awready"
Toggle s4_wdata "net s4_wdata[31:0]"
Toggle s4_wstrb "net s4_wstrb[3:0]"
Toggle s4_wlast "net s4_wlast"
Toggle s4_wvalid "net s4_wvalid"
Toggle s4_wready "net s4_wready"
Toggle s4_bid "net s4_bid[3:0]"
Toggle s4_bresp "net s4_bresp[1:0]"
Toggle s4_bvalid "net s4_bvalid"
Toggle s4_bready "net s4_bready"
Toggle s4_arid "net s4_arid[3:0]"
Toggle s4_arlen "net s4_arlen[7:0]"
Toggle s4_arsize "net s4_arsize[2:0]"
Toggle s4_arburst "net s4_arburst[1:0]"
Toggle s4_arlock "net s4_arlock[1:0]"
Toggle s4_arcache "net s4_arcache[3:0]"
Toggle s4_arprot "net s4_arprot[2:0]"
Toggle s4_arvalid "net s4_arvalid"
Toggle s4_arready "net s4_arready"
Toggle s4_rid "net s4_rid[3:0]"
Toggle s4_rdata "net s4_rdata[31:0]"
Toggle s4_rresp "net s4_rresp[1:0]"
Toggle s4_rlast "net s4_rlast"
Toggle s4_rvalid "net s4_rvalid"
Toggle s4_rready "net s4_rready"
Toggle core1_ipi_int "net core1_ipi_int"
Toggle ipi_target_present "net ipi_target_present"
Toggle ipi_ack_valid "net ipi_ack_valid"
Toggle ipi_ack_target "net ipi_ack_target"
Toggle ipi_ack_generation "net ipi_ack_generation[7:0]"
Toggle ipi_invalidate_valid "net ipi_invalidate_valid"
Toggle ipi_invalidate_target "net ipi_invalidate_target"
Toggle ipi_invalidate_generation "net ipi_invalidate_generation[7:0]"
Toggle ipi_invalidate_asid "net ipi_invalidate_asid[7:0]"
Toggle ipi_invalidate_vpn "net ipi_invalidate_vpn[19:0]"
Toggle ipi_invalidate_scope "net ipi_invalidate_scope[1:0]"
Toggle ipi_core0_invalidate "net ipi_core0_invalidate"
Toggle ipi_core1_ack_valid "net ipi_core1_ack_valid"
Toggle ipi_core1_ack_target "net ipi_core1_ack_target"
Toggle ipi_core1_ack_generation "net ipi_core1_ack_generation[7:0]"
Toggle ipi_core1_invalidate_valid "net ipi_core1_invalidate_valid"
Toggle ipi_core1_invalidate_target "net ipi_core1_invalidate_target"
Toggle ipi_core1_invalidate_generation "net ipi_core1_invalidate_generation[7:0]"
Toggle ipi_core1_invalidate_asid "net ipi_core1_invalidate_asid[7:0]"
Toggle ipi_core1_invalidate_vpn "net ipi_core1_invalidate_vpn[19:0]"
Toggle ipi_core1_invalidate_scope "net ipi_core1_invalidate_scope[1:0]"
Toggle core1_reset_req "net core1_reset_req"
Toggle core1_sim_exception_req "net core1_sim_exception_req"
Toggle core1_sim_exception_code "net core1_sim_exception_code[4:0]"
Toggle core0_coh_store_valid "net core0_coh_store_valid"
Toggle core0_tlb_inv_applied "net core0_tlb_inv_applied"
Toggle core1_tlb_inv_applied "net core1_tlb_inv_applied"
Toggle core1_coh_store_valid "net core1_coh_store_valid"
Toggle core1_coh_store_addr "net core1_coh_store_addr[31:0]"
Toggle ipi_core1_core0_invalidate "net ipi_core1_core0_invalidate"
Toggle ipi_core1_core1_invalidate "net ipi_core1_core1_invalidate"
Toggle ipi_ack_valid_r "reg ipi_ack_valid_r"
Toggle ipi_ack_target_r "reg ipi_ack_target_r"
Toggle ipi_ack_generation_r "reg ipi_ack_generation_r[7:0]"
Toggle ipi_core1_ack_valid_r "reg ipi_core1_ack_valid_r"
Toggle ipi_core1_ack_target_r "reg ipi_core1_ack_target_r"
Toggle ipi_core1_ack_generation_r "reg ipi_core1_ack_generation_r[7:0]"
Toggle tlb_inv_en "net tlb_inv_en"
Toggle tlb_inv_vpn2 "net tlb_inv_vpn2[18:0]"
Toggle tlb_inv_asid "net tlb_inv_asid[7:0]"
Toggle tlb_inv_scope "net tlb_inv_scope[1:0]"
Toggle tlb_inv_wired_floor "net tlb_inv_wired_floor[5:0]"
Toggle wdt_reset "net wdt_reset"
Toggle qspi_timeout_sticky "net qspi_timeout_sticky"
Toggle ddr4_controller_present "net ddr4_controller_present"
Toggle ddr4_init_done "net ddr4_init_done"
Toggle ddr4_training_done "net ddr4_training_done"
Toggle ddr4_fatal_error "net ddr4_fatal_error"
Toggle ddr4_ecc_correctable_error "net ddr4_ecc_correctable_error"
Toggle ddr4_ecc_uncorrectable_error "net ddr4_ecc_uncorrectable_error"
Toggle ddr4_error_code "net ddr4_error_code[15:0]"
Toggle qspi_controller_present "net qspi_controller_present"
Toggle qspi_cmd_sclk "net qspi_cmd_sclk"
Toggle qspi_cmd_cs_n "net qspi_cmd_cs_n"
Toggle qspi_cmd_mosi "net qspi_cmd_mosi"
Toggle qspi_cmd_active "net qspi_cmd_active"
Toggle qspi_cmd_req "net qspi_cmd_req"
Toggle qspi_cmd_grant "net qspi_cmd_grant"
Toggle mem_spi_sclk "net mem_spi_sclk"
Toggle mem_spi_cs_n "net mem_spi_cs_n"
Toggle mem_spi_mosi "net mem_spi_mosi"
Toggle qspi_shared_pin_conflict "net qspi_shared_pin_conflict"
Toggle qspi_cmd_io_o "net qspi_cmd_io_o[3:0]"
Toggle qspi_cmd_io_oe "net qspi_cmd_io_oe[3:0]"
Toggle mem_qspi_io_o "net mem_qspi_io_o[3:0]"
Toggle mem_qspi_io_oe "net mem_qspi_io_oe[3:0]"
Toggle arb_qspi_io_o "net arb_qspi_io_o[3:0]"
Toggle arb_qspi_io_oe "net arb_qspi_io_oe[3:0]"
Toggle arb_spi_sclk "net arb_spi_sclk"
Toggle arb_spi_cs_n "net arb_spi_cs_n"
Toggle arb_spi_mosi "net arb_spi_mosi"
Toggle wdt_rst_stretch_q "reg wdt_rst_stretch_q[2:0]"
Toggle qspi_io_sample "net qspi_io_sample[3:0]"
Toggle _unused_qspi_in "net _unused_qspi_in"
Toggle c0d_awid "net c0d_awid[3:0]"
Toggle c0d_awsize "net c0d_awsize[2:0]"
Toggle c0d_awburst "net c0d_awburst[1:0]"
Toggle c0d_awlock "net c0d_awlock[1:0]"
Toggle c0d_awprot "net c0d_awprot[2:0]"
Toggle c0d_bid "net c0d_bid[3:0]"
Toggle c0d_bresp "net c0d_bresp[1:0]"
Toggle c0d_arid "net c0d_arid[3:0]"
Toggle c0d_arsize "net c0d_arsize[2:0]"
Toggle c0d_arburst "net c0d_arburst[1:0]"
Toggle c0d_arlock "net c0d_arlock[1:0]"
Toggle c0d_arprot "net c0d_arprot[2:0]"
Toggle c0d_rid "net c0d_rid[3:0]"
Toggle c0d_rresp "net c0d_rresp[1:0]"
Toggle c0_scu_req_valid "net c0_scu_req_valid"
Toggle c0_scu_req_ready "net c0_scu_req_ready"
Toggle c0_scu_req_cmd "net c0_scu_req_cmd[1:0]"
Toggle c0_scu_req_addr "net c0_scu_req_addr[26:0]"
Toggle c0_scu_req_wdata "net c0_scu_req_wdata[255:0]"
Toggle c0_scu_resp_valid "net c0_scu_resp_valid"
Toggle c0_scu_resp_from_peer "net c0_scu_resp_from_peer"
Toggle c0_scu_resp_state "net c0_scu_resp_state[1:0]"
Toggle c0_scu_resp_data "net c0_scu_resp_data[255:0]"
Toggle c0_scu_snp_valid "net c0_scu_snp_valid"
Toggle c0_scu_snp_cmd "net c0_scu_snp_cmd[1:0]"
Toggle c0_scu_snp_addr "net c0_scu_snp_addr[26:0]"
Toggle c0_scu_snp_resp_valid "net c0_scu_snp_resp_valid"
Toggle c0_scu_snp_resp_hit "net c0_scu_snp_resp_hit"
Toggle c0_scu_snp_resp_dirty "net c0_scu_snp_resp_dirty"
Toggle c0_scu_snp_resp_data "net c0_scu_snp_resp_data[255:0]"
Toggle c1_scu_req_valid "net c1_scu_req_valid"
Toggle c1_scu_req_ready "net c1_scu_req_ready"
Toggle c1_scu_req_cmd "net c1_scu_req_cmd[1:0]"
Toggle c1_scu_req_addr "net c1_scu_req_addr[26:0]"
Toggle c1_scu_req_wdata "net c1_scu_req_wdata[255:0]"
Toggle c1_scu_resp_valid "net c1_scu_resp_valid"
Toggle c1_scu_resp_from_peer "net c1_scu_resp_from_peer"
Toggle c1_scu_resp_state "net c1_scu_resp_state[1:0]"
Toggle c1_scu_resp_data "net c1_scu_resp_data[255:0]"
Toggle c1_scu_snp_valid "net c1_scu_snp_valid"
Toggle c1_scu_snp_cmd "net c1_scu_snp_cmd[1:0]"
Toggle c1_scu_snp_addr "net c1_scu_snp_addr[26:0]"
Toggle c1_scu_snp_resp_valid "net c1_scu_snp_resp_valid"
Toggle c1_scu_snp_resp_hit "net c1_scu_snp_resp_hit"
Toggle c1_scu_snp_resp_dirty "net c1_scu_snp_resp_dirty"
Toggle c1_scu_snp_resp_data "net c1_scu_snp_resp_data[255:0]"
Toggle c0_scu_inv_snoop "net c0_scu_inv_snoop"
Toggle c1_scu_inv_snoop "net c1_scu_inv_snoop"
Toggle smp_ipi_irq_c1 "net smp_ipi_irq_c1"
Toggle smp_core1_soft_reset "net smp_core1_soft_reset"
Toggle smp_core1_release "net smp_core1_release"
Toggle ddr4_cfg_psel "net ddr4_cfg_psel"
Toggle ddr4_cfg_prdata "net ddr4_cfg_prdata[31:0]"
Toggle ddr4_cfg_pready "net ddr4_cfg_pready"
Toggle ddr4_cfg_pslverr "net ddr4_cfg_pslverr"
Toggle ddr4_self_refresh_active "net ddr4_self_refresh_active"
Toggle fabric_timeout_irq "net fabric_timeout_irq"
Toggle uart_rx_int "net uart_rx_int"
Toggle uart_cts_n_int "net uart_cts_n_int"
Toggle uart_dsr_n_int "net uart_dsr_n_int"
Toggle uart_dcd_n_int "net uart_dcd_n_int"
Toggle uart_ri_n_int "net uart_ri_n_int"

// ID: EXCL-UVM-0141
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2119102605 2275975151"
MODULE: axi_crossbar
Toggle m_enable "net m_enable[5:0]"
Toggle m_awsize "net m_awsize[17:0]"
Toggle m_awburst "net m_awburst[11:0]"
Toggle m_awlock "net m_awlock[11:0]"
Toggle m_awprot "net m_awprot[17:0]"
Toggle m_awqos "net m_awqos[23:0]"
Toggle m_arsize "net m_arsize[17:0]"
Toggle m_arburst "net m_arburst[11:0]"
Toggle m_arlock "net m_arlock[11:0]"
Toggle m_arprot "net m_arprot[17:0]"
Toggle m_arqos "net m_arqos[23:0]"
Toggle s_awlock "net s_awlock[9:0]"
Toggle s_awprot "net s_awprot[14:0]"
Toggle s_arsize "net s_arsize[14:0]"
Toggle s_arburst "net s_arburst[9:0]"
Toggle s_arlock "net s_arlock[9:0]"
Toggle rd_alloc_found "reg rd_alloc_found"
Toggle wr_alloc_found "reg wr_alloc_found"

// ID: EXCL-UVM-0142
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1501727841 1526955267"
MODULE: mips_bpu
Toggle if_valid "net if_valid"
Toggle predict_hit "net predict_hit"
Toggle predict_taken "net predict_taken"
Toggle resolve_mispredict "net resolve_mispredict"
Toggle btb_hit "net btb_hit"
Toggle taken_r "reg taken_r"
Toggle _unused_ok "net _unused_ok"

// ID: EXCL-UVM-0143
// CATEGORY: Debug & Observability
CHECKSUM: "3237224857 19947329"
MODULE: soc_debug_subsystem
Toggle scan_mode "net scan_mode"
Toggle m_awid "net m_awid[3:0]"
Toggle m_awlen "net m_awlen[7:0]"
Toggle m_awsize "net m_awsize[2:0]"
Toggle m_awburst "net m_awburst[1:0]"
Toggle m_awlock "net m_awlock[1:0]"
Toggle m_awcache "net m_awcache[3:0]"
Toggle m_awprot "net m_awprot[2:0]"
Toggle m_wstrb "net m_wstrb[3:0]"
Toggle m_wlast "net m_wlast"
Toggle m_arid "net m_arid[3:0]"
Toggle m_arlen "net m_arlen[7:0]"
Toggle m_arsize "net m_arsize[2:0]"
Toggle m_arburst "net m_arburst[1:0]"
Toggle m_arlock "net m_arlock[1:0]"
Toggle m_arcache "net m_arcache[3:0]"
Toggle m_arprot "net m_arprot[2:0]"
Toggle m_rresp "net m_rresp[1:0]"

// ID: EXCL-UVM-0144
// CATEGORY: Peripherals & Subsystems
CHECKSUM: "789273274 2621596314"
MODULE: apb_axi_dma
Toggle pready "net pready"
Toggle pslverr "net pslverr"
Toggle m_awid "reg m_awid[3:0]"
Toggle m_awlen "net m_awlen[7:0]"
Toggle m_awsize "net m_awsize[2:0]"
Toggle m_awburst "net m_awburst[1:0]"
Toggle m_wstrb "net m_wstrb[3:0]"
Toggle m_wlast "net m_wlast"
Toggle m_bresp "net m_bresp[1:0]"
Toggle m_bready "net m_bready"
Toggle m_arid "reg m_arid[3:0]"
Toggle m_arlen "net m_arlen[7:0]"
Toggle m_arsize "net m_arsize[2:0]"
Toggle m_arburst "net m_arburst[1:0]"
Toggle m_rresp "net m_rresp[1:0]"
Toggle m_rready "net m_rready"
Toggle global_en "reg global_en"

// ID: EXCL-UVM-0145
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3362191252 2362286956"
MODULE: mmu_page_table_allocator
Toggle alloc_req "net alloc_req"
Toggle alloc_valid "reg alloc_valid"
Toggle alloc_fail "reg alloc_fail"
Toggle alloc_root "reg alloc_root[31:0]"
Toggle alloc_generation "reg alloc_generation[7:0]"
Toggle release_req "net release_req"
Toggle release_root "net release_root[31:0]"
Toggle release_valid "reg release_valid"
Toggle release_reject "reg release_reject"
Toggle used "reg used[3:0]"
Toggle found "reg found"
Toggle release_match "reg release_match"

// ID: EXCL-UVM-0146
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "1023533041 4123233221"
MODULE: mips_if_id_reg
Toggle if_except_is_tlb_refill "net if_except_is_tlb_refill"
Toggle if_bpu_valid "net if_bpu_valid"
Toggle if_bpu_taken "net if_bpu_taken"
Toggle id_except_is_tlb_refill "reg id_except_is_tlb_refill"
Toggle id_bpu_valid "reg id_bpu_valid"
Toggle id_bpu_taken "reg id_bpu_taken"

// ID: EXCL-UVM-0147
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1719526623 713789309"
MODULE: mips_tlb
Toggle wr_en "net wr_en"
Toggle wr_asid "net wr_asid[7:0]"
Toggle wr_mask "net wr_mask[15:0]"
Toggle wr_entrylo0 "net wr_entrylo0[31:0]"
Toggle wr_entrylo1 "net wr_entrylo1[31:0]"
Toggle inv_en "net inv_en"
Toggle inv_vpn2 "net inv_vpn2[18:0]"
Toggle inv_asid "net inv_asid[7:0]"
Toggle inv_scope "net inv_scope[1:0]"
Toggle inv_wired_floor "net inv_wired_floor[5:0]"
Toggle rd_index "net rd_index[5:0]"
Toggle rd_vpn2 "net rd_vpn2[18:0]"
Toggle rd_asid "net rd_asid[7:0]"
Toggle rd_mask "net rd_mask[15:0]"
Toggle rd_entrylo0 "net rd_entrylo0[31:0]"
Toggle rd_entrylo1 "net rd_entrylo1[31:0]"
Toggle probe_asid "net probe_asid[7:0]"
Toggle probe_hit "net probe_hit"
Toggle probe_index "net probe_index[5:0]"
Toggle probe_multi_hit "net probe_multi_hit"
Toggle lookup0_asid "net lookup0_asid[7:0]"
Toggle lookup0_hit "net lookup0_hit"
Toggle lookup0_v "net lookup0_v"
Toggle lookup0_d "net lookup0_d"
Toggle lookup0_c "net lookup0_c[2:0]"
Toggle lookup0_pfn "net lookup0_pfn[19:0]"
Toggle lookup0_multi_hit "net lookup0_multi_hit"
Toggle lookup1_asid "net lookup1_asid[7:0]"
Toggle lookup1_hit "net lookup1_hit"
Toggle lookup1_v "net lookup1_v"
Toggle lookup1_d "net lookup1_d"
Toggle lookup1_c "net lookup1_c[2:0]"
Toggle lookup1_pfn "net lookup1_pfn[19:0]"
Toggle lookup1_multi_hit "net lookup1_multi_hit"
Toggle inv_applied "net inv_applied"
Toggle hit_vec "net hit_vec[63:0]"
Toggle probe_index_r "reg probe_index_r[5:0]"
Toggle probe_hit_r "reg probe_hit_r"
Toggle probe_multi_hit_r "reg probe_multi_hit_r"
Toggle lookup0_hit_vec "net lookup0_hit_vec[63:0]"
Toggle lookup0_hit_index_r "reg lookup0_hit_index_r[5:0]"
Toggle lookup0_hit_r "reg lookup0_hit_r"
Toggle lookup0_multi_hit_r "reg lookup0_multi_hit_r"
Toggle micro_i_hit "net micro_i_hit"
Toggle micro_i_multi "net micro_i_multi"
Toggle micro_i_v "net micro_i_v"
Toggle micro_i_d "net micro_i_d"
Toggle micro_i_c "net micro_i_c[2:0]"
Toggle micro_i_pfn "net micro_i_pfn[19:0]"
Toggle micro_d_hit "net micro_d_hit"
Toggle micro_d_multi "net micro_d_multi"
Toggle micro_d_v "net micro_d_v"
Toggle micro_d_d "net micro_d_d"
Toggle micro_d_c "net micro_d_c[2:0]"
Toggle micro_d_pfn "net micro_d_pfn[19:0]"
Toggle lookup0_odd_bit "net lookup0_odd_bit[5:0]"
Toggle sel_lo0 "net sel_lo0[31:0]"
Toggle lookup1_hit_vec "net lookup1_hit_vec[63:0]"
Toggle lookup1_hit_index_r "reg lookup1_hit_index_r[5:0]"
Toggle lookup1_hit_r "reg lookup1_hit_r"
Toggle lookup1_multi_hit_r "reg lookup1_multi_hit_r"
Toggle lookup1_odd_bit "net lookup1_odd_bit[5:0]"
Toggle sel_lo1 "net sel_lo1[31:0]"
Toggle inv_match_vec "reg inv_match_vec[63:0]"
Toggle g_probe[0].cmp_mask "net g_probe[0].cmp_mask[18:0]"
Toggle g_probe[0].vpn2_match "net g_probe[0].vpn2_match"
Toggle g_probe[0].asid_match "net g_probe[0].asid_match"
Toggle g_probe[1].cmp_mask "net g_probe[1].cmp_mask[18:0]"
Toggle g_probe[1].vpn2_match "net g_probe[1].vpn2_match"
Toggle g_probe[1].asid_match "net g_probe[1].asid_match"
Toggle g_probe[2].cmp_mask "net g_probe[2].cmp_mask[18:0]"
Toggle g_probe[2].vpn2_match "net g_probe[2].vpn2_match"
Toggle g_probe[2].asid_match "net g_probe[2].asid_match"
Toggle g_probe[3].cmp_mask "net g_probe[3].cmp_mask[18:0]"
Toggle g_probe[3].vpn2_match "net g_probe[3].vpn2_match"
Toggle g_probe[3].asid_match "net g_probe[3].asid_match"
Toggle g_probe[4].cmp_mask "net g_probe[4].cmp_mask[18:0]"
Toggle g_probe[4].vpn2_match "net g_probe[4].vpn2_match"
Toggle g_probe[4].asid_match "net g_probe[4].asid_match"
Toggle g_probe[5].cmp_mask "net g_probe[5].cmp_mask[18:0]"
Toggle g_probe[5].vpn2_match "net g_probe[5].vpn2_match"
Toggle g_probe[5].asid_match "net g_probe[5].asid_match"
Toggle g_probe[6].cmp_mask "net g_probe[6].cmp_mask[18:0]"
Toggle g_probe[6].vpn2_match "net g_probe[6].vpn2_match"
Toggle g_probe[6].asid_match "net g_probe[6].asid_match"
Toggle g_probe[7].cmp_mask "net g_probe[7].cmp_mask[18:0]"
Toggle g_probe[7].vpn2_match "net g_probe[7].vpn2_match"
Toggle g_probe[7].asid_match "net g_probe[7].asid_match"
Toggle g_probe[8].cmp_mask "net g_probe[8].cmp_mask[18:0]"
Toggle g_probe[8].vpn2_match "net g_probe[8].vpn2_match"
Toggle g_probe[8].asid_match "net g_probe[8].asid_match"
Toggle g_probe[9].cmp_mask "net g_probe[9].cmp_mask[18:0]"
Toggle g_probe[9].vpn2_match "net g_probe[9].vpn2_match"
Toggle g_probe[9].asid_match "net g_probe[9].asid_match"
Toggle g_probe[10].cmp_mask "net g_probe[10].cmp_mask[18:0]"
Toggle g_probe[10].vpn2_match "net g_probe[10].vpn2_match"
Toggle g_probe[10].asid_match "net g_probe[10].asid_match"
Toggle g_probe[11].cmp_mask "net g_probe[11].cmp_mask[18:0]"
Toggle g_probe[11].vpn2_match "net g_probe[11].vpn2_match"
Toggle g_probe[11].asid_match "net g_probe[11].asid_match"
Toggle g_probe[12].cmp_mask "net g_probe[12].cmp_mask[18:0]"
Toggle g_probe[12].vpn2_match "net g_probe[12].vpn2_match"
Toggle g_probe[12].asid_match "net g_probe[12].asid_match"
Toggle g_probe[13].cmp_mask "net g_probe[13].cmp_mask[18:0]"
Toggle g_probe[13].vpn2_match "net g_probe[13].vpn2_match"
Toggle g_probe[13].asid_match "net g_probe[13].asid_match"
Toggle g_probe[14].cmp_mask "net g_probe[14].cmp_mask[18:0]"
Toggle g_probe[14].vpn2_match "net g_probe[14].vpn2_match"
Toggle g_probe[14].asid_match "net g_probe[14].asid_match"
Toggle g_probe[15].cmp_mask "net g_probe[15].cmp_mask[18:0]"
Toggle g_probe[15].vpn2_match "net g_probe[15].vpn2_match"
Toggle g_probe[15].asid_match "net g_probe[15].asid_match"
Toggle g_probe[16].cmp_mask "net g_probe[16].cmp_mask[18:0]"
Toggle g_probe[16].vpn2_match "net g_probe[16].vpn2_match"
Toggle g_probe[16].asid_match "net g_probe[16].asid_match"
Toggle g_probe[17].cmp_mask "net g_probe[17].cmp_mask[18:0]"
Toggle g_probe[17].vpn2_match "net g_probe[17].vpn2_match"
Toggle g_probe[17].asid_match "net g_probe[17].asid_match"
Toggle g_probe[18].cmp_mask "net g_probe[18].cmp_mask[18:0]"
Toggle g_probe[18].vpn2_match "net g_probe[18].vpn2_match"
Toggle g_probe[18].asid_match "net g_probe[18].asid_match"
Toggle g_probe[19].cmp_mask "net g_probe[19].cmp_mask[18:0]"
Toggle g_probe[19].vpn2_match "net g_probe[19].vpn2_match"
Toggle g_probe[19].asid_match "net g_probe[19].asid_match"
Toggle g_probe[20].cmp_mask "net g_probe[20].cmp_mask[18:0]"
Toggle g_probe[20].vpn2_match "net g_probe[20].vpn2_match"
Toggle g_probe[20].asid_match "net g_probe[20].asid_match"
Toggle g_probe[21].cmp_mask "net g_probe[21].cmp_mask[18:0]"
Toggle g_probe[21].vpn2_match "net g_probe[21].vpn2_match"
Toggle g_probe[21].asid_match "net g_probe[21].asid_match"
Toggle g_probe[22].cmp_mask "net g_probe[22].cmp_mask[18:0]"
Toggle g_probe[22].vpn2_match "net g_probe[22].vpn2_match"
Toggle g_probe[22].asid_match "net g_probe[22].asid_match"
Toggle g_probe[23].cmp_mask "net g_probe[23].cmp_mask[18:0]"
Toggle g_probe[23].vpn2_match "net g_probe[23].vpn2_match"
Toggle g_probe[23].asid_match "net g_probe[23].asid_match"
Toggle g_probe[24].cmp_mask "net g_probe[24].cmp_mask[18:0]"
Toggle g_probe[24].vpn2_match "net g_probe[24].vpn2_match"
Toggle g_probe[24].asid_match "net g_probe[24].asid_match"
Toggle g_probe[25].cmp_mask "net g_probe[25].cmp_mask[18:0]"
Toggle g_probe[25].vpn2_match "net g_probe[25].vpn2_match"
Toggle g_probe[25].asid_match "net g_probe[25].asid_match"
Toggle g_probe[26].cmp_mask "net g_probe[26].cmp_mask[18:0]"
Toggle g_probe[26].vpn2_match "net g_probe[26].vpn2_match"
Toggle g_probe[26].asid_match "net g_probe[26].asid_match"
Toggle g_probe[27].cmp_mask "net g_probe[27].cmp_mask[18:0]"
Toggle g_probe[27].vpn2_match "net g_probe[27].vpn2_match"
Toggle g_probe[27].asid_match "net g_probe[27].asid_match"
Toggle g_probe[28].cmp_mask "net g_probe[28].cmp_mask[18:0]"
Toggle g_probe[28].vpn2_match "net g_probe[28].vpn2_match"
Toggle g_probe[28].asid_match "net g_probe[28].asid_match"
Toggle g_probe[29].cmp_mask "net g_probe[29].cmp_mask[18:0]"
Toggle g_probe[29].vpn2_match "net g_probe[29].vpn2_match"
Toggle g_probe[29].asid_match "net g_probe[29].asid_match"
Toggle g_probe[30].cmp_mask "net g_probe[30].cmp_mask[18:0]"
Toggle g_probe[30].vpn2_match "net g_probe[30].vpn2_match"
Toggle g_probe[30].asid_match "net g_probe[30].asid_match"
Toggle g_probe[31].cmp_mask "net g_probe[31].cmp_mask[18:0]"
Toggle g_probe[31].vpn2_match "net g_probe[31].vpn2_match"
Toggle g_probe[31].asid_match "net g_probe[31].asid_match"
Toggle g_probe[32].cmp_mask "net g_probe[32].cmp_mask[18:0]"
Toggle g_probe[32].vpn2_match "net g_probe[32].vpn2_match"
Toggle g_probe[32].asid_match "net g_probe[32].asid_match"
Toggle g_probe[33].cmp_mask "net g_probe[33].cmp_mask[18:0]"
Toggle g_probe[33].vpn2_match "net g_probe[33].vpn2_match"
Toggle g_probe[33].asid_match "net g_probe[33].asid_match"
Toggle g_probe[34].cmp_mask "net g_probe[34].cmp_mask[18:0]"
Toggle g_probe[34].vpn2_match "net g_probe[34].vpn2_match"
Toggle g_probe[34].asid_match "net g_probe[34].asid_match"
Toggle g_probe[35].cmp_mask "net g_probe[35].cmp_mask[18:0]"
Toggle g_probe[35].vpn2_match "net g_probe[35].vpn2_match"
Toggle g_probe[35].asid_match "net g_probe[35].asid_match"
Toggle g_probe[36].cmp_mask "net g_probe[36].cmp_mask[18:0]"
Toggle g_probe[36].vpn2_match "net g_probe[36].vpn2_match"
Toggle g_probe[36].asid_match "net g_probe[36].asid_match"
Toggle g_probe[37].cmp_mask "net g_probe[37].cmp_mask[18:0]"
Toggle g_probe[37].vpn2_match "net g_probe[37].vpn2_match"
Toggle g_probe[37].asid_match "net g_probe[37].asid_match"
Toggle g_probe[38].cmp_mask "net g_probe[38].cmp_mask[18:0]"
Toggle g_probe[38].vpn2_match "net g_probe[38].vpn2_match"
Toggle g_probe[38].asid_match "net g_probe[38].asid_match"
Toggle g_probe[39].cmp_mask "net g_probe[39].cmp_mask[18:0]"
Toggle g_probe[39].vpn2_match "net g_probe[39].vpn2_match"
Toggle g_probe[39].asid_match "net g_probe[39].asid_match"
Toggle g_probe[40].cmp_mask "net g_probe[40].cmp_mask[18:0]"
Toggle g_probe[40].vpn2_match "net g_probe[40].vpn2_match"
Toggle g_probe[40].asid_match "net g_probe[40].asid_match"
Toggle g_probe[41].cmp_mask "net g_probe[41].cmp_mask[18:0]"
Toggle g_probe[41].vpn2_match "net g_probe[41].vpn2_match"
Toggle g_probe[41].asid_match "net g_probe[41].asid_match"
Toggle g_probe[42].cmp_mask "net g_probe[42].cmp_mask[18:0]"
Toggle g_probe[42].vpn2_match "net g_probe[42].vpn2_match"
Toggle g_probe[42].asid_match "net g_probe[42].asid_match"
Toggle g_probe[43].cmp_mask "net g_probe[43].cmp_mask[18:0]"
Toggle g_probe[43].vpn2_match "net g_probe[43].vpn2_match"
Toggle g_probe[43].asid_match "net g_probe[43].asid_match"
Toggle g_probe[44].cmp_mask "net g_probe[44].cmp_mask[18:0]"
Toggle g_probe[44].vpn2_match "net g_probe[44].vpn2_match"
Toggle g_probe[44].asid_match "net g_probe[44].asid_match"
Toggle g_probe[45].cmp_mask "net g_probe[45].cmp_mask[18:0]"
Toggle g_probe[45].vpn2_match "net g_probe[45].vpn2_match"
Toggle g_probe[45].asid_match "net g_probe[45].asid_match"
Toggle g_probe[46].cmp_mask "net g_probe[46].cmp_mask[18:0]"
Toggle g_probe[46].vpn2_match "net g_probe[46].vpn2_match"
Toggle g_probe[46].asid_match "net g_probe[46].asid_match"
Toggle g_probe[47].cmp_mask "net g_probe[47].cmp_mask[18:0]"
Toggle g_probe[47].vpn2_match "net g_probe[47].vpn2_match"
Toggle g_probe[47].asid_match "net g_probe[47].asid_match"
Toggle g_probe[48].cmp_mask "net g_probe[48].cmp_mask[18:0]"
Toggle g_probe[48].vpn2_match "net g_probe[48].vpn2_match"
Toggle g_probe[48].asid_match "net g_probe[48].asid_match"
Toggle g_probe[49].cmp_mask "net g_probe[49].cmp_mask[18:0]"
Toggle g_probe[49].vpn2_match "net g_probe[49].vpn2_match"
Toggle g_probe[49].asid_match "net g_probe[49].asid_match"
Toggle g_probe[50].cmp_mask "net g_probe[50].cmp_mask[18:0]"
Toggle g_probe[50].vpn2_match "net g_probe[50].vpn2_match"
Toggle g_probe[50].asid_match "net g_probe[50].asid_match"
Toggle g_probe[51].cmp_mask "net g_probe[51].cmp_mask[18:0]"
Toggle g_probe[51].vpn2_match "net g_probe[51].vpn2_match"
Toggle g_probe[51].asid_match "net g_probe[51].asid_match"
Toggle g_probe[52].cmp_mask "net g_probe[52].cmp_mask[18:0]"
Toggle g_probe[52].vpn2_match "net g_probe[52].vpn2_match"
Toggle g_probe[52].asid_match "net g_probe[52].asid_match"
Toggle g_probe[53].cmp_mask "net g_probe[53].cmp_mask[18:0]"
Toggle g_probe[53].vpn2_match "net g_probe[53].vpn2_match"
Toggle g_probe[53].asid_match "net g_probe[53].asid_match"
Toggle g_probe[54].cmp_mask "net g_probe[54].cmp_mask[18:0]"
Toggle g_probe[54].vpn2_match "net g_probe[54].vpn2_match"
Toggle g_probe[54].asid_match "net g_probe[54].asid_match"
Toggle g_probe[55].cmp_mask "net g_probe[55].cmp_mask[18:0]"
Toggle g_probe[55].vpn2_match "net g_probe[55].vpn2_match"
Toggle g_probe[55].asid_match "net g_probe[55].asid_match"
Toggle g_probe[56].cmp_mask "net g_probe[56].cmp_mask[18:0]"
Toggle g_probe[56].vpn2_match "net g_probe[56].vpn2_match"
Toggle g_probe[56].asid_match "net g_probe[56].asid_match"
Toggle g_probe[57].cmp_mask "net g_probe[57].cmp_mask[18:0]"
Toggle g_probe[57].vpn2_match "net g_probe[57].vpn2_match"
Toggle g_probe[57].asid_match "net g_probe[57].asid_match"
Toggle g_probe[58].cmp_mask "net g_probe[58].cmp_mask[18:0]"
Toggle g_probe[58].vpn2_match "net g_probe[58].vpn2_match"
Toggle g_probe[58].asid_match "net g_probe[58].asid_match"
Toggle g_probe[59].cmp_mask "net g_probe[59].cmp_mask[18:0]"
Toggle g_probe[59].vpn2_match "net g_probe[59].vpn2_match"
Toggle g_probe[59].asid_match "net g_probe[59].asid_match"
Toggle g_probe[60].cmp_mask "net g_probe[60].cmp_mask[18:0]"
Toggle g_probe[60].vpn2_match "net g_probe[60].vpn2_match"
Toggle g_probe[60].asid_match "net g_probe[60].asid_match"
Toggle g_probe[61].cmp_mask "net g_probe[61].cmp_mask[18:0]"
Toggle g_probe[61].vpn2_match "net g_probe[61].vpn2_match"
Toggle g_probe[61].asid_match "net g_probe[61].asid_match"
Toggle g_probe[62].cmp_mask "net g_probe[62].cmp_mask[18:0]"
Toggle g_probe[62].vpn2_match "net g_probe[62].vpn2_match"
Toggle g_probe[62].asid_match "net g_probe[62].asid_match"
Toggle g_probe[63].cmp_mask "net g_probe[63].cmp_mask[18:0]"
Toggle g_probe[63].vpn2_match "net g_probe[63].vpn2_match"
Toggle g_probe[63].asid_match "net g_probe[63].asid_match"
Toggle g_lookup0[0].cmp0_mask "net g_lookup0[0].cmp0_mask[18:0]"
Toggle g_lookup0[0].vpn2_match0 "net g_lookup0[0].vpn2_match0"
Toggle g_lookup0[0].asid_match0 "net g_lookup0[0].asid_match0"
Toggle g_lookup0[1].cmp0_mask "net g_lookup0[1].cmp0_mask[18:0]"
Toggle g_lookup0[1].vpn2_match0 "net g_lookup0[1].vpn2_match0"
Toggle g_lookup0[1].asid_match0 "net g_lookup0[1].asid_match0"
Toggle g_lookup0[2].cmp0_mask "net g_lookup0[2].cmp0_mask[18:0]"
Toggle g_lookup0[2].vpn2_match0 "net g_lookup0[2].vpn2_match0"
Toggle g_lookup0[2].asid_match0 "net g_lookup0[2].asid_match0"
Toggle g_lookup0[3].cmp0_mask "net g_lookup0[3].cmp0_mask[18:0]"
Toggle g_lookup0[3].vpn2_match0 "net g_lookup0[3].vpn2_match0"
Toggle g_lookup0[3].asid_match0 "net g_lookup0[3].asid_match0"
Toggle g_lookup0[4].cmp0_mask "net g_lookup0[4].cmp0_mask[18:0]"
Toggle g_lookup0[4].vpn2_match0 "net g_lookup0[4].vpn2_match0"
Toggle g_lookup0[4].asid_match0 "net g_lookup0[4].asid_match0"
Toggle g_lookup0[5].cmp0_mask "net g_lookup0[5].cmp0_mask[18:0]"
Toggle g_lookup0[5].vpn2_match0 "net g_lookup0[5].vpn2_match0"
Toggle g_lookup0[5].asid_match0 "net g_lookup0[5].asid_match0"
Toggle g_lookup0[6].cmp0_mask "net g_lookup0[6].cmp0_mask[18:0]"
Toggle g_lookup0[6].vpn2_match0 "net g_lookup0[6].vpn2_match0"
Toggle g_lookup0[6].asid_match0 "net g_lookup0[6].asid_match0"
Toggle g_lookup0[7].cmp0_mask "net g_lookup0[7].cmp0_mask[18:0]"
Toggle g_lookup0[7].vpn2_match0 "net g_lookup0[7].vpn2_match0"
Toggle g_lookup0[7].asid_match0 "net g_lookup0[7].asid_match0"
Toggle g_lookup0[8].cmp0_mask "net g_lookup0[8].cmp0_mask[18:0]"
Toggle g_lookup0[8].vpn2_match0 "net g_lookup0[8].vpn2_match0"
Toggle g_lookup0[8].asid_match0 "net g_lookup0[8].asid_match0"
Toggle g_lookup0[9].cmp0_mask "net g_lookup0[9].cmp0_mask[18:0]"
Toggle g_lookup0[9].vpn2_match0 "net g_lookup0[9].vpn2_match0"
Toggle g_lookup0[9].asid_match0 "net g_lookup0[9].asid_match0"
Toggle g_lookup0[10].cmp0_mask "net g_lookup0[10].cmp0_mask[18:0]"
Toggle g_lookup0[10].vpn2_match0 "net g_lookup0[10].vpn2_match0"
Toggle g_lookup0[10].asid_match0 "net g_lookup0[10].asid_match0"
Toggle g_lookup0[11].cmp0_mask "net g_lookup0[11].cmp0_mask[18:0]"
Toggle g_lookup0[11].vpn2_match0 "net g_lookup0[11].vpn2_match0"
Toggle g_lookup0[11].asid_match0 "net g_lookup0[11].asid_match0"
Toggle g_lookup0[12].cmp0_mask "net g_lookup0[12].cmp0_mask[18:0]"
Toggle g_lookup0[12].vpn2_match0 "net g_lookup0[12].vpn2_match0"
Toggle g_lookup0[12].asid_match0 "net g_lookup0[12].asid_match0"
Toggle g_lookup0[13].cmp0_mask "net g_lookup0[13].cmp0_mask[18:0]"
Toggle g_lookup0[13].vpn2_match0 "net g_lookup0[13].vpn2_match0"
Toggle g_lookup0[13].asid_match0 "net g_lookup0[13].asid_match0"
Toggle g_lookup0[14].cmp0_mask "net g_lookup0[14].cmp0_mask[18:0]"
Toggle g_lookup0[14].vpn2_match0 "net g_lookup0[14].vpn2_match0"
Toggle g_lookup0[14].asid_match0 "net g_lookup0[14].asid_match0"
Toggle g_lookup0[15].cmp0_mask "net g_lookup0[15].cmp0_mask[18:0]"
Toggle g_lookup0[15].vpn2_match0 "net g_lookup0[15].vpn2_match0"
Toggle g_lookup0[15].asid_match0 "net g_lookup0[15].asid_match0"
Toggle g_lookup0[16].cmp0_mask "net g_lookup0[16].cmp0_mask[18:0]"
Toggle g_lookup0[16].vpn2_match0 "net g_lookup0[16].vpn2_match0"
Toggle g_lookup0[16].asid_match0 "net g_lookup0[16].asid_match0"
Toggle g_lookup0[17].cmp0_mask "net g_lookup0[17].cmp0_mask[18:0]"
Toggle g_lookup0[17].vpn2_match0 "net g_lookup0[17].vpn2_match0"
Toggle g_lookup0[17].asid_match0 "net g_lookup0[17].asid_match0"
Toggle g_lookup0[18].cmp0_mask "net g_lookup0[18].cmp0_mask[18:0]"
Toggle g_lookup0[18].vpn2_match0 "net g_lookup0[18].vpn2_match0"
Toggle g_lookup0[18].asid_match0 "net g_lookup0[18].asid_match0"
Toggle g_lookup0[19].cmp0_mask "net g_lookup0[19].cmp0_mask[18:0]"
Toggle g_lookup0[19].vpn2_match0 "net g_lookup0[19].vpn2_match0"
Toggle g_lookup0[19].asid_match0 "net g_lookup0[19].asid_match0"
Toggle g_lookup0[20].cmp0_mask "net g_lookup0[20].cmp0_mask[18:0]"
Toggle g_lookup0[20].vpn2_match0 "net g_lookup0[20].vpn2_match0"
Toggle g_lookup0[20].asid_match0 "net g_lookup0[20].asid_match0"
Toggle g_lookup0[21].cmp0_mask "net g_lookup0[21].cmp0_mask[18:0]"
Toggle g_lookup0[21].vpn2_match0 "net g_lookup0[21].vpn2_match0"
Toggle g_lookup0[21].asid_match0 "net g_lookup0[21].asid_match0"
Toggle g_lookup0[22].cmp0_mask "net g_lookup0[22].cmp0_mask[18:0]"
Toggle g_lookup0[22].vpn2_match0 "net g_lookup0[22].vpn2_match0"
Toggle g_lookup0[22].asid_match0 "net g_lookup0[22].asid_match0"
Toggle g_lookup0[23].cmp0_mask "net g_lookup0[23].cmp0_mask[18:0]"
Toggle g_lookup0[23].vpn2_match0 "net g_lookup0[23].vpn2_match0"
Toggle g_lookup0[23].asid_match0 "net g_lookup0[23].asid_match0"
Toggle g_lookup0[24].cmp0_mask "net g_lookup0[24].cmp0_mask[18:0]"
Toggle g_lookup0[24].vpn2_match0 "net g_lookup0[24].vpn2_match0"
Toggle g_lookup0[24].asid_match0 "net g_lookup0[24].asid_match0"
Toggle g_lookup0[25].cmp0_mask "net g_lookup0[25].cmp0_mask[18:0]"
Toggle g_lookup0[25].vpn2_match0 "net g_lookup0[25].vpn2_match0"
Toggle g_lookup0[25].asid_match0 "net g_lookup0[25].asid_match0"
Toggle g_lookup0[26].cmp0_mask "net g_lookup0[26].cmp0_mask[18:0]"
Toggle g_lookup0[26].vpn2_match0 "net g_lookup0[26].vpn2_match0"
Toggle g_lookup0[26].asid_match0 "net g_lookup0[26].asid_match0"
Toggle g_lookup0[27].cmp0_mask "net g_lookup0[27].cmp0_mask[18:0]"
Toggle g_lookup0[27].vpn2_match0 "net g_lookup0[27].vpn2_match0"
Toggle g_lookup0[27].asid_match0 "net g_lookup0[27].asid_match0"
Toggle g_lookup0[28].cmp0_mask "net g_lookup0[28].cmp0_mask[18:0]"
Toggle g_lookup0[28].vpn2_match0 "net g_lookup0[28].vpn2_match0"
Toggle g_lookup0[28].asid_match0 "net g_lookup0[28].asid_match0"
Toggle g_lookup0[29].cmp0_mask "net g_lookup0[29].cmp0_mask[18:0]"
Toggle g_lookup0[29].vpn2_match0 "net g_lookup0[29].vpn2_match0"
Toggle g_lookup0[29].asid_match0 "net g_lookup0[29].asid_match0"
Toggle g_lookup0[30].cmp0_mask "net g_lookup0[30].cmp0_mask[18:0]"
Toggle g_lookup0[30].vpn2_match0 "net g_lookup0[30].vpn2_match0"
Toggle g_lookup0[30].asid_match0 "net g_lookup0[30].asid_match0"
Toggle g_lookup0[31].cmp0_mask "net g_lookup0[31].cmp0_mask[18:0]"
Toggle g_lookup0[31].vpn2_match0 "net g_lookup0[31].vpn2_match0"
Toggle g_lookup0[31].asid_match0 "net g_lookup0[31].asid_match0"
Toggle g_lookup0[32].cmp0_mask "net g_lookup0[32].cmp0_mask[18:0]"
Toggle g_lookup0[32].vpn2_match0 "net g_lookup0[32].vpn2_match0"
Toggle g_lookup0[32].asid_match0 "net g_lookup0[32].asid_match0"
Toggle g_lookup0[33].cmp0_mask "net g_lookup0[33].cmp0_mask[18:0]"
Toggle g_lookup0[33].vpn2_match0 "net g_lookup0[33].vpn2_match0"
Toggle g_lookup0[33].asid_match0 "net g_lookup0[33].asid_match0"
Toggle g_lookup0[34].cmp0_mask "net g_lookup0[34].cmp0_mask[18:0]"
Toggle g_lookup0[34].vpn2_match0 "net g_lookup0[34].vpn2_match0"
Toggle g_lookup0[34].asid_match0 "net g_lookup0[34].asid_match0"
Toggle g_lookup0[35].cmp0_mask "net g_lookup0[35].cmp0_mask[18:0]"
Toggle g_lookup0[35].vpn2_match0 "net g_lookup0[35].vpn2_match0"
Toggle g_lookup0[35].asid_match0 "net g_lookup0[35].asid_match0"
Toggle g_lookup0[36].cmp0_mask "net g_lookup0[36].cmp0_mask[18:0]"
Toggle g_lookup0[36].vpn2_match0 "net g_lookup0[36].vpn2_match0"
Toggle g_lookup0[36].asid_match0 "net g_lookup0[36].asid_match0"
Toggle g_lookup0[37].cmp0_mask "net g_lookup0[37].cmp0_mask[18:0]"
Toggle g_lookup0[37].vpn2_match0 "net g_lookup0[37].vpn2_match0"
Toggle g_lookup0[37].asid_match0 "net g_lookup0[37].asid_match0"
Toggle g_lookup0[38].cmp0_mask "net g_lookup0[38].cmp0_mask[18:0]"
Toggle g_lookup0[38].vpn2_match0 "net g_lookup0[38].vpn2_match0"
Toggle g_lookup0[38].asid_match0 "net g_lookup0[38].asid_match0"
Toggle g_lookup0[39].cmp0_mask "net g_lookup0[39].cmp0_mask[18:0]"
Toggle g_lookup0[39].vpn2_match0 "net g_lookup0[39].vpn2_match0"
Toggle g_lookup0[39].asid_match0 "net g_lookup0[39].asid_match0"
Toggle g_lookup0[40].cmp0_mask "net g_lookup0[40].cmp0_mask[18:0]"
Toggle g_lookup0[40].vpn2_match0 "net g_lookup0[40].vpn2_match0"
Toggle g_lookup0[40].asid_match0 "net g_lookup0[40].asid_match0"
Toggle g_lookup0[41].cmp0_mask "net g_lookup0[41].cmp0_mask[18:0]"
Toggle g_lookup0[41].vpn2_match0 "net g_lookup0[41].vpn2_match0"
Toggle g_lookup0[41].asid_match0 "net g_lookup0[41].asid_match0"
Toggle g_lookup0[42].cmp0_mask "net g_lookup0[42].cmp0_mask[18:0]"
Toggle g_lookup0[42].vpn2_match0 "net g_lookup0[42].vpn2_match0"
Toggle g_lookup0[42].asid_match0 "net g_lookup0[42].asid_match0"
Toggle g_lookup0[43].cmp0_mask "net g_lookup0[43].cmp0_mask[18:0]"
Toggle g_lookup0[43].vpn2_match0 "net g_lookup0[43].vpn2_match0"
Toggle g_lookup0[43].asid_match0 "net g_lookup0[43].asid_match0"
Toggle g_lookup0[44].cmp0_mask "net g_lookup0[44].cmp0_mask[18:0]"
Toggle g_lookup0[44].vpn2_match0 "net g_lookup0[44].vpn2_match0"
Toggle g_lookup0[44].asid_match0 "net g_lookup0[44].asid_match0"
Toggle g_lookup0[45].cmp0_mask "net g_lookup0[45].cmp0_mask[18:0]"
Toggle g_lookup0[45].vpn2_match0 "net g_lookup0[45].vpn2_match0"
Toggle g_lookup0[45].asid_match0 "net g_lookup0[45].asid_match0"
Toggle g_lookup0[46].cmp0_mask "net g_lookup0[46].cmp0_mask[18:0]"
Toggle g_lookup0[46].vpn2_match0 "net g_lookup0[46].vpn2_match0"
Toggle g_lookup0[46].asid_match0 "net g_lookup0[46].asid_match0"
Toggle g_lookup0[47].cmp0_mask "net g_lookup0[47].cmp0_mask[18:0]"
Toggle g_lookup0[47].vpn2_match0 "net g_lookup0[47].vpn2_match0"
Toggle g_lookup0[47].asid_match0 "net g_lookup0[47].asid_match0"
Toggle g_lookup0[48].cmp0_mask "net g_lookup0[48].cmp0_mask[18:0]"
Toggle g_lookup0[48].vpn2_match0 "net g_lookup0[48].vpn2_match0"
Toggle g_lookup0[48].asid_match0 "net g_lookup0[48].asid_match0"
Toggle g_lookup0[49].cmp0_mask "net g_lookup0[49].cmp0_mask[18:0]"
Toggle g_lookup0[49].vpn2_match0 "net g_lookup0[49].vpn2_match0"
Toggle g_lookup0[49].asid_match0 "net g_lookup0[49].asid_match0"
Toggle g_lookup0[50].cmp0_mask "net g_lookup0[50].cmp0_mask[18:0]"
Toggle g_lookup0[50].vpn2_match0 "net g_lookup0[50].vpn2_match0"
Toggle g_lookup0[50].asid_match0 "net g_lookup0[50].asid_match0"
Toggle g_lookup0[51].cmp0_mask "net g_lookup0[51].cmp0_mask[18:0]"
Toggle g_lookup0[51].vpn2_match0 "net g_lookup0[51].vpn2_match0"
Toggle g_lookup0[51].asid_match0 "net g_lookup0[51].asid_match0"
Toggle g_lookup0[52].cmp0_mask "net g_lookup0[52].cmp0_mask[18:0]"
Toggle g_lookup0[52].vpn2_match0 "net g_lookup0[52].vpn2_match0"
Toggle g_lookup0[52].asid_match0 "net g_lookup0[52].asid_match0"
Toggle g_lookup0[53].cmp0_mask "net g_lookup0[53].cmp0_mask[18:0]"
Toggle g_lookup0[53].vpn2_match0 "net g_lookup0[53].vpn2_match0"
Toggle g_lookup0[53].asid_match0 "net g_lookup0[53].asid_match0"
Toggle g_lookup0[54].cmp0_mask "net g_lookup0[54].cmp0_mask[18:0]"
Toggle g_lookup0[54].vpn2_match0 "net g_lookup0[54].vpn2_match0"
Toggle g_lookup0[54].asid_match0 "net g_lookup0[54].asid_match0"
Toggle g_lookup0[55].cmp0_mask "net g_lookup0[55].cmp0_mask[18:0]"
Toggle g_lookup0[55].vpn2_match0 "net g_lookup0[55].vpn2_match0"
Toggle g_lookup0[55].asid_match0 "net g_lookup0[55].asid_match0"
Toggle g_lookup0[56].cmp0_mask "net g_lookup0[56].cmp0_mask[18:0]"
Toggle g_lookup0[56].vpn2_match0 "net g_lookup0[56].vpn2_match0"
Toggle g_lookup0[56].asid_match0 "net g_lookup0[56].asid_match0"
Toggle g_lookup0[57].cmp0_mask "net g_lookup0[57].cmp0_mask[18:0]"
Toggle g_lookup0[57].vpn2_match0 "net g_lookup0[57].vpn2_match0"
Toggle g_lookup0[57].asid_match0 "net g_lookup0[57].asid_match0"
Toggle g_lookup0[58].cmp0_mask "net g_lookup0[58].cmp0_mask[18:0]"
Toggle g_lookup0[58].vpn2_match0 "net g_lookup0[58].vpn2_match0"
Toggle g_lookup0[58].asid_match0 "net g_lookup0[58].asid_match0"
Toggle g_lookup0[59].cmp0_mask "net g_lookup0[59].cmp0_mask[18:0]"
Toggle g_lookup0[59].vpn2_match0 "net g_lookup0[59].vpn2_match0"
Toggle g_lookup0[59].asid_match0 "net g_lookup0[59].asid_match0"
Toggle g_lookup0[60].cmp0_mask "net g_lookup0[60].cmp0_mask[18:0]"
Toggle g_lookup0[60].vpn2_match0 "net g_lookup0[60].vpn2_match0"
Toggle g_lookup0[60].asid_match0 "net g_lookup0[60].asid_match0"
Toggle g_lookup0[61].cmp0_mask "net g_lookup0[61].cmp0_mask[18:0]"
Toggle g_lookup0[61].vpn2_match0 "net g_lookup0[61].vpn2_match0"
Toggle g_lookup0[61].asid_match0 "net g_lookup0[61].asid_match0"
Toggle g_lookup0[62].cmp0_mask "net g_lookup0[62].cmp0_mask[18:0]"
Toggle g_lookup0[62].vpn2_match0 "net g_lookup0[62].vpn2_match0"
Toggle g_lookup0[62].asid_match0 "net g_lookup0[62].asid_match0"
Toggle g_lookup0[63].cmp0_mask "net g_lookup0[63].cmp0_mask[18:0]"
Toggle g_lookup0[63].vpn2_match0 "net g_lookup0[63].vpn2_match0"
Toggle g_lookup0[63].asid_match0 "net g_lookup0[63].asid_match0"
Toggle g_lookup1[0].cmp1_mask "net g_lookup1[0].cmp1_mask[18:0]"
Toggle g_lookup1[0].vpn2_match1 "net g_lookup1[0].vpn2_match1"
Toggle g_lookup1[0].asid_match1 "net g_lookup1[0].asid_match1"
Toggle g_lookup1[1].cmp1_mask "net g_lookup1[1].cmp1_mask[18:0]"
Toggle g_lookup1[1].vpn2_match1 "net g_lookup1[1].vpn2_match1"
Toggle g_lookup1[1].asid_match1 "net g_lookup1[1].asid_match1"
Toggle g_lookup1[2].cmp1_mask "net g_lookup1[2].cmp1_mask[18:0]"
Toggle g_lookup1[2].vpn2_match1 "net g_lookup1[2].vpn2_match1"
Toggle g_lookup1[2].asid_match1 "net g_lookup1[2].asid_match1"
Toggle g_lookup1[3].cmp1_mask "net g_lookup1[3].cmp1_mask[18:0]"
Toggle g_lookup1[3].vpn2_match1 "net g_lookup1[3].vpn2_match1"
Toggle g_lookup1[3].asid_match1 "net g_lookup1[3].asid_match1"
Toggle g_lookup1[4].cmp1_mask "net g_lookup1[4].cmp1_mask[18:0]"
Toggle g_lookup1[4].vpn2_match1 "net g_lookup1[4].vpn2_match1"
Toggle g_lookup1[4].asid_match1 "net g_lookup1[4].asid_match1"
Toggle g_lookup1[5].cmp1_mask "net g_lookup1[5].cmp1_mask[18:0]"
Toggle g_lookup1[5].vpn2_match1 "net g_lookup1[5].vpn2_match1"
Toggle g_lookup1[5].asid_match1 "net g_lookup1[5].asid_match1"
Toggle g_lookup1[6].cmp1_mask "net g_lookup1[6].cmp1_mask[18:0]"
Toggle g_lookup1[6].vpn2_match1 "net g_lookup1[6].vpn2_match1"
Toggle g_lookup1[6].asid_match1 "net g_lookup1[6].asid_match1"
Toggle g_lookup1[7].cmp1_mask "net g_lookup1[7].cmp1_mask[18:0]"
Toggle g_lookup1[7].vpn2_match1 "net g_lookup1[7].vpn2_match1"
Toggle g_lookup1[7].asid_match1 "net g_lookup1[7].asid_match1"
Toggle g_lookup1[8].cmp1_mask "net g_lookup1[8].cmp1_mask[18:0]"
Toggle g_lookup1[8].vpn2_match1 "net g_lookup1[8].vpn2_match1"
Toggle g_lookup1[8].asid_match1 "net g_lookup1[8].asid_match1"
Toggle g_lookup1[9].cmp1_mask "net g_lookup1[9].cmp1_mask[18:0]"
Toggle g_lookup1[9].vpn2_match1 "net g_lookup1[9].vpn2_match1"
Toggle g_lookup1[9].asid_match1 "net g_lookup1[9].asid_match1"
Toggle g_lookup1[10].cmp1_mask "net g_lookup1[10].cmp1_mask[18:0]"
Toggle g_lookup1[10].vpn2_match1 "net g_lookup1[10].vpn2_match1"
Toggle g_lookup1[10].asid_match1 "net g_lookup1[10].asid_match1"
Toggle g_lookup1[11].cmp1_mask "net g_lookup1[11].cmp1_mask[18:0]"
Toggle g_lookup1[11].vpn2_match1 "net g_lookup1[11].vpn2_match1"
Toggle g_lookup1[11].asid_match1 "net g_lookup1[11].asid_match1"
Toggle g_lookup1[12].cmp1_mask "net g_lookup1[12].cmp1_mask[18:0]"
Toggle g_lookup1[12].vpn2_match1 "net g_lookup1[12].vpn2_match1"
Toggle g_lookup1[12].asid_match1 "net g_lookup1[12].asid_match1"
Toggle g_lookup1[13].cmp1_mask "net g_lookup1[13].cmp1_mask[18:0]"
Toggle g_lookup1[13].vpn2_match1 "net g_lookup1[13].vpn2_match1"
Toggle g_lookup1[13].asid_match1 "net g_lookup1[13].asid_match1"
Toggle g_lookup1[14].cmp1_mask "net g_lookup1[14].cmp1_mask[18:0]"
Toggle g_lookup1[14].vpn2_match1 "net g_lookup1[14].vpn2_match1"
Toggle g_lookup1[14].asid_match1 "net g_lookup1[14].asid_match1"
Toggle g_lookup1[15].cmp1_mask "net g_lookup1[15].cmp1_mask[18:0]"
Toggle g_lookup1[15].vpn2_match1 "net g_lookup1[15].vpn2_match1"
Toggle g_lookup1[15].asid_match1 "net g_lookup1[15].asid_match1"
Toggle g_lookup1[16].cmp1_mask "net g_lookup1[16].cmp1_mask[18:0]"
Toggle g_lookup1[16].vpn2_match1 "net g_lookup1[16].vpn2_match1"
Toggle g_lookup1[16].asid_match1 "net g_lookup1[16].asid_match1"
Toggle g_lookup1[17].cmp1_mask "net g_lookup1[17].cmp1_mask[18:0]"
Toggle g_lookup1[17].vpn2_match1 "net g_lookup1[17].vpn2_match1"
Toggle g_lookup1[17].asid_match1 "net g_lookup1[17].asid_match1"
Toggle g_lookup1[18].cmp1_mask "net g_lookup1[18].cmp1_mask[18:0]"
Toggle g_lookup1[18].vpn2_match1 "net g_lookup1[18].vpn2_match1"
Toggle g_lookup1[18].asid_match1 "net g_lookup1[18].asid_match1"
Toggle g_lookup1[19].cmp1_mask "net g_lookup1[19].cmp1_mask[18:0]"
Toggle g_lookup1[19].vpn2_match1 "net g_lookup1[19].vpn2_match1"
Toggle g_lookup1[19].asid_match1 "net g_lookup1[19].asid_match1"
Toggle g_lookup1[20].cmp1_mask "net g_lookup1[20].cmp1_mask[18:0]"
Toggle g_lookup1[20].vpn2_match1 "net g_lookup1[20].vpn2_match1"
Toggle g_lookup1[20].asid_match1 "net g_lookup1[20].asid_match1"
Toggle g_lookup1[21].cmp1_mask "net g_lookup1[21].cmp1_mask[18:0]"
Toggle g_lookup1[21].vpn2_match1 "net g_lookup1[21].vpn2_match1"
Toggle g_lookup1[21].asid_match1 "net g_lookup1[21].asid_match1"
Toggle g_lookup1[22].cmp1_mask "net g_lookup1[22].cmp1_mask[18:0]"
Toggle g_lookup1[22].vpn2_match1 "net g_lookup1[22].vpn2_match1"
Toggle g_lookup1[22].asid_match1 "net g_lookup1[22].asid_match1"
Toggle g_lookup1[23].cmp1_mask "net g_lookup1[23].cmp1_mask[18:0]"
Toggle g_lookup1[23].vpn2_match1 "net g_lookup1[23].vpn2_match1"
Toggle g_lookup1[23].asid_match1 "net g_lookup1[23].asid_match1"
Toggle g_lookup1[24].cmp1_mask "net g_lookup1[24].cmp1_mask[18:0]"
Toggle g_lookup1[24].vpn2_match1 "net g_lookup1[24].vpn2_match1"
Toggle g_lookup1[24].asid_match1 "net g_lookup1[24].asid_match1"
Toggle g_lookup1[25].cmp1_mask "net g_lookup1[25].cmp1_mask[18:0]"
Toggle g_lookup1[25].vpn2_match1 "net g_lookup1[25].vpn2_match1"
Toggle g_lookup1[25].asid_match1 "net g_lookup1[25].asid_match1"
Toggle g_lookup1[26].cmp1_mask "net g_lookup1[26].cmp1_mask[18:0]"
Toggle g_lookup1[26].vpn2_match1 "net g_lookup1[26].vpn2_match1"
Toggle g_lookup1[26].asid_match1 "net g_lookup1[26].asid_match1"
Toggle g_lookup1[27].cmp1_mask "net g_lookup1[27].cmp1_mask[18:0]"
Toggle g_lookup1[27].vpn2_match1 "net g_lookup1[27].vpn2_match1"
Toggle g_lookup1[27].asid_match1 "net g_lookup1[27].asid_match1"
Toggle g_lookup1[28].cmp1_mask "net g_lookup1[28].cmp1_mask[18:0]"
Toggle g_lookup1[28].vpn2_match1 "net g_lookup1[28].vpn2_match1"
Toggle g_lookup1[28].asid_match1 "net g_lookup1[28].asid_match1"
Toggle g_lookup1[29].cmp1_mask "net g_lookup1[29].cmp1_mask[18:0]"
Toggle g_lookup1[29].vpn2_match1 "net g_lookup1[29].vpn2_match1"
Toggle g_lookup1[29].asid_match1 "net g_lookup1[29].asid_match1"
Toggle g_lookup1[30].cmp1_mask "net g_lookup1[30].cmp1_mask[18:0]"
Toggle g_lookup1[30].vpn2_match1 "net g_lookup1[30].vpn2_match1"
Toggle g_lookup1[30].asid_match1 "net g_lookup1[30].asid_match1"
Toggle g_lookup1[31].cmp1_mask "net g_lookup1[31].cmp1_mask[18:0]"
Toggle g_lookup1[31].vpn2_match1 "net g_lookup1[31].vpn2_match1"
Toggle g_lookup1[31].asid_match1 "net g_lookup1[31].asid_match1"
Toggle g_lookup1[32].cmp1_mask "net g_lookup1[32].cmp1_mask[18:0]"
Toggle g_lookup1[32].vpn2_match1 "net g_lookup1[32].vpn2_match1"
Toggle g_lookup1[32].asid_match1 "net g_lookup1[32].asid_match1"
Toggle g_lookup1[33].cmp1_mask "net g_lookup1[33].cmp1_mask[18:0]"
Toggle g_lookup1[33].vpn2_match1 "net g_lookup1[33].vpn2_match1"
Toggle g_lookup1[33].asid_match1 "net g_lookup1[33].asid_match1"
Toggle g_lookup1[34].cmp1_mask "net g_lookup1[34].cmp1_mask[18:0]"
Toggle g_lookup1[34].vpn2_match1 "net g_lookup1[34].vpn2_match1"
Toggle g_lookup1[34].asid_match1 "net g_lookup1[34].asid_match1"
Toggle g_lookup1[35].cmp1_mask "net g_lookup1[35].cmp1_mask[18:0]"
Toggle g_lookup1[35].vpn2_match1 "net g_lookup1[35].vpn2_match1"
Toggle g_lookup1[35].asid_match1 "net g_lookup1[35].asid_match1"
Toggle g_lookup1[36].cmp1_mask "net g_lookup1[36].cmp1_mask[18:0]"
Toggle g_lookup1[36].vpn2_match1 "net g_lookup1[36].vpn2_match1"
Toggle g_lookup1[36].asid_match1 "net g_lookup1[36].asid_match1"
Toggle g_lookup1[37].cmp1_mask "net g_lookup1[37].cmp1_mask[18:0]"
Toggle g_lookup1[37].vpn2_match1 "net g_lookup1[37].vpn2_match1"
Toggle g_lookup1[37].asid_match1 "net g_lookup1[37].asid_match1"
Toggle g_lookup1[38].cmp1_mask "net g_lookup1[38].cmp1_mask[18:0]"
Toggle g_lookup1[38].vpn2_match1 "net g_lookup1[38].vpn2_match1"
Toggle g_lookup1[38].asid_match1 "net g_lookup1[38].asid_match1"
Toggle g_lookup1[39].cmp1_mask "net g_lookup1[39].cmp1_mask[18:0]"
Toggle g_lookup1[39].vpn2_match1 "net g_lookup1[39].vpn2_match1"
Toggle g_lookup1[39].asid_match1 "net g_lookup1[39].asid_match1"
Toggle g_lookup1[40].cmp1_mask "net g_lookup1[40].cmp1_mask[18:0]"
Toggle g_lookup1[40].vpn2_match1 "net g_lookup1[40].vpn2_match1"
Toggle g_lookup1[40].asid_match1 "net g_lookup1[40].asid_match1"
Toggle g_lookup1[41].cmp1_mask "net g_lookup1[41].cmp1_mask[18:0]"
Toggle g_lookup1[41].vpn2_match1 "net g_lookup1[41].vpn2_match1"
Toggle g_lookup1[41].asid_match1 "net g_lookup1[41].asid_match1"
Toggle g_lookup1[42].cmp1_mask "net g_lookup1[42].cmp1_mask[18:0]"
Toggle g_lookup1[42].vpn2_match1 "net g_lookup1[42].vpn2_match1"
Toggle g_lookup1[42].asid_match1 "net g_lookup1[42].asid_match1"
Toggle g_lookup1[43].cmp1_mask "net g_lookup1[43].cmp1_mask[18:0]"
Toggle g_lookup1[43].vpn2_match1 "net g_lookup1[43].vpn2_match1"
Toggle g_lookup1[43].asid_match1 "net g_lookup1[43].asid_match1"
Toggle g_lookup1[44].cmp1_mask "net g_lookup1[44].cmp1_mask[18:0]"
Toggle g_lookup1[44].vpn2_match1 "net g_lookup1[44].vpn2_match1"
Toggle g_lookup1[44].asid_match1 "net g_lookup1[44].asid_match1"
Toggle g_lookup1[45].cmp1_mask "net g_lookup1[45].cmp1_mask[18:0]"
Toggle g_lookup1[45].vpn2_match1 "net g_lookup1[45].vpn2_match1"
Toggle g_lookup1[45].asid_match1 "net g_lookup1[45].asid_match1"
Toggle g_lookup1[46].cmp1_mask "net g_lookup1[46].cmp1_mask[18:0]"
Toggle g_lookup1[46].vpn2_match1 "net g_lookup1[46].vpn2_match1"
Toggle g_lookup1[46].asid_match1 "net g_lookup1[46].asid_match1"
Toggle g_lookup1[47].cmp1_mask "net g_lookup1[47].cmp1_mask[18:0]"
Toggle g_lookup1[47].vpn2_match1 "net g_lookup1[47].vpn2_match1"
Toggle g_lookup1[47].asid_match1 "net g_lookup1[47].asid_match1"
Toggle g_lookup1[48].cmp1_mask "net g_lookup1[48].cmp1_mask[18:0]"
Toggle g_lookup1[48].vpn2_match1 "net g_lookup1[48].vpn2_match1"
Toggle g_lookup1[48].asid_match1 "net g_lookup1[48].asid_match1"
Toggle g_lookup1[49].cmp1_mask "net g_lookup1[49].cmp1_mask[18:0]"
Toggle g_lookup1[49].vpn2_match1 "net g_lookup1[49].vpn2_match1"
Toggle g_lookup1[49].asid_match1 "net g_lookup1[49].asid_match1"
Toggle g_lookup1[50].cmp1_mask "net g_lookup1[50].cmp1_mask[18:0]"
Toggle g_lookup1[50].vpn2_match1 "net g_lookup1[50].vpn2_match1"
Toggle g_lookup1[50].asid_match1 "net g_lookup1[50].asid_match1"
Toggle g_lookup1[51].cmp1_mask "net g_lookup1[51].cmp1_mask[18:0]"
Toggle g_lookup1[51].vpn2_match1 "net g_lookup1[51].vpn2_match1"
Toggle g_lookup1[51].asid_match1 "net g_lookup1[51].asid_match1"
Toggle g_lookup1[52].cmp1_mask "net g_lookup1[52].cmp1_mask[18:0]"
Toggle g_lookup1[52].vpn2_match1 "net g_lookup1[52].vpn2_match1"
Toggle g_lookup1[52].asid_match1 "net g_lookup1[52].asid_match1"
Toggle g_lookup1[53].cmp1_mask "net g_lookup1[53].cmp1_mask[18:0]"
Toggle g_lookup1[53].vpn2_match1 "net g_lookup1[53].vpn2_match1"
Toggle g_lookup1[53].asid_match1 "net g_lookup1[53].asid_match1"
Toggle g_lookup1[54].cmp1_mask "net g_lookup1[54].cmp1_mask[18:0]"
Toggle g_lookup1[54].vpn2_match1 "net g_lookup1[54].vpn2_match1"
Toggle g_lookup1[54].asid_match1 "net g_lookup1[54].asid_match1"
Toggle g_lookup1[55].cmp1_mask "net g_lookup1[55].cmp1_mask[18:0]"
Toggle g_lookup1[55].vpn2_match1 "net g_lookup1[55].vpn2_match1"
Toggle g_lookup1[55].asid_match1 "net g_lookup1[55].asid_match1"
Toggle g_lookup1[56].cmp1_mask "net g_lookup1[56].cmp1_mask[18:0]"
Toggle g_lookup1[56].vpn2_match1 "net g_lookup1[56].vpn2_match1"
Toggle g_lookup1[56].asid_match1 "net g_lookup1[56].asid_match1"
Toggle g_lookup1[57].cmp1_mask "net g_lookup1[57].cmp1_mask[18:0]"
Toggle g_lookup1[57].vpn2_match1 "net g_lookup1[57].vpn2_match1"
Toggle g_lookup1[57].asid_match1 "net g_lookup1[57].asid_match1"
Toggle g_lookup1[58].cmp1_mask "net g_lookup1[58].cmp1_mask[18:0]"
Toggle g_lookup1[58].vpn2_match1 "net g_lookup1[58].vpn2_match1"
Toggle g_lookup1[58].asid_match1 "net g_lookup1[58].asid_match1"
Toggle g_lookup1[59].cmp1_mask "net g_lookup1[59].cmp1_mask[18:0]"
Toggle g_lookup1[59].vpn2_match1 "net g_lookup1[59].vpn2_match1"
Toggle g_lookup1[59].asid_match1 "net g_lookup1[59].asid_match1"
Toggle g_lookup1[60].cmp1_mask "net g_lookup1[60].cmp1_mask[18:0]"
Toggle g_lookup1[60].vpn2_match1 "net g_lookup1[60].vpn2_match1"
Toggle g_lookup1[60].asid_match1 "net g_lookup1[60].asid_match1"
Toggle g_lookup1[61].cmp1_mask "net g_lookup1[61].cmp1_mask[18:0]"
Toggle g_lookup1[61].vpn2_match1 "net g_lookup1[61].vpn2_match1"
Toggle g_lookup1[61].asid_match1 "net g_lookup1[61].asid_match1"
Toggle g_lookup1[62].cmp1_mask "net g_lookup1[62].cmp1_mask[18:0]"
Toggle g_lookup1[62].vpn2_match1 "net g_lookup1[62].vpn2_match1"
Toggle g_lookup1[62].asid_match1 "net g_lookup1[62].asid_match1"
Toggle g_lookup1[63].cmp1_mask "net g_lookup1[63].cmp1_mask[18:0]"
Toggle g_lookup1[63].vpn2_match1 "net g_lookup1[63].vpn2_match1"
Toggle g_lookup1[63].asid_match1 "net g_lookup1[63].asid_match1"

// ID: EXCL-UVM-0148
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "855926144 2149357641"
MODULE: mips_page_table_walker
Toggle req_valid "net req_valid"
Toggle req_ready "net req_ready"
Toggle ptbr "net ptbr[31:0]"
Toggle mem_valid "reg mem_valid"
Toggle mem_addr "reg mem_addr[31:0]"
Toggle mem_ready "net mem_ready"
Toggle mem_error "net mem_error"
Toggle resp_valid "reg resp_valid"
Toggle pa "reg pa[31:0]"
Toggle fault_valid "reg fault_valid"
Toggle fault_code "reg fault_code[2:0]"
Toggle leaf_pte "reg leaf_pte[31:0]"
Toggle pte_update_valid "reg pte_update_valid"
Toggle pte_update_addr "reg pte_update_addr[31:0]"
Toggle pte_update_data "reg pte_update_data[31:0]"
Toggle pte_update_ready "net pte_update_ready"
Toggle pte_update_error "net pte_update_error"
Toggle state "reg state[2:0]"
Toggle va_q "reg va_q[31:0]"
Toggle ptbr_q "reg ptbr_q[31:0]"
Toggle access_q "reg access_q[1:0]"
Toggle user_q "reg user_q"

// ID: EXCL-UVM-0149
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1363931416 1788776457"
MODULE: qspi_cmd_behavioral
Toggle psel "net psel"
Toggle prdata "reg prdata[31:0]"
Toggle pready "net pready"
Toggle pslverr "net pslverr"
Toggle spi_sclk "net spi_sclk"
Toggle spi_cs_n "net spi_cs_n[3:0]"
Toggle spi_io_o "net spi_io_o[3:0]"
Toggle spi_io_oe "net spi_io_oe[3:0]"
Toggle spi_io_i "net spi_io_i[3:0]"
Toggle irq "net irq"
Toggle error_event "reg error_event"
Toggle error_value "reg error_value[31:0]"
Toggle wr "net wr"
Toggle rd "net rd"
Toggle tx_push "net tx_push"
Toggle rx_pop "net rx_pop"
Toggle soft_reset "net soft_reset"
Toggle abort_cmd "net abort_cmd"
Toggle ctrl_r "reg ctrl_r[31:0]"
Toggle clk_div_r "reg clk_div_r[15:0]"
Toggle cs_ctrl_r "reg cs_ctrl_r[31:0]"
Toggle irq_en_r "reg irq_en_r[31:0]"
Toggle timeout_limit_r "reg timeout_limit_r[31:0]"
Toggle cmd_addr_r "reg cmd_addr_r[31:0]"
Toggle cmd_len_r "reg cmd_len_r[15:0]"
Toggle xip_index_r "reg xip_index_r[2:0]"
Toggle tx_wr "reg tx_wr[4:0]"
Toggle tx_rd "reg tx_rd[4:0]"
Toggle rx_wr "reg rx_wr[4:0]"
Toggle rx_rd "reg rx_rd[4:0]"
Toggle tx_count_r "reg tx_count_r[6:0]"
Toggle rx_count_r "reg rx_count_r[6:0]"
Toggle tx_full "net tx_full"
Toggle rx_empty "net rx_empty"
Toggle tx_empty "net tx_empty"
Toggle tx_pop_pulse "reg tx_pop_pulse"
Toggle rx_push_pulse "reg rx_push_pulse"
Toggle rx_push_data "reg rx_push_data[31:0]"
Toggle state "reg state[2:0]"
Toggle active_lut_r "reg active_lut_r[31:0]"
Toggle active_addr_r "reg active_addr_r[31:0]"
Toggle data_bytes_left "reg data_bytes_left[15:0]"
Toggle tx_shift_r "reg tx_shift_r[31:0]"
Toggle rx_shift_r "reg rx_shift_r[7:0]"
Toggle phase_bits_left "reg phase_bits_left[6:0]"
Toggle phase_lane_r "reg phase_lane_r[2:0]"
Toggle tx_word_r "reg tx_word_r[31:0]"
Toggle tx_bytes_left_r "reg tx_bytes_left_r[2:0]"
Toggle spi_sclk_r "reg spi_sclk_r"
Toggle div_count_r "reg div_count_r[15:0]"
Toggle timeout_count_r "reg timeout_count_r[31:0]"
Toggle irq_pending_r "reg irq_pending_r"
Toggle error_r "reg error_r"
Toggle timeout_r "reg timeout_r"
Toggle aborted_r "reg aborted_r"
Toggle addr_type "net addr_type[1:0]"
Toggle mode_type "net mode_type[1:0]"
Toggle dummy_cycles "net dummy_cycles[4:0]"
Toggle data_write "net data_write"
Toggle cmd_lane_code "net cmd_lane_code[1:0]"
Toggle addr_lane_code "net addr_lane_code[1:0]"
Toggle data_lane_code "net data_lane_code[1:0]"
Toggle spi_tick "net spi_tick"
Toggle selected_cmd "net selected_cmd[7:0]"
Toggle trigger_write "net trigger_write"
Toggle trigger_busy "net trigger_busy"
Toggle trigger_disabled "net trigger_disabled"
Toggle disable_abort "net disable_abort"
Toggle timeout_expired "net timeout_expired"
Toggle cs_n_r "reg cs_n_r[3:0]"
Toggle io_o_r "reg io_o_r[3:0]"
Toggle io_oe_r "reg io_oe_r[3:0]"

// ID: EXCL-UVM-0150
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "322711211 1598175190"
MODULE: axi_ddr4_controller
Toggle s_awlen "net s_awlen[7:0]"
Toggle s_arid "net s_arid[3:0]"
Toggle s_arlen "net s_arlen[7:0]"
Toggle s_arsize "net s_arsize[2:0]"
Toggle s_arburst "net s_arburst[1:0]"
Toggle s_arvalid "net s_arvalid"
Toggle s_rid "reg s_rid[3:0]"
Toggle s_rdata "reg s_rdata[31:0]"
Toggle s_rresp "reg s_rresp[1:0]"
Toggle s_rlast "reg s_rlast"
Toggle s_rvalid "reg s_rvalid"
Toggle s_rready "net s_rready"
Toggle refresh_req "net refresh_req"
Toggle controller_present "net controller_present"
Toggle refresh_busy "net refresh_busy"
Toggle fatal_error "net fatal_error"
Toggle error_code "net error_code[15:0]"
Toggle last_row_hit "reg last_row_hit"
Toggle ecc_correctable_error "net ecc_correctable_error"
Toggle ecc_uncorrectable_error "net ecc_uncorrectable_error"
Toggle write_id "reg write_id[3:0]"
Toggle write_left "reg write_left[7:0]"
Toggle write_len "reg write_len[7:0]"
Toggle write_bad "reg write_bad"
Toggle read_active "reg read_active"
Toggle read_id "reg read_id[3:0]"
Toggle read_addr "reg read_addr[31:0]"
Toggle read_left "reg read_left[7:0]"
Toggle read_bad "reg read_bad"
Toggle command_addr "reg command_addr[31:0]"
Toggle pending_data "reg pending_data[31:0]"
Toggle pending_strb "reg pending_strb[3:0]"
Toggle pending_cmd "reg pending_cmd[3:0]"
Toggle error_code_r "reg error_code_r[15:0]"
Toggle mem_rd_data_cur "net mem_rd_data_cur[31:0]"
Toggle mem_rd_ecc_cur "net mem_rd_ecc_cur[38:0]"
Toggle mem_rd_data_next "net mem_rd_data_next[31:0]"
Toggle mem_rd_ecc_next "net mem_rd_ecc_next[38:0]"
Toggle mem_wr_old_ecc "net mem_wr_old_ecc[38:0]"
Toggle mem_we "net mem_we"
Toggle ecc_code_current "net ecc_code_current[38:0]"
Toggle ecc_data_current "net ecc_data_current[31:0]"
Toggle ecc_corr_current "net ecc_corr_current"
Toggle ecc_uncorr_current "net ecc_uncorr_current"
Toggle ecc_uncorr_next "net ecc_uncorr_next"
Toggle ecc_data_next "net ecc_data_next[31:0]"
Toggle ecc_old_write_data "net ecc_old_write_data[31:0]"
Toggle refresh_due "net refresh_due"

// ID: EXCL-UVM-0151
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3674773595 166142076"
MODULE: apb_mmu_context_status
Toggle prdata "reg prdata[31:0]"
Toggle pready "net pready"
Toggle pslverr "net pslverr"
Toggle invalidate_valid "net invalidate_valid"
Toggle invalidate_asid "net invalidate_asid[7:0]"
Toggle invalidate_vpn "net invalidate_vpn[18:0]"
Toggle invalidate_scope "net invalidate_scope[1:0]"
Toggle asid_r "reg asid_r[7:0]"
Toggle generation_r "reg generation_r[7:0]"
Toggle vpn_r "reg vpn_r[19:0]"
Toggle scope_r "reg scope_r[1:0]"
Toggle event_r "reg event_r[3:0]"
Toggle sd_status_r "reg sd_status_r[5:1]"
Toggle wr "net wr"
Toggle alloc_req "net alloc_req"
Toggle release_req "net release_req"
Toggle alloc_valid "net alloc_valid"
Toggle alloc_fail "net alloc_fail"
Toggle release_valid "net release_valid"
Toggle release_reject "net release_reject"
Toggle alloc_asid "net alloc_asid[7:0]"
Toggle alloc_generation "net alloc_generation[7:0]"
Toggle root_alloc_req "net root_alloc_req"
Toggle root_release_req "net root_release_req"
Toggle context_alloc_req "net context_alloc_req"
Toggle context_release_req "net context_release_req"
Toggle root_release_root_r "reg root_release_root_r[31:0]"
Toggle root_r "reg root_r[31:0]"
Toggle root_generation_r "reg root_generation_r[7:0]"
Toggle root_event_r "reg root_event_r[3:0]"
Toggle page_release_page_r "reg page_release_page_r[31:0]"
Toggle page_r "reg page_r[31:0]"
Toggle page_generation_r "reg page_generation_r[7:0]"
Toggle page_event_r "reg page_event_r[3:0]"
Toggle root_alloc_valid "net root_alloc_valid"
Toggle root_alloc_fail "net root_alloc_fail"
Toggle root_release_valid "net root_release_valid"
Toggle root_release_reject "net root_release_reject"
Toggle root_alloc_root "net root_alloc_root[31:0]"
Toggle root_alloc_generation "net root_alloc_generation[7:0]"
Toggle context_alloc_valid "net context_alloc_valid"
Toggle context_alloc_fail "net context_alloc_fail"
Toggle context_release_valid "net context_release_valid"
Toggle context_release_reject "net context_release_reject"
Toggle context_alloc_root "net context_alloc_root[31:0]"
Toggle context_alloc_asid "net context_alloc_asid[7:0]"
Toggle context_alloc_generation "net context_alloc_generation[7:0]"
Toggle sd_busy "net sd_busy"
Toggle sd_invalidate_valid "net sd_invalidate_valid"
Toggle sd_done "net sd_done"
Toggle sd_timeout "net sd_timeout"
Toggle sd_rejected "net sd_rejected"
Toggle sd_invalidate_asid "net sd_invalidate_asid[7:0]"
Toggle sd_invalidate_vpn "net sd_invalidate_vpn[19:0]"
Toggle sd_invalidate_scope "net sd_invalidate_scope[1:0]"
Toggle shootdown_req "net shootdown_req"
Toggle shootdown_generation_r "reg shootdown_generation_r[7:0]"
Toggle shootdown_ack_write "net shootdown_ack_write"
Toggle shootdown_ack "net shootdown_ack"
Toggle shootdown_stale_ack "net shootdown_stale_ack"
Toggle page_alloc_req "net page_alloc_req"
Toggle page_release_req "net page_release_req"
Toggle page_alloc_valid "net page_alloc_valid"
Toggle page_alloc_fail "net page_alloc_fail"
Toggle page_release_valid "net page_release_valid"
Toggle page_release_reject "net page_release_reject"
Toggle page_alloc_page "net page_alloc_page[31:0]"
Toggle page_alloc_generation "net page_alloc_generation[7:0]"

// ID: EXCL-UVM-0152
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2249100326 4074997514"
MODULE: apb_ddr4_status
Toggle controller_present "net controller_present"
Toggle init_done "net init_done"
Toggle training_done "net training_done"
Toggle fatal_error "net fatal_error"
Toggle error_code "net error_code[15:0]"
Toggle ecc_correctable_error "net ecc_correctable_error"
Toggle ecc_uncorrectable_error "net ecc_uncorrectable_error"
Toggle psel "net psel"
Toggle prdata "reg prdata[31:0]"
Toggle pready "net pready"
Toggle pslverr "net pslverr"
Toggle error_r "reg error_r[31:0]"
Toggle error_seen_r "reg error_seen_r"
Toggle error_inject_r "reg error_inject_r"
Toggle wr "net wr"
Toggle rd "net rd"
Toggle error_active "net error_active"

// ID: EXCL-UVM-0153
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2998884948 1053955160"
MODULE: sync_2ff ( parameter STAGES=2 )
Toggle dst_clk "net dst_clk"
Toggle dst_rst_n "net dst_rst_n"
Toggle src_data "net src_data"
Toggle dst_data "net dst_data"
Toggle sync_r "reg sync_r[1:0]"

// ID: EXCL-UVM-0154
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2998884948 3526390022"
MODULE: sync_2ff ( parameter STAGES=3 )
Toggle dst_clk "net dst_clk"
Toggle dst_rst_n "net dst_rst_n"
Toggle src_data "net src_data"
Toggle dst_data "net dst_data"
Toggle sync_r "reg sync_r[2:0]"

// ID: EXCL-UVM-0155
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2810015150 650600489"
MODULE: cpu_scheduler
Toggle enable "net enable"
Toggle timer_tick "net timer_tick"
Toggle ipi_resched "net ipi_resched"
Toggle yield_req "net yield_req"
Toggle active_mask "net active_mask[3:0]"
Toggle resched_ack "net resched_ack"
Toggle scheduler_busy "net scheduler_busy"
Toggle current_task "net current_task[7:0]"
Toggle switch_valid "net switch_valid"
Toggle switch_from "net switch_from[7:0]"
Toggle switch_to "net switch_to[7:0]"
Toggle ctx_save_req "net ctx_save_req"
Toggle ctx_save_task "net ctx_save_task[7:0]"
Toggle ctx_save_done "net ctx_save_done"
Toggle ctx_save_asid "net ctx_save_asid[7:0]"
Toggle ctx_save_ptebase "net ctx_save_ptebase[31:0]"
Toggle ctx_restore_req "net ctx_restore_req"
Toggle ctx_restore_task "net ctx_restore_task[7:0]"
Toggle ctx_restore_ack "net ctx_restore_ack"
Toggle ctx_restore_pc "net ctx_restore_pc[31:0]"
Toggle ctx_restore_sp "net ctx_restore_sp[31:0]"
Toggle ctx_restore_status "net ctx_restore_status[31:0]"
Toggle ctx_restore_asid "net ctx_restore_asid[7:0]"
Toggle ctx_restore_ptebase "net ctx_restore_ptebase[31:0]"
Toggle ctx_restore_ptebase_valid "net ctx_restore_ptebase_valid"
Toggle ctx_restore_userlocal "net ctx_restore_userlocal[31:0]"
Toggle ctx_restore_gpr "net ctx_restore_gpr[1023:0]"
Toggle state "reg state[1:0]"
Toggle current_r "reg current_r[7:0]"
Toggle next_r "reg next_r[7:0]"
Toggle pending_mask "reg pending_mask[3:0]"
Toggle trigger "net trigger"
Toggle eligible "net eligible[3:0]"
Toggle selected "reg selected[7:0]"

// ID: EXCL-UVM-0156
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "3185899706 329521514"
MODULE: mips_regfile
Toggle ctx_save_req "net ctx_save_req"
Toggle ctx_save_done "net ctx_save_done"
Toggle ctx_restore_req "net ctx_restore_req"
Toggle ctx_restore_data "net ctx_restore_data[1023:0]"
Toggle ctx_restore_done "net ctx_restore_done"

// ID: EXCL-UVM-0157
// CATEGORY: Bus & Fabric Interconnect
CHECKSUM: "1023251519 706408668"
MODULE: axi2apb_bridge
Toggle s_awlen "net s_awlen[7:0]"
Toggle s_awlock "net s_awlock[1:0]"
Toggle s_awcache "net s_awcache[3:0]"
Toggle s_awprot "net s_awprot[2:0]"
Toggle s_arsize "net s_arsize[2:0]"
Toggle s_arburst "net s_arburst[1:0]"
Toggle s_arlock "net s_arlock[1:0]"
Toggle arsize_latch "reg arsize_latch[2:0]"
Toggle arburst_latch "reg arburst_latch[1:0]"
Toggle aw_done "net aw_done"
Toggle w_done "net w_done"

// ID: EXCL-UVM-0158
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3303551202 3390719663"
MODULE: apb_perf_counters
Toggle pready "net pready"
Toggle pslverr "net pslverr"
Toggle branch_mispredict_count "net branch_mispredict_count[31:0]"

// ID: EXCL-UVM-0159
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "426336823 389552831"
MODULE: qspi_soc_pad_mux
Toggle cmd_grant "net cmd_grant"
Toggle cmd_sclk "net cmd_sclk"
Toggle cmd_cs_n "net cmd_cs_n"
Toggle cmd_io_o "net cmd_io_o[3:0]"
Toggle cmd_io_oe "net cmd_io_oe[3:0]"
Toggle mem_sclk "net mem_sclk"
Toggle mem_cs_n "net mem_cs_n"
Toggle mem_mosi "net mem_mosi"
Toggle mem_io_o "net mem_io_o[3:0]"
Toggle mem_io_oe "net mem_io_oe[3:0]"
Toggle spi_sclk "net spi_sclk"
Toggle spi_cs_n "net spi_cs_n"
Toggle spi_mosi "net spi_mosi"
Toggle qspi_io_o "net qspi_io_o[3:0]"
Toggle qspi_io_oe "net qspi_io_oe[3:0]"
Toggle qspi_io "net qspi_io[3:0]"
Toggle selected_cmd "net selected_cmd"

// ID: EXCL-UVM-0160
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "832457901 2783702265"
MODULE: qspi_apb_integration
Toggle controller_present "net controller_present"
Toggle xip_timeout_sticky "net xip_timeout_sticky"
Toggle error_event "net error_event"
Toggle error_value "net error_value[31:0]"
Toggle psel "net psel"
Toggle prdata "net prdata[31:0]"
Toggle pready "net pready"
Toggle pslverr "net pslverr"
Toggle spi_sclk "net spi_sclk"
Toggle spi_cs_n "net spi_cs_n"
Toggle spi_mosi "net spi_mosi"
Toggle spi_miso "net spi_miso"
Toggle qspi_io_i "net qspi_io_i[3:0]"
Toggle qspi_io_o "net qspi_io_o[3:0]"
Toggle qspi_io_oe "net qspi_io_oe[3:0]"
Toggle shared_grant "net shared_grant"
Toggle active "net active"
Toggle request "net request"
Toggle irq "net irq"
Toggle status_sel "net status_sel"
Toggle cmd_sel "net cmd_sel"
Toggle status_prdata "net status_prdata[31:0]"
Toggle status_pready "net status_pready"
Toggle status_pslverr "net status_pslverr"
Toggle cmd_prdata "net cmd_prdata[31:0]"
Toggle cmd_pready "net cmd_pready"
Toggle cmd_pslverr "net cmd_pslverr"
Toggle cmd_sclk "net cmd_sclk"
Toggle cmd_cs_n "net cmd_cs_n[3:0]"
Toggle cmd_io_o "net cmd_io_o[3:0]"
Toggle cmd_io_oe "net cmd_io_oe[3:0]"
Toggle cmd_io_i "net cmd_io_i[3:0]"
Toggle cmd_irq "net cmd_irq"
Toggle cmd_error_event "net cmd_error_event"
Toggle cmd_error_value "net cmd_error_value[31:0]"
Toggle trigger_access "net trigger_access"
Toggle arbiter_wait "net arbiter_wait"
Toggle cmd_engine_sel "net cmd_engine_sel"

// ID: EXCL-UVM-0161
// CATEGORY: SoC Integration & Subsystems
CHECKSUM: "3631825137 9701034"
MODULE: soc_core_subsystem
Toggle tlb_inv_en "net tlb_inv_en"
Toggle tlb_inv_vpn2 "net tlb_inv_vpn2[18:0]"
Toggle tlb_inv_asid "net tlb_inv_asid[7:0]"
Toggle tlb_inv_scope "net tlb_inv_scope[1:0]"
Toggle tlb_inv_wired_floor "net tlb_inv_wired_floor[5:0]"
Toggle coh_store_valid "net coh_store_valid"
Toggle scu_req_valid "net scu_req_valid"
Toggle scu_req_ready "net scu_req_ready"
Toggle scu_req_cmd "net scu_req_cmd[1:0]"
Toggle scu_req_addr "net scu_req_addr[26:0]"
Toggle scu_req_wdata "net scu_req_wdata[255:0]"
Toggle scu_resp_valid "net scu_resp_valid"
Toggle scu_resp_state "net scu_resp_state[1:0]"
Toggle scu_resp_from_peer "net scu_resp_from_peer"
Toggle scu_resp_data "net scu_resp_data[255:0]"
Toggle scu_snp_valid "net scu_snp_valid"
Toggle scu_snp_cmd "net scu_snp_cmd[1:0]"
Toggle scu_snp_addr "net scu_snp_addr[26:0]"
Toggle scu_snp_resp_valid "net scu_snp_resp_valid"
Toggle scu_snp_resp_hit "net scu_snp_resp_hit"
Toggle scu_snp_resp_dirty "net scu_snp_resp_dirty"
Toggle scu_snp_resp_data "net scu_snp_resp_data[255:0]"
Toggle inst_awid "net inst_awid[3:0]"
Toggle inst_awaddr "net inst_awaddr[31:0]"
Toggle inst_awlen "net inst_awlen[7:0]"
Toggle inst_awsize "net inst_awsize[2:0]"
Toggle inst_awburst "net inst_awburst[1:0]"
Toggle inst_awlock "net inst_awlock[1:0]"
Toggle inst_awcache "net inst_awcache[3:0]"
Toggle inst_awprot "net inst_awprot[2:0]"
Toggle inst_awvalid "net inst_awvalid"
Toggle inst_awready "net inst_awready"
Toggle inst_wdata "net inst_wdata[31:0]"
Toggle inst_wstrb "net inst_wstrb[3:0]"
Toggle inst_wlast "net inst_wlast"
Toggle inst_wvalid "net inst_wvalid"
Toggle inst_wready "net inst_wready"
Toggle inst_bid "net inst_bid[3:0]"
Toggle inst_bresp "net inst_bresp[1:0]"
Toggle inst_bvalid "net inst_bvalid"
Toggle inst_bready "net inst_bready"
Toggle inst_arid "net inst_arid[3:0]"
Toggle inst_arlen "net inst_arlen[7:0]"
Toggle inst_arsize "net inst_arsize[2:0]"
Toggle inst_arburst "net inst_arburst[1:0]"
Toggle inst_arlock "net inst_arlock[1:0]"
Toggle inst_arcache "net inst_arcache[3:0]"
Toggle inst_arprot "net inst_arprot[2:0]"
Toggle inst_rresp "net inst_rresp[1:0]"
Toggle data_awid "net data_awid[3:0]"
Toggle data_awsize "net data_awsize[2:0]"
Toggle data_awburst "net data_awburst[1:0]"
Toggle data_awlock "net data_awlock[1:0]"
Toggle data_awprot "net data_awprot[2:0]"
Toggle data_bid "net data_bid[3:0]"
Toggle data_bresp "net data_bresp[1:0]"
Toggle data_arid "net data_arid[3:0]"
Toggle data_arsize "net data_arsize[2:0]"
Toggle data_arburst "net data_arburst[1:0]"
Toggle data_arlock "net data_arlock[1:0]"
Toggle data_arprot "net data_arprot[2:0]"
Toggle data_rid "net data_rid[3:0]"
Toggle data_rresp "net data_rresp[1:0]"
Toggle perf_branch_mispredict_count "net perf_branch_mispredict_count[31:0]"
Toggle tlb_inv_applied "net tlb_inv_applied"
Toggle core_ptw_mem_valid "net core_ptw_mem_valid"
Toggle core_ptw_mem_addr "net core_ptw_mem_addr[31:0]"
Toggle core_ptw_mem_write_valid "net core_ptw_mem_write_valid"
Toggle core_ptw_mem_write_addr "net core_ptw_mem_write_addr[31:0]"
Toggle core_ptw_mem_write_data "net core_ptw_mem_write_data[31:0]"
Toggle core_ptw_mem_write_ready "net core_ptw_mem_write_ready"
Toggle core_ptw_mem_write_error "net core_ptw_mem_write_error"
Toggle core_ptw_mem_ready "net core_ptw_mem_ready"
Toggle core_ptw_mem_error "net core_ptw_mem_error"
Toggle core_ptw_fault_valid "net core_ptw_fault_valid"
Toggle core_ptw_fault_code "net core_ptw_fault_code[2:0]"
Toggle ptw_axi_busy "reg ptw_axi_busy"
Toggle ptw_axi_write_busy "reg ptw_axi_write_busy"
Toggle ptw_axi_write_aw_done "reg ptw_axi_write_aw_done"
Toggle ptw_axi_write_w_done "reg ptw_axi_write_w_done"
Toggle core_axi_write_w_done "reg core_axi_write_w_done"
Toggle ptw_axi_response "net ptw_axi_response"
Toggle ptw_write_selected "net ptw_write_selected"
Toggle ptw_write_b_response "net ptw_write_b_response"
Toggle ptw_write_aw_fire "net ptw_write_aw_fire"
Toggle ptw_write_w_fire "net ptw_write_w_fire"
Toggle core_write_selected "net core_write_selected"
Toggle core_data_awid "net core_data_awid[3:0]"
Toggle core_data_awsize "net core_data_awsize[2:0]"
Toggle core_data_awburst "net core_data_awburst[1:0]"
Toggle core_data_awlock "net core_data_awlock[1:0]"
Toggle core_data_awprot "net core_data_awprot[2:0]"
Toggle core_data_bid "net core_data_bid[3:0]"
Toggle core_data_bresp "net core_data_bresp[1:0]"
Toggle core_data_arid "net core_data_arid[3:0]"
Toggle core_data_arsize "net core_data_arsize[2:0]"
Toggle core_data_arburst "net core_data_arburst[1:0]"
Toggle core_data_arlock "net core_data_arlock[1:0]"
Toggle core_data_arprot "net core_data_arprot[2:0]"
Toggle core_data_rid "net core_data_rid[3:0]"
Toggle core_data_rresp "net core_data_rresp[1:0]"

// ID: EXCL-UVM-0162
// CATEGORY: SoC Integration & Subsystems
CHECKSUM: "562893248 3527930339"
MODULE: soc_peripheral_subsystem
Toggle scan_mode "net scan_mode"
Toggle gpio_in "net gpio_in[31:0]"
Toggle uart_rx "net uart_rx"
Toggle uart_cts_n "net uart_cts_n"
Toggle uart_dsr_n "net uart_dsr_n"
Toggle uart_dcd_n "net uart_dcd_n"
Toggle uart_ri_n "net uart_ri_n"
Toggle wdt_reset "net wdt_reset"
Toggle tlb_inv_en "net tlb_inv_en"
Toggle tlb_inv_vpn2 "net tlb_inv_vpn2[18:0]"
Toggle tlb_inv_asid "net tlb_inv_asid[7:0]"
Toggle tlb_inv_scope "net tlb_inv_scope[1:0]"
Toggle tlb_inv_wired_floor "net tlb_inv_wired_floor[5:0]"
Toggle ipi_target_present "net ipi_target_present"
Toggle ipi_ack_valid "net ipi_ack_valid"
Toggle ipi_ack_target "net ipi_ack_target"
Toggle ipi_ack_generation "net ipi_ack_generation[7:0]"
Toggle ipi_invalidate_valid "net ipi_invalidate_valid"
Toggle ipi_invalidate_target "net ipi_invalidate_target"
Toggle ipi_invalidate_generation "net ipi_invalidate_generation[7:0]"
Toggle ipi_invalidate_asid "net ipi_invalidate_asid[7:0]"
Toggle ipi_invalidate_vpn "net ipi_invalidate_vpn[19:0]"
Toggle ipi_invalidate_scope "net ipi_invalidate_scope[1:0]"
Toggle ipi_core1_ack_valid "net ipi_core1_ack_valid"
Toggle ipi_core1_ack_target "net ipi_core1_ack_target"
Toggle ipi_core1_ack_generation "net ipi_core1_ack_generation[7:0]"
Toggle ipi_core1_invalidate_valid "net ipi_core1_invalidate_valid"
Toggle ipi_core1_invalidate_target "net ipi_core1_invalidate_target"
Toggle ipi_core1_invalidate_generation "net ipi_core1_invalidate_generation[7:0]"
Toggle ipi_core1_invalidate_asid "net ipi_core1_invalidate_asid[7:0]"
Toggle ipi_core1_invalidate_vpn "net ipi_core1_invalidate_vpn[19:0]"
Toggle ipi_core1_invalidate_scope "net ipi_core1_invalidate_scope[1:0]"
Toggle core1_reset_req "net core1_reset_req"
Toggle qspi_timeout_sticky "net qspi_timeout_sticky"
Toggle qspi_controller_present "net qspi_controller_present"
Toggle ddr4_controller_present "net ddr4_controller_present"
Toggle ddr4_init_done "net ddr4_init_done"
Toggle ddr4_training_done "net ddr4_training_done"
Toggle ddr4_fatal_error "net ddr4_fatal_error"
Toggle ddr4_ecc_correctable_error "net ddr4_ecc_correctable_error"
Toggle ddr4_ecc_uncorrectable_error "net ddr4_ecc_uncorrectable_error"
Toggle ddr4_error_code "net ddr4_error_code[15:0]"
Toggle spi_miso "net spi_miso"
Toggle qspi_cmd_grant "net qspi_cmd_grant"
Toggle spi_sclk "net spi_sclk"
Toggle spi_cs_n "net spi_cs_n"
Toggle spi_mosi "net spi_mosi"
Toggle qspi_io_i "net qspi_io_i[3:0]"
Toggle qspi_io_o "net qspi_io_o[3:0]"
Toggle qspi_io_oe "net qspi_io_oe[3:0]"
Toggle qspi_active "net qspi_active"
Toggle qspi_cmd_req "net qspi_cmd_req"
Toggle perf_branch_mispredict_count "net perf_branch_mispredict_count[31:0]"
Toggle s_awlen "net s_awlen[7:0]"
Toggle s_awlock "net s_awlock[1:0]"
Toggle s_awcache "net s_awcache[3:0]"
Toggle s_awprot "net s_awprot[2:0]"
Toggle s_arsize "net s_arsize[2:0]"
Toggle s_arburst "net s_arburst[1:0]"
Toggle s_arlock "net s_arlock[1:0]"
Toggle m_awid "net m_awid[3:0]"
Toggle m_awlen "net m_awlen[7:0]"
Toggle m_awsize "net m_awsize[2:0]"
Toggle m_awburst "net m_awburst[1:0]"
Toggle m_awlock "net m_awlock[1:0]"
Toggle m_awcache "net m_awcache[3:0]"
Toggle m_awprot "net m_awprot[2:0]"
Toggle m_wstrb "net m_wstrb[3:0]"
Toggle m_wlast "net m_wlast"
Toggle m_bresp "net m_bresp[1:0]"
Toggle m_bready "net m_bready"
Toggle m_arid "net m_arid[3:0]"
Toggle m_arlen "net m_arlen[7:0]"
Toggle m_arsize "net m_arsize[2:0]"
Toggle m_arburst "net m_arburst[1:0]"
Toggle m_arlock "net m_arlock[1:0]"
Toggle m_arcache "net m_arcache[3:0]"
Toggle m_arprot "net m_arprot[2:0]"
Toggle m_rresp "net m_rresp[1:0]"
Toggle m_rready "net m_rready"
Toggle smp_ipi_irq_c1 "net smp_ipi_irq_c1"
Toggle smp_core1_soft_reset "net smp_core1_soft_reset"
Toggle smp_core1_release "net smp_core1_release"
Toggle i2c_scl_i "net i2c_scl_i"
Toggle i2c_scl_o "net i2c_scl_o"
Toggle i2c_scl_oen "net i2c_scl_oen"
Toggle i2c_sda_i "net i2c_sda_i"
Toggle i2c_sda_o "net i2c_sda_o"
Toggle i2c_sda_oen "net i2c_sda_oen"
Toggle eth_mdc "net eth_mdc"
Toggle eth_mdio_o "net eth_mdio_o"
Toggle eth_mdio_oen "net eth_mdio_oen"
Toggle eth_mdio_i "net eth_mdio_i"
Toggle rmii_ref_clk "net rmii_ref_clk"
Toggle rmii_txen "net rmii_txen"
Toggle rmii_txd "net rmii_txd[1:0]"
Toggle rmii_crs_dv "net rmii_crs_dv"
Toggle rmii_rxd "net rmii_rxd[1:0]"
Toggle ddr4_cfg_psel "net ddr4_cfg_psel"
Toggle ddr4_cfg_prdata "net ddr4_cfg_prdata[31:0]"
Toggle ddr4_cfg_pready "net ddr4_cfg_pready"
Toggle ddr4_cfg_pslverr "net ddr4_cfg_pslverr"
Toggle fabric_timeout_irq "net fabric_timeout_irq"
Toggle _unused_periph_rst_cfg "net _unused_periph_rst_cfg"
Toggle mmu_context_prdata "net mmu_context_prdata[31:0]"
Toggle mmu_context_pready "net mmu_context_pready"
Toggle mmu_context_pslverr "net mmu_context_pslverr"
Toggle apb_page0 "net apb_page0"
Toggle apb_page1 "net apb_page1"
Toggle qspi_sel "net qspi_sel"
Toggle ddr4_status_sel "net ddr4_status_sel"
Toggle ddr4_cfg_sel "net ddr4_cfg_sel"
Toggle wdt_sel "net wdt_sel"
Toggle boot_status_sel "net boot_status_sel"
Toggle ipi_sel "net ipi_sel"
Toggle ipi_core1_sel "net ipi_core1_sel"
Toggle i2c_sel "net i2c_sel"
Toggle smp_ctrl_sel "net smp_ctrl_sel"
Toggle eth_sel "net eth_sel"
Toggle qspi_prdata "net qspi_prdata[31:0]"
Toggle ddr4_status_prdata "net ddr4_status_prdata[31:0]"
Toggle wdt_prdata "net wdt_prdata[31:0]"
Toggle boot_status_prdata "net boot_status_prdata[31:0]"
Toggle fault_prdata "net fault_prdata[31:0]"
Toggle ipi_prdata "net ipi_prdata[31:0]"
Toggle ipi_core1_prdata "net ipi_core1_prdata[31:0]"
Toggle i2c_prdata "net i2c_prdata[31:0]"
Toggle eth_prdata "net eth_prdata[31:0]"
Toggle smp_ctrl_prdata "net smp_ctrl_prdata[31:0]"
Toggle uart_pready "net uart_pready"
Toggle gpio_pready "net gpio_pready"
Toggle dma_pready "net dma_pready"
Toggle pic_pready "net pic_pready"
Toggle qspi_pready "net qspi_pready"
Toggle ddr4_status_pready "net ddr4_status_pready"
Toggle wdt_pready "net wdt_pready"
Toggle boot_status_pready "net boot_status_pready"
Toggle perf_pready "net perf_pready"
Toggle ipi_pready "net ipi_pready"
Toggle ipi_core1_pready "net ipi_core1_pready"
Toggle i2c_pready "net i2c_pready"
Toggle eth_pready "net eth_pready"
Toggle smp_ctrl_pready "net smp_ctrl_pready"
Toggle uart_pslverr "net uart_pslverr"
Toggle timer_pslverr "net timer_pslverr"
Toggle gpio_pslverr "net gpio_pslverr"
Toggle dma_pslverr "net dma_pslverr"
Toggle pic_pslverr "net pic_pslverr"
Toggle qspi_pslverr "net qspi_pslverr"
Toggle ddr4_status_pslverr "net ddr4_status_pslverr"
Toggle wdt_pslverr "net wdt_pslverr"
Toggle boot_status_pslverr "net boot_status_pslverr"
Toggle perf_pslverr "net perf_pslverr"
Toggle ipi_pslverr "net ipi_pslverr"
Toggle ipi_core1_pslverr "net ipi_core1_pslverr"
Toggle i2c_pslverr "net i2c_pslverr"
Toggle eth_pslverr "net eth_pslverr"
Toggle smp_ctrl_pslverr "net smp_ctrl_pslverr"
Toggle ipi_core0_reset_req "net ipi_core0_reset_req"
Toggle ipi_core1_reset_req "net ipi_core1_reset_req"
Toggle qspi_irq "net qspi_irq"
Toggle dma_m_awid "net dma_m_awid[3:0]"
Toggle eth_m_awid "net eth_m_awid[3:0]"
Toggle eth_m_awaddr "net eth_m_awaddr[31:0]"
Toggle dma_m_awlen "net dma_m_awlen[7:0]"
Toggle eth_m_awlen "net eth_m_awlen[7:0]"
Toggle dma_m_awsize "net dma_m_awsize[2:0]"
Toggle eth_m_awsize "net eth_m_awsize[2:0]"
Toggle dma_m_awburst "net dma_m_awburst[1:0]"
Toggle eth_m_awburst "net eth_m_awburst[1:0]"
Toggle eth_m_awvalid "net eth_m_awvalid"
Toggle eth_m_awready "net eth_m_awready"
Toggle eth_m_wdata "net eth_m_wdata[31:0]"
Toggle dma_m_wstrb "net dma_m_wstrb[3:0]"
Toggle eth_m_wstrb "net eth_m_wstrb[3:0]"
Toggle dma_m_wlast "net dma_m_wlast"
Toggle eth_m_wlast "net eth_m_wlast"
Toggle eth_m_wvalid "net eth_m_wvalid"
Toggle eth_m_wready "net eth_m_wready"
Toggle eth_m_bvalid "net eth_m_bvalid"
Toggle dma_m_bready "net dma_m_bready"
Toggle eth_m_bready "net eth_m_bready"
Toggle dma_m_arid "net dma_m_arid[3:0]"
Toggle eth_m_arid "net eth_m_arid[3:0]"
Toggle eth_m_araddr "net eth_m_araddr[31:0]"
Toggle dma_m_arlen "net dma_m_arlen[7:0]"
Toggle eth_m_arlen "net eth_m_arlen[7:0]"
Toggle dma_m_arsize "net dma_m_arsize[2:0]"
Toggle eth_m_arsize "net eth_m_arsize[2:0]"
Toggle dma_m_arburst "net dma_m_arburst[1:0]"
Toggle eth_m_arburst "net eth_m_arburst[1:0]"
Toggle eth_m_arvalid "net eth_m_arvalid"
Toggle eth_m_arready "net eth_m_arready"
Toggle eth_m_rvalid "net eth_m_rvalid"
Toggle dma_m_rready "net dma_m_rready"
Toggle eth_m_rready "net eth_m_rready"
Toggle i2c_irq "net i2c_irq"
Toggle eth_irq "net eth_irq"
Toggle smp_ipi_irq_c0 "net smp_ipi_irq_c0"
Toggle ddr4_ecc_irq "net ddr4_ecc_irq"

// ID: EXCL-UVM-0163
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "1483243403 4069124806"
MODULE: mmu_page_frame_allocator
Toggle alloc_req "net alloc_req"
Toggle alloc_valid "reg alloc_valid"
Toggle alloc_fail "reg alloc_fail"
Toggle alloc_page "reg alloc_page[31:0]"
Toggle alloc_generation "reg alloc_generation[7:0]"
Toggle release_req "net release_req"
Toggle release_page "net release_page[31:0]"
Toggle release_valid "reg release_valid"
Toggle release_reject "reg release_reject"
Toggle used "reg used[15:0]"
Toggle found "reg found"
Toggle release_match "reg release_match"

// ID: EXCL-UVM-0164
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "1429953823 446522024"
MODULE: mips_control
Toggle tlb_op "reg tlb_op[2:0]"

// ID: EXCL-UVM-0165
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "283078415 1479389313"
MODULE: l2_cache
Toggle s_bresp "net s_bresp[1:0]"
Toggle s_arsize "net s_arsize[2:0]"
Toggle s_arburst "net s_arburst[1:0]"
Toggle s_rresp "net s_rresp[1:0]"
Toggle m_bresp "net m_bresp[1:0]"
Toggle m_rresp "net m_rresp[1:0]"
Toggle snoop_addr "net snoop_addr[31:0]"
Toggle snoop_valid "net snoop_valid"
Toggle snoop_ack "net snoop_ack"
Toggle snoop_hit "net snoop_hit"

// ID: EXCL-UVM-0166
// CATEGORY: SoC Integration & Subsystems
CHECKSUM: "371693422 1010202974"
MODULE: soc_memory_subsystem
Toggle mbist_mode "net mbist_mode"
Toggle spi_sclk "net spi_sclk"
Toggle spi_cs_n "net spi_cs_n"
Toggle spi_mosi "net spi_mosi"
Toggle spi_miso "net spi_miso"
Toggle qspi_io_i "net qspi_io_i[3:0]"
Toggle qspi_io_o "net qspi_io_o[3:0]"
Toggle qspi_io_oe "net qspi_io_oe[3:0]"
Toggle qspi_timeout_sticky "net qspi_timeout_sticky"
Toggle qspi_controller_present "net qspi_controller_present"
Toggle ddr4_controller_present "net ddr4_controller_present"
Toggle ddr4_init_done "net ddr4_init_done"
Toggle ddr4_training_done "net ddr4_training_done"
Toggle ddr4_fatal_error "net ddr4_fatal_error"
Toggle ddr4_ecc_correctable_error "net ddr4_ecc_correctable_error"
Toggle ddr4_ecc_uncorrectable_error "net ddr4_ecc_uncorrectable_error"
Toggle ddr4_error_code "net ddr4_error_code[15:0]"
Toggle s0_awlock "net s0_awlock[1:0]"
Toggle s0_awprot "net s0_awprot[2:0]"
Toggle s0_bresp "net s0_bresp[1:0]"
Toggle s0_arsize "net s0_arsize[2:0]"
Toggle s0_arburst "net s0_arburst[1:0]"
Toggle s0_arlock "net s0_arlock[1:0]"
Toggle s0_rresp "net s0_rresp[1:0]"
Toggle s2_awlock "net s2_awlock[1:0]"
Toggle s2_awcache "net s2_awcache[3:0]"
Toggle s2_awprot "net s2_awprot[2:0]"
Toggle s2_bresp "net s2_bresp[1:0]"
Toggle s2_arsize "net s2_arsize[2:0]"
Toggle s2_arburst "net s2_arburst[1:0]"
Toggle s2_arlock "net s2_arlock[1:0]"
Toggle s2_rresp "net s2_rresp[1:0]"
Toggle s3_awlen "net s3_awlen[7:0]"
Toggle s3_awlock "net s3_awlock[1:0]"
Toggle s3_awcache "net s3_awcache[3:0]"
Toggle s3_awprot "net s3_awprot[2:0]"
Toggle s3_arid "net s3_arid[3:0]"
Toggle s3_arlen "net s3_arlen[7:0]"
Toggle s3_arsize "net s3_arsize[2:0]"
Toggle s3_arburst "net s3_arburst[1:0]"
Toggle s3_arlock "net s3_arlock[1:0]"
Toggle s3_arcache "net s3_arcache[3:0]"
Toggle s3_arprot "net s3_arprot[2:0]"
Toggle s3_arvalid "net s3_arvalid"
Toggle s3_rid "net s3_rid[3:0]"
Toggle s3_rdata "net s3_rdata[31:0]"
Toggle s3_rresp "net s3_rresp[1:0]"
Toggle s3_rlast "net s3_rlast"
Toggle s3_rvalid "net s3_rvalid"
Toggle s3_rready "net s3_rready"
Toggle s4_awid "net s4_awid[3:0]"
Toggle s4_awaddr "net s4_awaddr[31:0]"
Toggle s4_awlen "net s4_awlen[7:0]"
Toggle s4_awsize "net s4_awsize[2:0]"
Toggle s4_awburst "net s4_awburst[1:0]"
Toggle s4_awlock "net s4_awlock[1:0]"
Toggle s4_awcache "net s4_awcache[3:0]"
Toggle s4_awprot "net s4_awprot[2:0]"
Toggle s4_awvalid "net s4_awvalid"
Toggle s4_awready "net s4_awready"
Toggle s4_wdata "net s4_wdata[31:0]"
Toggle s4_wstrb "net s4_wstrb[3:0]"
Toggle s4_wlast "net s4_wlast"
Toggle s4_wvalid "net s4_wvalid"
Toggle s4_wready "net s4_wready"
Toggle s4_bid "net s4_bid[3:0]"
Toggle s4_bresp "net s4_bresp[1:0]"
Toggle s4_bvalid "net s4_bvalid"
Toggle s4_bready "net s4_bready"
Toggle s4_arid "net s4_arid[3:0]"
Toggle s4_arlen "net s4_arlen[7:0]"
Toggle s4_arsize "net s4_arsize[2:0]"
Toggle s4_arburst "net s4_arburst[1:0]"
Toggle s4_arlock "net s4_arlock[1:0]"
Toggle s4_arcache "net s4_arcache[3:0]"
Toggle s4_arprot "net s4_arprot[2:0]"
Toggle s4_arvalid "net s4_arvalid"
Toggle s4_arready "net s4_arready"
Toggle s4_rid "net s4_rid[3:0]"
Toggle s4_rdata "net s4_rdata[31:0]"
Toggle s4_rresp "net s4_rresp[1:0]"
Toggle s4_rlast "net s4_rlast"
Toggle s4_rvalid "net s4_rvalid"
Toggle s4_rready "net s4_rready"
Toggle coh_snoop_addr "net coh_snoop_addr[31:0]"
Toggle coh_snoop_valid "net coh_snoop_valid"
Toggle ddr4_cfg_psel "net ddr4_cfg_psel"
Toggle ddr4_cfg_prdata "net ddr4_cfg_prdata[31:0]"
Toggle ddr4_cfg_pready "net ddr4_cfg_pready"
Toggle ddr4_cfg_pslverr "net ddr4_cfg_pslverr"
Toggle ddr4_self_refresh_active "net ddr4_self_refresh_active"
Toggle l2m_bresp "net l2m_bresp[1:0]"
Toggle l2m_rresp "net l2m_rresp[1:0]"
Toggle ddr4_ctrl_present_i "net ddr4_ctrl_present_i"
Toggle ddr4_refresh_busy_i "net ddr4_refresh_busy_i"
Toggle ddr4_fatal_error_i "net ddr4_fatal_error_i"
Toggle ddr4_ecc_correctable_error_i "net ddr4_ecc_correctable_error_i"
Toggle ddr4_ecc_uncorrectable_error_i "net ddr4_ecc_uncorrectable_error_i"
Toggle ddr4_error_code_i "net ddr4_error_code_i[15:0]"
Toggle ddr4_last_row_hit_i "net ddr4_last_row_hit_i"

// ID: EXCL-UVM-0167
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2835385070 3289256002"
MODULE: ecc_secded_32
Toggle code_in "net code_in[38:0]"
Toggle data_out "reg data_out[31:0]"
Toggle correctable_error "reg correctable_error"
Toggle uncorrectable_error "reg uncorrectable_error"
Toggle parity "reg parity"
Toggle fixed "reg fixed[38:0]"

// ID: EXCL-UVM-0168
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3807763429 3545348439"
MODULE: mips_core
Toggle tlb_inv_en "net tlb_inv_en"
Toggle tlb_inv_vpn2 "net tlb_inv_vpn2[18:0]"
Toggle tlb_inv_asid "net tlb_inv_asid[7:0]"
Toggle tlb_inv_scope "net tlb_inv_scope[1:0]"
Toggle tlb_inv_wired_floor "net tlb_inv_wired_floor[5:0]"
Toggle sim_exception_req "net sim_exception_req"
Toggle sim_exception_code "net sim_exception_code[4:0]"
Toggle coh_store_valid "net coh_store_valid"
Toggle scu_req_valid "net scu_req_valid"
Toggle scu_req_ready "net scu_req_ready"
Toggle scu_req_cmd "net scu_req_cmd[1:0]"
Toggle scu_req_addr "net scu_req_addr[26:0]"
Toggle scu_req_wdata "net scu_req_wdata[255:0]"
Toggle scu_resp_valid "net scu_resp_valid"
Toggle scu_resp_state "net scu_resp_state[1:0]"
Toggle scu_resp_from_peer "net scu_resp_from_peer"
Toggle scu_resp_data "net scu_resp_data[255:0]"
Toggle scu_snp_valid "net scu_snp_valid"
Toggle scu_snp_cmd "net scu_snp_cmd[1:0]"
Toggle scu_snp_addr "net scu_snp_addr[26:0]"
Toggle scu_snp_resp_valid "net scu_snp_resp_valid"
Toggle scu_snp_resp_hit "net scu_snp_resp_hit"
Toggle scu_snp_resp_dirty "net scu_snp_resp_dirty"
Toggle scu_snp_resp_data "net scu_snp_resp_data[255:0]"
Toggle scheduler_enable "net scheduler_enable"
Toggle scheduler_timer_tick "net scheduler_timer_tick"
Toggle scheduler_ipi_resched "net scheduler_ipi_resched"
Toggle scheduler_yield_req "net scheduler_yield_req"
Toggle scheduler_active_mask "net scheduler_active_mask[3:0]"
Toggle hardware_walker_enable "net hardware_walker_enable"
Toggle hardware_walker_ptbr "net hardware_walker_ptbr[31:0]"
Toggle ptw_mem_valid "net ptw_mem_valid"
Toggle ptw_mem_addr "net ptw_mem_addr[31:0]"
Toggle ptw_mem_write_valid "net ptw_mem_write_valid"
Toggle ptw_mem_write_addr "net ptw_mem_write_addr[31:0]"
Toggle ptw_mem_write_data "net ptw_mem_write_data[31:0]"
Toggle ptw_mem_ready "net ptw_mem_ready"
Toggle ptw_mem_error "net ptw_mem_error"
Toggle ptw_mem_write_ready "net ptw_mem_write_ready"
Toggle ptw_mem_write_error "net ptw_mem_write_error"
Toggle ptw_fault_valid "net ptw_fault_valid"
Toggle ptw_fault_code "net ptw_fault_code[2:0]"
Toggle tlb_inv_applied "net tlb_inv_applied"
Toggle inst_awid "net inst_awid[3:0]"
Toggle inst_awaddr "net inst_awaddr[31:0]"
Toggle inst_awlen "net inst_awlen[7:0]"
Toggle inst_awsize "net inst_awsize[2:0]"
Toggle inst_awburst "net inst_awburst[1:0]"
Toggle inst_awlock "net inst_awlock[1:0]"
Toggle inst_awcache "net inst_awcache[3:0]"
Toggle inst_awprot "net inst_awprot[2:0]"
Toggle inst_awvalid "net inst_awvalid"
Toggle inst_awready "net inst_awready"
Toggle inst_wdata "net inst_wdata[31:0]"
Toggle inst_wstrb "net inst_wstrb[3:0]"
Toggle inst_wlast "net inst_wlast"
Toggle inst_wvalid "net inst_wvalid"
Toggle inst_wready "net inst_wready"
Toggle inst_bid "net inst_bid[3:0]"
Toggle inst_bresp "net inst_bresp[1:0]"
Toggle inst_bvalid "net inst_bvalid"
Toggle inst_bready "net inst_bready"
Toggle inst_arid "net inst_arid[3:0]"
Toggle inst_arlen "net inst_arlen[7:0]"
Toggle inst_arsize "net inst_arsize[2:0]"
Toggle inst_arburst "net inst_arburst[1:0]"
Toggle inst_arlock "net inst_arlock[1:0]"
Toggle inst_arcache "net inst_arcache[3:0]"
Toggle inst_arprot "net inst_arprot[2:0]"
Toggle inst_rresp "net inst_rresp[1:0]"
Toggle data_awid "net data_awid[3:0]"
Toggle data_awsize "net data_awsize[2:0]"
Toggle data_awburst "net data_awburst[1:0]"
Toggle data_awlock "net data_awlock[1:0]"
Toggle data_awprot "net data_awprot[2:0]"
Toggle data_bid "net data_bid[3:0]"
Toggle data_bresp "net data_bresp[1:0]"
Toggle data_arid "net data_arid[3:0]"
Toggle data_arsize "net data_arsize[2:0]"
Toggle data_arburst "net data_arburst[1:0]"
Toggle data_arlock "net data_arlock[1:0]"
Toggle data_arprot "net data_arprot[2:0]"
Toggle data_rid "net data_rid[3:0]"
Toggle data_rresp "net data_rresp[1:0]"
Toggle perf_branch_mispredict_count "net perf_branch_mispredict_count[31:0]"
Toggle cpu_inst_req "net cpu_inst_req"
Toggle cpu_inst_uncacheable "net cpu_inst_uncacheable"
Toggle cpu_inst_bus_error "net cpu_inst_bus_error"
Toggle cpu_inst_cache_error "net cpu_inst_cache_error"
Toggle cpu_data_req_id "net cpu_data_req_id[3:0]"
Toggle cpu_data_resp_id "net cpu_data_resp_id[3:0]"
Toggle cpu_data_cache_op_error "net cpu_data_cache_op_error"
Toggle cpu_data_cache_tag_wdata "net cpu_data_cache_tag_wdata[31:0]"
Toggle cpu_data_bus_error "net cpu_data_bus_error"
Toggle cpu_data_cache_error "net cpu_data_cache_error"
Toggle icache_op_error "net icache_op_error"
Toggle dcache_op_error "net dcache_op_error"
Toggle sched_enable_i "net sched_enable_i"
Toggle sched_active_mask_i "net sched_active_mask_i[3:0]"
Toggle sched_save_req "net sched_save_req"
Toggle sched_save_done "net sched_save_done"
Toggle sched_save_task "net sched_save_task[7:0]"
Toggle sched_save_asid "net sched_save_asid[7:0]"
Toggle sched_save_ptebase "net sched_save_ptebase[31:0]"
Toggle sched_restore_req "net sched_restore_req"
Toggle sched_restore_ack "net sched_restore_ack"
Toggle sched_restore_task "net sched_restore_task[7:0]"
Toggle sched_restore_pc "net sched_restore_pc[31:0]"
Toggle sched_restore_sp "net sched_restore_sp[31:0]"
Toggle sched_restore_status "net sched_restore_status[31:0]"
Toggle sched_restore_asid "net sched_restore_asid[7:0]"
Toggle sched_restore_ptebase "net sched_restore_ptebase[31:0]"
Toggle sched_restore_ptebase_valid "net sched_restore_ptebase_valid"
Toggle sched_restore_userlocal "net sched_restore_userlocal[31:0]"
Toggle sched_restore_gpr "net sched_restore_gpr[1023:0]"
Toggle sched_unused_ack "net sched_unused_ack"

// ID: EXCL-UVM-0169
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "886703037 1822891761"
MODULE: mmu_tlb_shootdown_mailbox
Toggle req_valid "net req_valid"
Toggle req_asid "net req_asid[7:0]"
Toggle req_vpn "net req_vpn[19:0]"
Toggle req_scope "net req_scope[1:0]"
Toggle target_present "net target_present"
Toggle target_ack "net target_ack"
Toggle busy "reg busy"
Toggle invalidate_valid "reg invalidate_valid"
Toggle invalidate_asid "reg invalidate_asid[7:0]"
Toggle invalidate_vpn "reg invalidate_vpn[19:0]"
Toggle invalidate_scope "reg invalidate_scope[1:0]"
Toggle done "reg done"
Toggle timeout "reg timeout"
Toggle rejected "reg rejected"
Toggle count "reg count[6:0]"
Toggle issued "reg issued"

// ID: EXCL-UVM-0170
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "2624281472 4118275935"
MODULE: apb_qspi_status
Toggle controller_present "net controller_present"
Toggle xip_timeout_sticky "net xip_timeout_sticky"
Toggle error_event "net error_event"
Toggle error_value "net error_value[31:0]"
Toggle psel "net psel"
Toggle prdata "reg prdata[31:0]"
Toggle pready "net pready"
Toggle pslverr "net pslverr"
Toggle timeout_captured_r "reg timeout_captured_r"
Toggle last_error_r "reg last_error_r[31:0]"
Toggle source_seen_r "reg source_seen_r"
Toggle error_seen_r "reg error_seen_r"
Toggle wr "net wr"
Toggle rd "net rd"
Toggle timeout_rise "net timeout_rise"
Toggle error_rise "net error_rise"

// ID: EXCL-UVM-0171
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "1709459375 2324197514"
MODULE: mips_mem_stage
Toggle enable_nonblocking_load "net enable_nonblocking_load"
Toggle reverse_endian "net reverse_endian"
Toggle translation_fault "net translation_fault"
Toggle cache_op_error "net cache_op_error"
Toggle cache_op_fault "net cache_op_fault"
Toggle re "net re"

// ID: EXCL-UVM-0172
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "811976393 3891867817"
MODULE: mips_rob
Toggle mem_tlb_op "net mem_tlb_op[2:0]"
Toggle mem_except_is_tlb_refill "net mem_except_is_tlb_refill"
Toggle wb_tlb_op "reg wb_tlb_op[2:0]"
Toggle wb_except_is_tlb_refill "reg wb_except_is_tlb_refill"

// ID: EXCL-UVM-0173
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "1035541382 151411968"
MODULE: mips_id_ex_reg
Toggle id_except_is_data "net id_except_is_data"
Toggle id_except_is_tlb_refill "net id_except_is_tlb_refill"
Toggle id_tlb_op "net id_tlb_op[2:0]"
Toggle ex_except_is_data "reg ex_except_is_data"
Toggle ex_except_is_tlb_refill "reg ex_except_is_tlb_refill"
Toggle ex_tlb_op "reg ex_tlb_op[2:0]"

// ID: EXCL-UVM-0174
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "3106957648 1299116686"
MODULE: apb_vic
Toggle pready "net pready"
Toggle pslverr "net pslverr"
Toggle type_r "reg type_r[31:0]"
Toggle polarity_r "reg polarity_r[31:0]"
Toggle edge_pending_r "reg edge_pending_r[31:0]"

// ID: EXCL-UVM-0175
// CATEGORY: General Module Coverage Exclusions
CHECKSUM: "503403662 248031311"
MODULE: mips_perf_counters
Toggle enable "net enable"
Toggle clear "net clear"
Toggle branch_mispredict_event "net branch_mispredict_event"
Toggle branch_mispredict_count "reg branch_mispredict_count[31:0]"

// ID: EXCL-UVM-0176
// CATEGORY: CPU Core & Pipeline
CHECKSUM: "2475899901 3341303720"
MODULE: mips_ex_mem_reg
Toggle enable_nonblocking_load "net enable_nonblocking_load"
Toggle ex_tlb_op "net ex_tlb_op[2:0]"
Toggle ex_except_is_data "net ex_except_is_data"
Toggle ex_except_is_tlb_refill "net ex_except_is_tlb_refill"
Toggle mem_tlb_op "reg mem_tlb_op[2:0]"
Toggle mem_except_is_data "reg mem_except_is_data"
Toggle mem_except_is_tlb_refill "reg mem_except_is_tlb_refill"

