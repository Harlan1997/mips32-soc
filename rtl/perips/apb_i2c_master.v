// =============================================================================
// File Name: apb_i2c_master.v
// Design:    Clean-Room APB I2C Master Controller (Linux i2c-ocores Compatible)
// Description:
//   Pure-synthesizable I2C Master controller with register map compatible with
//   Linux mainline `drivers/i2c/busses/i2c-ocores.c` (reg-shift = 2):
//     0x00 PRERlo  RW  Clock prescaler low byte  (clk / (5 * scl) - 1)
//     0x04 PRERhi  RW  Clock prescaler high byte
//     0x08 CTR     RW  [7]=EN, [6]=IEN
//     0x0C TXR/RXR W/R Transmit byte / Receive byte
//     0x10 CR/SR   W/R Command {STA,STO,RD,WR,ACK,2'b0,IACK} /
//                      Status  {RxACK,Busy,AL,3'b0,TIP,IF}
//   Supports open-drain SDA/SCL pad interface, slave clock stretching,
//   repeated START, ACK/NACK generation & detection, and IRQ output.
// =============================================================================

module apb_i2c_master (
    input  wire        clk,
    input  wire        rst_n,

    // APB3/4 Slave Interface
    input  wire        psel,
    input  wire        penable,
    input  wire        pwrite,
    input  wire [7:0]  paddr,
    input  wire [31:0] pwdata,
    output reg  [31:0] prdata,
    output wire        pready,
    output wire        pslverr,

    // Interrupt Output
    output wire        irq,

    // Open-Drain I2C Pad Interface (oen = 0 drives pad LOW, oen = 1 releases Hi-Z)
    input  wire        scl_i,
    output wire        scl_o,
    output reg         scl_oen,
    input  wire        sda_i,
    output wire        sda_o,
    output reg         sda_oen
);

    assign pready  = 1'b1;
    assign pslverr = 1'b0;
    assign scl_o   = 1'b0;
    assign sda_o   = 1'b0;

    wire apb_wr = psel && penable && pwrite;

    // CSR registers
    reg [15:0] prer;
    reg        ctr_en;
    reg        ctr_ien;
    reg [7:0]  txr;
    reg [7:0]  rxr;

    // Latched command bits
    reg        cmd_sta;
    reg        cmd_sto;
    reg        cmd_rd;
    reg        cmd_wr;
    reg        cmd_ack; // 0 = send ACK, 1 = send NACK on RD

    // Status bits
    reg        sr_rxack;
    reg        sr_busy;
    reg        sr_al;
    reg        sr_tip;
    reg        sr_if;

    assign irq = sr_if && ctr_ien;

    // Synchronize external open-drain inputs
    reg scl_s1, scl_s2;
    reg sda_s1, sda_s2;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            scl_s1 <= 1'b1; scl_s2 <= 1'b1;
            sda_s1 <= 1'b1; sda_s2 <= 1'b1;
        end else begin
            scl_s1 <= scl_i; scl_s2 <= scl_s1;
            sda_s1 <= sda_i; sda_s2 <= sda_s1;
        end
    end

    // Prescaler quarter-bit tick generator (stalls on slave clock stretching)
    reg  [15:0] prescale_cnt;
    wire        clock_stretched = (scl_oen == 1'b1) && (scl_s2 == 1'b0);
    wire        tick            = (prescale_cnt == 16'd0) && !clock_stretched;

    // I2C Byte/Bit FSM (5 prescaler ticks per SCL bit -> matches Linux i2c-ocores clk/(5*scl)-1)
    localparam [4:0] ST_IDLE    = 5'd0;
    localparam [4:0] ST_STA_A   = 5'd1;
    localparam [4:0] ST_STA_B   = 5'd2;
    localparam [4:0] ST_STA_C   = 5'd3;
    localparam [4:0] ST_BIT_A   = 5'd4;
    localparam [4:0] ST_BIT_B   = 5'd5;
    localparam [4:0] ST_BIT_C   = 5'd6;
    localparam [4:0] ST_BIT_D   = 5'd7;
    localparam [4:0] ST_BIT_E   = 5'd8;
    localparam [4:0] ST_ACK_A   = 5'd9;
    localparam [4:0] ST_ACK_B   = 5'd10;
    localparam [4:0] ST_ACK_C   = 5'd11;
    localparam [4:0] ST_ACK_D   = 5'd12;
    localparam [4:0] ST_ACK_E   = 5'd13;
    localparam [4:0] ST_STO_A   = 5'd14;
    localparam [4:0] ST_STO_B   = 5'd15;
    localparam [4:0] ST_STO_C   = 5'd16;
    localparam [4:0] ST_DONE    = 5'd17;

    reg [4:0] state;
    reg [2:0] bit_idx;
    reg [7:0] shift_reg;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            prer         <= 16'h00FF;
            ctr_en       <= 1'b0;
            ctr_ien      <= 1'b0;
            txr          <= 8'd0;
            rxr          <= 8'd0;
            cmd_sta      <= 1'b0;
            cmd_sto      <= 1'b0;
            cmd_rd       <= 1'b0;
            cmd_wr       <= 1'b0;
            cmd_ack      <= 1'b0;
            sr_rxack     <= 1'b0;
            sr_busy      <= 1'b0;
            sr_al        <= 1'b0;
            sr_tip       <= 1'b0;
            sr_if        <= 1'b0;
            scl_oen      <= 1'b1;
            sda_oen      <= 1'b1;
            prescale_cnt <= 16'd0;
            state        <= ST_IDLE;
            bit_idx      <= 3'd7;
            shift_reg    <= 8'd0;
        end else begin
            // APB CSR writes
            if (apb_wr) begin
                case (paddr[4:2])
                    3'h0: prer[7:0]  <= pwdata[7:0];
                    3'h1: prer[15:8] <= pwdata[7:0];
                    3'h2: begin
                        ctr_en  <= pwdata[7];
                        ctr_ien <= pwdata[6];
                    end
                    3'h3: txr <= pwdata[7:0];
                    3'h4: begin
                        if (pwdata[0]) begin
                            sr_if <= 1'b0; // IACK clears interrupt flag
                        end
                        if (ctr_en && (state == ST_IDLE) && (|pwdata[7:4])) begin
                            cmd_sta      <= pwdata[7];
                            cmd_sto      <= pwdata[6];
                            cmd_rd       <= pwdata[5];
                            cmd_wr       <= pwdata[4];
                            cmd_ack      <= pwdata[3];
                            sr_tip       <= 1'b1;
                            sr_al        <= 1'b0;
                            shift_reg    <= txr;
                            bit_idx      <= 3'd7;
                            prescale_cnt <= prer;
                            if (pwdata[7]) begin
                                state <= ST_STA_A;
                            end else if (pwdata[5] || pwdata[4]) begin
                                state <= ST_BIT_A;
                            end else if (pwdata[6]) begin
                                state <= ST_STO_A;
                            end
                        end
                    end
                    default: ;
                endcase
            end

            // Prescaler tick counter
            if (state != ST_IDLE && !clock_stretched) begin
                if (prescale_cnt == 16'd0)
                    prescale_cnt <= prer;
                else
                    prescale_cnt <= prescale_cnt - 16'd1;
            end

            // I2C Protocol FSM
            if (tick) begin
                case (state)
                    ST_IDLE: ;

                    // START / Repeated START: release SDA high, release SCL high, pull SDA low, pull SCL low
                    ST_STA_A: begin
                        sda_oen <= 1'b1;
                        scl_oen <= 1'b1;
                        state   <= ST_STA_B;
                    end
                    ST_STA_B: begin
                        sda_oen <= 1'b0; // SDA falls while SCL is high = START
                        sr_busy <= 1'b1;
                        state   <= ST_STA_C;
                    end
                    ST_STA_C: begin
                        scl_oen <= 1'b0;
                        if (cmd_rd || cmd_wr)
                            state <= ST_BIT_A;
                        else if (cmd_sto)
                            state <= ST_STO_A;
                        else
                            state <= ST_DONE;
                    end

                    // 8-bit Data Transfer (MSB first, 5 ticks/bit matching i2c-ocores)
                    ST_BIT_A: begin
                        scl_oen <= 1'b0;
                        sda_oen <= cmd_wr ? shift_reg[7] : 1'b1;
                        state   <= ST_BIT_B;
                    end
                    ST_BIT_B: begin
                        scl_oen <= 1'b1; // Rise SCL (slave may stretch here)
                        state   <= ST_BIT_C;
                    end
                    ST_BIT_C: begin
                        // Sample SDA while SCL high; abort & release bus on arbitration loss
                        if (cmd_wr && shift_reg[7] && !sda_s2) begin
                            sr_al   <= 1'b1;
                            sr_busy <= 1'b0;
                            scl_oen <= 1'b1;
                            sda_oen <= 1'b1;
                            state   <= ST_DONE;
                        end else begin
                            if (cmd_rd) begin
                                shift_reg <= {shift_reg[6:0], sda_s2};
                            end else begin
                                shift_reg <= {shift_reg[6:0], 1'b0};
                            end
                            state <= ST_BIT_D;
                        end
                    end
                    ST_BIT_D: begin
                        scl_oen <= 1'b0;
                        state   <= ST_BIT_E;
                    end
                    ST_BIT_E: begin
                        if (bit_idx == 3'd0) begin
                            if (cmd_rd) rxr <= shift_reg;
                            state <= ST_ACK_A;
                        end else begin
                            bit_idx <= bit_idx - 3'd1;
                            state   <= ST_BIT_A;
                        end
                    end

                    // 9th Bit: ACK / NACK (5 ticks/bit)
                    ST_ACK_A: begin
                        scl_oen <= 1'b0;
                        sda_oen <= cmd_rd ? cmd_ack : 1'b1; // Master drives ACK on RD, releases on WR
                        state   <= ST_ACK_B;
                    end
                    ST_ACK_B: begin
                        scl_oen <= 1'b1;
                        state   <= ST_ACK_C;
                    end
                    ST_ACK_C: begin
                        if (cmd_wr) sr_rxack <= sda_s2; // 0 = ACK, 1 = NACK
                        state <= ST_ACK_D;
                    end
                    ST_ACK_D: begin
                        scl_oen <= 1'b0;
                        state   <= ST_ACK_E;
                    end
                    ST_ACK_E: begin
                        if (cmd_sto)
                            state <= ST_STO_A;
                        else
                            state <= ST_DONE;
                    end

                    // STOP: SDA low, SCL high, SDA high
                    ST_STO_A: begin
                        scl_oen <= 1'b0;
                        sda_oen <= 1'b0;
                        state   <= ST_STO_B;
                    end
                    ST_STO_B: begin
                        scl_oen <= 1'b1;
                        state   <= ST_STO_C;
                    end
                    ST_STO_C: begin
                        sda_oen <= 1'b1; // SDA rises while SCL high = STOP
                        sr_busy <= 1'b0;
                        state   <= ST_DONE;
                    end

                    ST_DONE: begin
                        sr_tip <= 1'b0;
                        sr_if  <= 1'b1;
                        state  <= ST_IDLE;
                    end

                    default: state <= ST_IDLE;
                endcase
            end
        end
    end

    always @(*) begin
        case (paddr[4:2])
            3'h0:    prdata = {24'd0, prer[7:0]};
            3'h1:    prdata = {24'd0, prer[15:8]};
            3'h2:    prdata = {24'd0, ctr_en, ctr_ien, 6'd0};
            3'h3:    prdata = {24'd0, rxr};
            3'h4:    prdata = {24'd0, sr_rxack, sr_busy, sr_al, 3'd0, sr_tip, sr_if};
            default: prdata = 32'd0;
        endcase
    end

endmodule
