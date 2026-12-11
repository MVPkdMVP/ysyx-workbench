// ===== 实验六 模块1：8位移位寄存器（在线测试用，可独立综合） =====
// 控制位 ctrl[2:0]：
//   000 清0        001 置数        010 逻辑右移    011 逻辑左移
//   100 算术右移    101 串行输入(右移,左端补serial_in)  110 循环右移   111 循环左移
module shift_reg (
    input  wire       clk,
    input  wire       reset,
    input  wire [2:0] ctrl,
    input  wire [7:0] load_data,   // 置数数据（ctrl=001 时用）
    input  wire       serial_in,   // 串行输入（ctrl=101 时移入最高位）
    output reg  [7:0] Q
);
    always @(posedge clk) begin
        if (reset)
            Q <= 8'b0;
        else
            case (ctrl)
                3'b000: Q <= 8'b0;                     // 清0
                3'b001: Q <= load_data;                // 置数
                3'b010: Q <= {1'b0, Q[7:1]};           // 逻辑右移：空位补0
                3'b011: Q <= {Q[6:0], 1'b0};           // 逻辑左移：空位补0
                3'b100: Q <= {Q[7], Q[7:1]};           // 算术右移：空位补符号位Q[7]
                3'b101: Q <= {serial_in, Q[7:1]};      // 串入：右移一位，最高位=serial_in
                3'b110: Q <= {Q[0], Q[7:1]};           // 循环右移：移出的Q[0]补到最高位
                3'b111: Q <= {Q[6:0], Q[7]};           // 循环左移：移出的Q[7]补到最低位
                default: Q <= Q;
            endcase
    end
endmodule
