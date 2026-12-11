// ===== 任务二：PS/2 键盘控制器（讲义 Listing 22，带 FIFO）=====
// 只负责接收键盘送来的扫描码，不解析按键含义。
// 每帧 11 位：起始位0 + 8位数据(低位在前) + 奇校验 + 停止位1，在 ps2_clk 下降沿采样。
module ps2_keyboard (
    input  wire        clk,          // 系统时钟（main.cpp 产生）
    input  wire        clrn,         // 低有效异步复位
    input  wire        ps2_clk,      // PS/2 时钟（键盘产生）
    input  wire        ps2_data,     // PS/2 数据
    input  wire        nextdata_n,   // 0 = 取走当前数据
    output wire [7:0]  data,
    output reg         ready,        // 1 = FIFO 非空有待读数据
    output reg         overflow      // FIFO 溢出标志
);
    reg [9:0] buffer;        // 一帧 11 位中的有效位暂存
    reg [7:0] fifo [7:0];    // 8 字节 FIFO
    reg [2:0] w_ptr, r_ptr;
    reg [3:0] count;         // 已收位数 0..10
    reg [2:0] ps2_clk_sync;  // 同步 + 边沿检测

    // 检测 ps2_clk 下降沿：sync[2] 为上一拍高、sync[1] 为本拍低
    always @(posedge clk) begin
        ps2_clk_sync <= {ps2_clk_sync[1:0], ps2_clk};
    end
    wire sampling = ps2_clk_sync[2] & ~ps2_clk_sync[1];

    always @(posedge clk) begin
        if (clrn == 1'b0) begin
            count <= 0; w_ptr <= 0; r_ptr <= 0;
            overflow <= 0; ready <= 0;
        end else begin
            // 上位模块确认取数：读指针前移
            if (ready && nextdata_n == 1'b0) begin
                r_ptr <= r_ptr + 3'b1;
                if (w_ptr == (r_ptr + 3'b1))
                    ready <= 1'b0;       // FIFO 空
            end
            // 采样一个 PS/2 位
            if (sampling) begin
                if (count == 4'd10) begin
                    // 收满一帧：校验起始位=0、停止位=1、奇校验
                    if ((buffer[0] == 1'b0) && ps2_data && (^buffer[9:1])) begin
                        fifo[w_ptr] <= buffer[8:1];   // 存扫描码
                        w_ptr       <= w_ptr + 3'b1;
                        ready       <= 1'b1;
                        overflow    <= overflow | (r_ptr == (w_ptr + 3'b1));
                    end
                    count <= 0;
                end else begin
                    buffer[count] <= ps2_data;
                    count <= count + 4'b1;
                end
            end
        end
    end

    assign data = fifo[r_ptr];
endmodule
