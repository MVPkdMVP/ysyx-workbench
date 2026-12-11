// ===== 实验六 模块3：8位 LFSR 伪随机数发生器（周期255） =====
// 反馈式（讲义原文）：x8 = x4 xor x3 xor x2 x0
//   状态 x[7:0] = x7 x6 x5 x4 x3 x2 x1 x0，每个时钟右移一位，
//   新移入最高位 x7 = x4 ^ x3 ^ x2 ^ x0（即 Q[4]^Q[3]^Q[2]^Q[0]）
// 全零是死锁状态（反馈恒为0），必须特判跳出。
module lfsr (
    input  wire       clk,
    input  wire       reset,
    output reg  [7:0] Q
);
    wire feedback = Q[4] ^ Q[3] ^ Q[2] ^ Q[0];

    always @(posedge clk) begin
        if (reset)
            Q <= 8'b1;                  // 种子非0，避免全零死锁
        else if (Q == 8'b0)
            Q <= 8'b1;                  // 特判：万一进入全零，跳出来
        else
            Q <= {feedback, Q[7:1]};    // 右移，最高位=反馈
    end
endmodule
