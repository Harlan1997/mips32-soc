//==================================================
// Whole-Chip v2.1.1 Strict Coverage Exclusions (line)
// ExclMode: strict
// Version: X-2025.06
//==================================================

CHECKSUM: "3126509266 2829731550"
MODULE: mips_mdu
Block 39 "2369906333" "lo_r <= 32'b0;"
Block 49 "2879540012" "lo_r <= 32'b0;"
Block 78 "1862484285" "lo_r <= 32'b0;"
Block 97 "3464918496" "state <= ST_IDLE;"

CHECKSUM: "1023275146 4062696289"
MODULE: axi_timeout_guard
Block 30 "1663273962" "r_state <= R_IDLE;"
Block 36 "4279757820" "w_id_lat <= s_awid;"
Block 43 "1984145022" "w_drain_w <= 1'b1;"
Block 61 "777135548" "w_state <= W_IDLE;"

CHECKSUM: "3578191765 3311978079"
MODULE: apb_uart_16550
Block 51 "3619857455" "tx_state <= TX_IDLE;"
Block 111 "515074648" "rx_state <= RX_IDLE;"
Block 185 "2088859014" "prdata = 32'b0;"

CHECKSUM: "3763908232 1743002504"
MODULE: qspi_shared_pin_arbiter
Block 19 "1608952519" "owner_r <= OWNER_IDLE;"

CHECKSUM: "2005216543 336871218"
MODULE: mips_alu
Block 39 "884033929" "alu_out = 32'b0;"

CHECKSUM: "3290556106 2670459253"
MODULE: dcache
Block 63 "125800532" "next_state = SCU_MISS_REQ;"
Block 71 "2287001015" "next_state = IDLE;"
Block 79 "2889937653" "next_state = IDLE;"
Block 111 "1351502693" "if (((!scu_snp_active) && (!scu_snp_rd_pending)))"
Block 112 "3800228508" "next_state = UC_COH_MERGE;"
Block 150 "1973086079" "if ((req_buf_atomic && req_buf_we))"
Block 151 "3761399132" "scu_req_valid <= 1'b0;"
Block 152 "2510698782" "scu_req_cmd <= CMD_READ_UNIQUE;"
Block 155 "390304842" "scu_req_valid <= 1'b0;"
Block 158 "2578610293" "scu_req_valid <= 1'b0;"
Block 249 "1077142258" "req_buf_valid <= 1'b0;"
Block 266 "2313612056" "scu_wb_cancelled <= 1'b0;"
Block 274 "2974841280" "sc_aborted <= 1'b0;"
Block 282 "3969874505" "sc_aborted <= 1'b0;"
Block 321 "369845618" ";"

CHECKSUM: "3247633207 3097504566"
MODULE: l2_cache_wt
Block 87 "113343392" "state <= ST_IDLE;"

CHECKSUM: "11637256 3354823817"
MODULE: icache
Block 143 "1155119372" ";"

CHECKSUM: "2119102605 2320665635"
MODULE: axi_crossbar
Block 8 "159804534" "decode_slave = 4'b0;"

CHECKSUM: "789273274 2151627217"
MODULE: apb_axi_dma
Block 64 "1163129724" ";"
Block 85 "41021750" "busy_r[c] <= 1'b0;"
Block 107 "626841445" ";"
Block 148 "276564015" "prdata = 32'b0;"

CHECKSUM: "855926144 1086089186"
MODULE: mips_page_table_walker
Block 65 "113343392" "state <= ST_IDLE;"

CHECKSUM: "1363931416 4264086090"
MODULE: qspi_cmd_behavioral
Block 101 "281413843" "state <= ST_IDLE;"
Block 129 "2166994457" "state <= ST_IDLE;"

CHECKSUM: "322711211 3689921074"
MODULE: axi_ddr4_controller
Block 62 "2287936570" "state <= ST_FATAL;"

CHECKSUM: "2810015150 1933467417"
MODULE: cpu_scheduler
Block 22 "4288281738" "state <= ST_RUN;"

CHECKSUM: "562893248 1573298626"
MODULE: soc_peripheral_subsystem
Block 12 "2374486623" "g_gateway_periphs.wr_busy <= 1'b1;"
Block 21 "357269996" "g_gateway_periphs.rd_busy <= 1'b1;"

CHECKSUM: "1429953823 2582375011"
MODULE: mips_control
Block 220 "511673299" "illegal_inst = 1'b1;"

CHECKSUM: "1709459375 121538290"
MODULE: mips_mem_stage
Block 8 "895619253" "we_aligned = 4'b0;"
Block 12 "3662512109" "we_aligned = 4'b0;"
Block 20 "4033779987" "we_aligned = 4'b0;"
Block 26 "1144148408" "we_aligned = 4'b0;"
Block 33 "2393976879" "we_aligned = 4'b0;"
Block 39 "648037680" "we_aligned = 4'b0;"
Block 55 "269580690" "mem_rdata_ext = dmem_rdata;"
Block 59 "4112883347" "mem_rdata_ext = dmem_rdata;"
Block 63 "4282259146" "mem_rdata_ext = dmem_rdata;"
Block 71 "2410233624" "mem_rdata_ext = dmem_rdata;"
Block 77 "2316195965" "mem_rdata_ext = dmem_rdata;"
Block 84 "2239579496" "mem_rdata_ext = dmem_rdata;"
Block 90 "4107399489" "mem_rdata_ext = dmem_rdata;"
Block 91 "3664169720" "mem_rdata_ext = dmem_rdata;"

CHECKSUM: "2071608225 118752880"
MODULE: ddr4_phy_behavioral
Block 49 "411764597" "state <= ST_FATAL;"

CHECKSUM: "469529741 936353763"
MODULE: axi_read_timeout_guard
Block 29 "113343392" "state <= ST_IDLE;"

CHECKSUM: "3203496096 1277357358"
MODULE: qspi_axi_xip
Block 35 "3228750654" "retry_pending_r <= 1'b1;"
Block 45 "63026706" "retry_pending_r <= 1'b0;"
Block 52 "113343392" "state <= ST_IDLE;"

CHECKSUM: "3474322421 2478146396"
MODULE: scu_mesi
Block 62 "113343392" "state <= ST_IDLE;"

CHECKSUM: "2182317210 4293599255"
MODULE: eth_mac_top
Block 20 "2624127201" "rt_state <= RT_IDLE;"
Block 30 "952672359" "rt_state <= RT_IDLE;"
Block 53 "1628143457" "rr_state <= RR_IDLE;"
Block 130 "29869133" "tx_state <= TX_IDLE;"
Block 160 "1135570619" "rx_state <= RX_IDLE;"

CHECKSUM: "1065146624 343506328"
MODULE: apb_i2c_master
Block 70 "1124404727" "state <= ST_IDLE;"

