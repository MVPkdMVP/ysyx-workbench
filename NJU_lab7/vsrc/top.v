// ===== 实验七 NVBoard 顶层：状态机 + 键盘二合一 =====
// SW[15] 选模式：0 = 状态机任务，1 = 键盘任务
//
// 状态机模式(SW[15]=0)：
//   SW[0]=复位(BTNU也可), SW[1]=输入w, BTNC=手动时钟
//   LD[0]=输出z, LD[4:1]=4位状态编码, SEG1/SEG0=状态/输出
// 键盘模式(SW[15]=1)：
//   系统时钟 clk 自动采样 PS2 键盘
//   SEG1/SEG0 = 当前键码, SEG3/SEG2 = ASCII, SEG5/SEG4 = 按键次数(BCD)
//   松开时 SEG3~SEG0 全灭；按住不放只算一次
module top (
    input  wire        clk,         // 系统时钟（main.cpp 产生，仅键盘模式用）
    input  wire        rst,         // 全局复位（main.cpp 产生）
    input  wire        BTNC,        // 手动时钟按钮
    input  wire        BTNU,        // 复位按钮
    input  wire [15:0] SW,
    input  wire        ps2_clk,
    input  wire        ps2_data,
    output wire [15:0] LD,
    output wire [6:0]  SEG0, SEG1, SEG2, SEG3, SEG4, SEG5, SEG6, SEG7,
    output wire        DEC0P, DEC1P, DEC2P, DEC3P, DEC4P, DEC5P, DEC6P, DEC7P
);
    wire mode = SW[15];
    wire fsm_reset = rst || BTNU || SW[0];   // 三选一复位

    // ---------- 任务一：状态机 ----------
    wire       fsm_out;
    wire [3:0] fsm_state;
    fsm_bin u_fsm (
        .clk(BTNC), .in(SW[1]), .reset(fsm_reset),
        .out(fsm_out), .state(fsm_state)
    );

    // ---------- 任务二：键盘 ----------
    wire [7:0] kb_data;
    wire kb_ready, kb_overflow, kb_nextdata_n;
    ps2_keyboard u_kbd (
        .clk(clk), .clrn(!rst && !BTNU),
        .ps2_clk(ps2_clk), .ps2_data(ps2_data),
        .nextdata_n(kb_nextdata_n), .data(kb_data),
        .ready(kb_ready), .overflow(kb_overflow)
    );

    wire [7:0] keycode, ascii;
    wire [7:0] press_cnt;
    wire seg_en;
    key_decode u_dec (
        .clk(clk), .rst_n(!rst && !BTNU),
        .ready(kb_ready), .data(kb_data),
        .nextdata_n(kb_nextdata_n),
        .keycode(keycode), .ascii(ascii),
        .press_cnt(press_cnt), .seg_en(seg_en)
    );

    // ---------- LED 显示 ----------
    assign LD[0]   = mode ? kb_ready : fsm_out;
    assign LD[1]   = mode ? kb_overflow : 1'b0;
    assign LD[5:2] = 4'b0;
    assign LD[15]  = mode;
    assign LD[14:6]= 9'b0;

    // ---------- 数码管显示 ----------
    // 每位数码管先算出 4 位 hex，再经 seg7 译码
    wire [3:0] h0, h1, h2, h3, h4, h5;
    wire [6:0] s0, s1, s2, s3, s4, s5;

    // 状态机模式：SEG1=状态高? 这里状态只有4位，SEG1=0, SEG0=state
    // 键盘模式： SEG0=keycode低, SEG1=keycode高, SEG2=ascii低, SEG3=ascii高,
    //            SEG4=次数个位, SEG5=次数十位
    // Verilator 5.038: bare 10 is 32-bit, so /% result is 32-bit and
    // assigning it to a 4-bit wire triggers WIDTHTRUNC (fatal here).
    // Use 8'd10 to keep the result 8-bit, then take the low 4 bits explicitly.
    wire [7:0] cnt_tens_full = press_cnt / 8'd10;
    wire [7:0] cnt_ones_full = press_cnt % 8'd10;
    wire [3:0] cnt_tens = cnt_tens_full[3:0];
    wire [3:0] cnt_ones = cnt_ones_full[3:0];

    assign h0 = mode ? keycode[3:0] : fsm_state;
    assign h1 = mode ? keycode[7:4] : 4'b0;
    assign h2 = mode ? ascii[3:0]   : 4'b0;
    assign h3 = mode ? ascii[7:4]   : 4'b0;
    assign h4 = mode ? cnt_ones     : 4'b0;
    assign h5 = mode ? cnt_tens     : 4'b0;

    seg7 u_seg0 (.hex(h0), .seg(s0));
    seg7 u_seg1 (.hex(h1), .seg(s1));
    seg7 u_seg2 (.hex(h2), .seg(s2));
    seg7 u_seg3 (.hex(h3), .seg(s3));
    seg7 u_seg4 (.hex(h4), .seg(s4));
    seg7 u_seg5 (.hex(h5), .seg(s5));

    // 键盘松开时低四位(SEG3~SEG0)全灭；状态机模式全亮
    wire [6:0] blank = 7'b1111111;
    assign SEG0 = (mode && !seg_en) ? blank : s0;
    assign SEG1 = (mode && !seg_en) ? blank : s1;
    assign SEG2 = (mode && !seg_en) ? blank : s2;
    assign SEG3 = (mode && !seg_en) ? blank : s3;
    assign SEG4 = s4;
    assign SEG5 = s5;

    // 小数点一律熄灭（低电平点亮，故接1）
    assign DEC0P = 1'b1;
    assign DEC1P = 1'b1;
    assign DEC2P = 1'b1;
    assign DEC3P = 1'b1;
    assign DEC4P = 1'b1;
    assign DEC5P = 1'b1;

    // 高两位数码管本实验不用：必须显式驱动为全灭。
    // 低电平点亮 -> 全 1 才是熄灭；否则引脚悬空为 0 会显示成 "8"。
    assign SEG6   = 7'b1111111;
    assign SEG7   = 7'b1111111;
    assign DEC6P  = 1'b1;
    assign DEC7P  = 1'b1;
endmodule
