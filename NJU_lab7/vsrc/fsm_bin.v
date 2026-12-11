// ===== 任务一：状态机（讲义 Listing 21，Moore 型）=====
// 检测输入 in 连续出现 4 个 0 或连续 4 个 1 时 out=1，允许重叠。
// 9 个状态用 4 位二进制编码。比讲义多引出一个 state 端口供 LED 观测。
module fsm_bin (
    input  wire       clk,
    input  wire       in,
    input  wire       reset,      // 高有效同步复位
    output wire       out,
    output wire [3:0] state       // 观测用：当前状态编码
);
    parameter [3:0] S0=0, S1=1, S2=2, S3=3, S4=4,
                    S5=5, S6=6, S7=7, S8=8;

    wire [3:0] state_din, state_dout;
    wire       state_wen;

    SimReg #(4, 0) state_reg (
        .clk(clk), .reset(reset),
        .din(state_din), .dout(state_dout), .wen(state_wen)
    );
    assign state_wen = 1'b1;
    assign state     = state_dout;

    // Moore 输出：只有 S4(连续4个0) 和 S8(连续4个1) 时为 1
    MuxKeyWithDefault #(9, 4, 1) out_mux (
        .out(out), .key(state_dout), .default_out(1'b0),
        .lut({
            S0, 1'b0,
            S1, 1'b0,
            S2, 1'b0,
            S3, 1'b0,
            S4, 1'b1,
            S5, 1'b0,
            S6, 1'b0,
            S7, 1'b0,
            S8, 1'b1
        })
    );

    // 次态逻辑
    MuxKeyWithDefault #(9, 4, 4) state_mux (
        .out(state_din), .key(state_dout), .default_out(S0),
        .lut({
            S0, in ? S5 : S1,
            S1, in ? S5 : S2,
            S2, in ? S5 : S3,
            S3, in ? S5 : S4,
            S4, in ? S5 : S4,
            S5, in ? S6 : S1,
            S6, in ? S7 : S1,
            S7, in ? S8 : S1,
            S8, in ? S8 : S1
        })
    );
endmodule
