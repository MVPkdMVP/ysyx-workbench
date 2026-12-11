`timescale 1ns/1ps
/**********************************************************************************
 * VGA 控制器（640x480 @ 25MHz）
 * 来源：南京大学讲义 Listing 26 / NVBoard 官方 example/vsrc/vga_ctrl.v
 *
 * 时序参数（640x480）：
 *   行：96(同步) + 48(后沿) + 640(有效) + 16(前沿) = 800 像素时钟
 *   场：2(同步)  + 33(后沿) + 480(有效) + 10(前沿) = 525 行
 *   x_cnt / y_cnt 从 1 计到 h_total / v_total
 *
 * 对外输出当前扫描坐标 h_addr/v_addr 和消隐 valid，
 * 上层根据坐标给 vga_data 即可控制显示内容。
 **********************************************************************************/
module vga_ctrl (
    input  wire        pclk,       // 像素时钟 25MHz（NVBoard 里直接用系统 clk）
    input  wire        reset,
    input  wire [23:0] vga_data,   // 上层给的 RGB888 颜色
    output wire [9:0]  h_addr,     // 当前扫描像素 x 坐标（0~639 有效）
    output wire [9:0]  v_addr,     // 当前扫描像素 y 坐标（0~479 有效）
    output wire        hsync,
    output wire        vsync,
    output wire        valid,      // 有效显示区（非消隐）
    output wire        frame_end,  // 一帧结束脉冲（弹球位置更新用）
    output wire [7:0]  vga_r,
    output wire [7:0]  vga_g,
    output wire [7:0]  vga_b
);

    parameter h_frontporch = 96;
    parameter h_active     = 144;
    parameter h_backporch  = 784;
    parameter h_total      = 800;

    parameter v_frontporch = 2;
    parameter v_active     = 35;
    parameter v_backporch  = 515;
    parameter v_total      = 525;

    reg [9:0] x_cnt;
    reg [9:0] y_cnt;
    wire h_valid;
    wire v_valid;

    // 行/场像素计数
    always @(posedge pclk) begin
        if (reset == 1'b1) begin
            x_cnt <= 10'd1;
            y_cnt <= 10'd1;
        end else begin
            if (x_cnt == h_total) begin
                x_cnt <= 10'd1;
                if (y_cnt == v_total) y_cnt <= 10'd1;
                else y_cnt <= y_cnt + 10'd1;
            end else begin
                x_cnt <= x_cnt + 10'd1;
            end
        end
    end

    // 同步信号（低有效脉冲：x_cnt<=96 时 hsync=0）
    assign hsync = (x_cnt > h_frontporch);
    assign vsync = (y_cnt > v_frontporch);

    // 消隐信号：只有中间有效区为 1
    assign h_valid = (x_cnt > h_active) & (x_cnt <= h_backporch);
    assign v_valid = (y_cnt > v_active) & (y_cnt <= v_backporch);
    assign valid   = h_valid & v_valid;

    // 有效像素坐标：x_cnt 从 145 开始对应 x=0，y_cnt 从 36 开始对应 y=0
    assign h_addr = h_valid ? (x_cnt - 10'd145) : 10'd0;
    assign v_addr = v_valid ? (y_cnt - 10'd36)  : 10'd0;

    // 帧末脉冲：最后一个像素(x=800,y=525)时拉高一个时钟
    assign frame_end = (x_cnt == h_total) & (y_cnt == v_total);

    assign {vga_r, vga_g, vga_b} = vga_data;

endmodule
