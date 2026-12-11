// ===== 实验六 NVBoard 顶层：三合一（移位寄存器 / 桶形移位器 / LFSR） =====
// 模式选择 SW[15:14]:
//   00 = 移位寄存器   SW[2:0]=ctrl  SW[11:4]=load_data  SW[3]=serial_in
//                     BTNC=时钟(手动打拍)  LD[7:0]=Q
//   01 = 桶形移位器   SW[7:0]=din  SW[10:8]=shamt  SW[11]=L_R  SW[12]=A_L
//                     组合逻辑无需时钟  LD[7:0]=dout
//   10 = LFSR         BTNC=时钟(按钮)  SW[0]=reset
//                     LD[7:0]=Q  数码管 SEG1/SEG0 显示两位十六进制
module top (
    input  wire        BTNC,       // 按钮C：时钟（手动打拍）
    input  wire        BTNU,       // 按钮U：全局复位
    input  wire [15:0] SW,
    output wire [15:0] LD,
    output wire [6:0]  SEG1,       // 高4位十六进制
    output wire [6:0]  SEG0,       // 低4位十六进制
    output wire        DEC1P,      // 小数点：低电平点亮，接1熄灭
    output wire        DEC0P
);
    wire [1:0] mode = SW[15:14];

    // ---------- 各模块输出 ----------
    wire [7:0] sr_q;
    shift_reg u_sr (
        .clk(BTNC), .reset(BTNU),
        .ctrl(SW[2:0]), .load_data(SW[11:4]), .serial_in(SW[3]),
        .Q(sr_q)
    );

    wire [7:0] bs_dout;
    barrel_shifter u_bs (
        .din(SW[7:0]), .shamt(SW[10:8]), .L_R(SW[11]), .A_L(SW[12]),
        .dout(bs_dout)
    );

    wire [7:0] lfsr_q;
    lfsr u_lfsr (
        .clk(BTNC), .reset(BTNU || SW[0]),
        .Q(lfsr_q)
    );

    // ---------- 模式选择：LD 显示当前功能的 8 位结果 ----------
    reg [7:0] result;
    always @(*) begin
        case (mode)
            2'b00:   result = sr_q;
            2'b01:   result = bs_dout;
            2'b10:   result = lfsr_q;
            default: result = lfsr_q;
        endcase
    end
    assign LD = {8'b0, result};

    // ---------- 数码管：把 result 显示成两位十六进制 ----------
    seg7 u_seg_hi (.hex(result[7:4]), .seg(SEG1));
    seg7 u_seg_lo (.hex(result[3:0]), .seg(SEG0));
    assign DEC1P = 1'b1;
    assign DEC0P = 1'b1;
endmodule
