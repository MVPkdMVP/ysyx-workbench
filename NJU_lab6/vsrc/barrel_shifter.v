// ===== 实验六 模块2：8位桶形移位器（在线测试用，纯组合逻辑） =====
// 端口名按讲义原文：din/dout(8位), shamt(3位), L_R(方向), A_L(算术/逻辑)
//   L_R = 1 左移, 0 右移
//   A_L = 1 算术移位, 0 逻辑移位
// 三级结构（讲义要求）：shamt[0]移1位 -> shamt[1]移2位 -> shamt[2]移4位
module barrel_shifter (
    input  wire [7:0] din,
    input  wire [2:0] shamt,
    input  wire       L_R,     // 讲义写作 L/R
    input  wire       A_L,     // 讲义写作 A/L
    output wire [7:0] dout
);
    wire [7:0] s1, s2, s3;

    // 补位值：算术右移时补符号位 din[7]，其余一律补 0
    // (算术左移与逻辑左移相同，都是补 0)
    wire fill = (A_L && !L_R) ? din[7] : 1'b0;

    // 第一级：shamt[0]=1 移 1 位
    assign s1 = !shamt[0] ? din
              : (L_R ? {din[6:0], 1'b0}           // 左移1
                     : {fill,    din[7:1]});      // 右移1（左端补fill）

    // 第二级：shamt[1]=1 在 s1 基础上移 2 位
    assign s2 = !shamt[1] ? s1
              : (L_R ? {s1[5:0], 2'b00}           // 左移2
                     : {{2{fill}}, s1[7:2]});     // 右移2

    // 第三级：shamt[2]=1 在 s2 基础上移 4 位
    assign s3 = !shamt[2] ? s2
              : (L_R ? {s2[3:0], 4'b0000}         // 左移4
                     : {{4{fill}}, s2[7:4]});     // 右移4

    assign dout = s3;
endmodule
