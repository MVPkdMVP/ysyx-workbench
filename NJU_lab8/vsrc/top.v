`timescale 1ns/1ps
/**********************************************************************************
 * 南京大学实验八：VGA 接口控制器（NVBoard 版）
 *
 *   SW15 = 0  静态图片：显示 resource/picture.hex 背景图
 *   SW15 = 1  弹性碰撞：64x64 小球在屏幕内移动，碰边界反弹（速度取反）
 *             SW[2:1] 选速度档 1~4，BTNC 复位小球到左上角
 *
 *   LD0       = 当前模式（0=静态 1=弹球）
 *   LD[9:6]   = 小球 x 坐标高 4 位
 *   LD[13:10] = 小球 y 坐标高 4 位
 *
 *   VGA 用系统 clk 当像素时钟（NVBoard example 同款），窗口在界面下半部分。
 **********************************************************************************/
module top (
    input  wire        clk,
    input  wire        rst,
    input  wire [15:0] sw,
    input  wire        btnc,
    output wire [15:0] ld,

    output wire        VGA_CLK,
    output wire        VGA_HSYNC,
    output wire        VGA_VSYNC,
    output wire        VGA_BLANK_N,
    output wire [7:0]  VGA_R,
    output wire [7:0]  VGA_G,
    output wire [7:0]  VGA_B
);

    //---------- 模式与速度 ----------
    wire mode = sw[15];                 // 0=静态，1=弹球
    wire [1:0] speed_sel = sw[2:1];
    // 速度档位：01->1 10->2 11->3 00->4（写成常量避免位宽警告）
    reg [9:0] speed;
    always @(*) begin
        case (speed_sel)
            2'b01:   speed = 10'd1;
            2'b10:   speed = 10'd2;
            2'b11:   speed = 10'd3;
            default: speed = 10'd4;
        endcase
    end

    //---------- VGA 扫描坐标 ----------
    wire [9:0] h_addr, v_addr;
    wire hsync, vsync, valid, frame_end;
    wire [23:0] bg_data;      // 背景图显存输出
    wire [23:0] ball_data;    // 小球 sprite 输出
    wire [23:0] vga_data;

    // 像素时钟直接用系统 clk（NVBoard example 同款）
    assign VGA_CLK = clk;

    vga_ctrl u_vga (
        .pclk(clk),
        .reset(rst),
        .vga_data(vga_data),
        .h_addr(h_addr),
        .v_addr(v_addr),
        .hsync(hsync),
        .vsync(vsync),
        .valid(valid),
        .frame_end(frame_end),
        .vga_r(VGA_R),
        .vga_g(VGA_G),
        .vga_b(VGA_B)
    );
    assign VGA_HSYNC   = hsync;
    assign VGA_VSYNC   = vsync;
    assign VGA_BLANK_N = valid;

    // 背景图（12bit 显存，地址 {h_addr, v_addr[8:0]}）
    vmem u_bgmem (
        .h_addr(h_addr),
        .v_addr(v_addr[8:0]),
        .vga_data(bg_data)
    );

    //---------- 弹球位置（按帧更新）----------
    // 球 64x64，屏幕有效区 640x480 => 左上角范围 x:0..576, y:0..416
    localparam [9:0] BALL_SIZE = 10'd64;
    localparam [9:0] X_MAX = 10'd576;   // 640 - 64
    localparam [9:0] Y_MAX = 10'd416;   // 480 - 64

    reg [9:0] ball_x, ball_y;
    // 方向：0=正(向右/下) 1=负(向左/上)
    reg dir_x, dir_y;
    reg ball_reset;
    always @(*) ball_reset = rst | btnc;

    // 用 11 位有符号算下一位置，便于判负边界
    wire signed [10:0] step = {1'b0, speed};
    wire signed [10:0] nx_pos = $signed({1'b0, ball_x}) + step;
    wire signed [10:0] ny_pos = $signed({1'b0, ball_y}) + step;
    wire signed [10:0] nx_neg = $signed({1'b0, ball_x}) - step;
    wire signed [10:0] ny_neg = $signed({1'b0, ball_y}) - step;

    always @(posedge clk) begin
        if (ball_reset) begin
            ball_x <= 10'd0;
            ball_y <= 10'd0;
            dir_x  <= 1'b0;   // 向右
            dir_y  <= 1'b0;   // 向下
        end else if (frame_end && mode) begin
            // X 方向
            if (dir_x == 1'b0) begin
                if (nx_pos > $signed({1'b0, X_MAX})) begin
                    ball_x <= X_MAX;
                    dir_x  <= 1'b1;
                end else begin
                    ball_x <= nx_pos[9:0];
                end
            end else begin
                if (nx_neg < 11'sd0) begin
                    ball_x <= 10'd0;
                    dir_x  <= 1'b0;
                end else begin
                    ball_x <= nx_neg[9:0];
                end
            end
            // Y 方向
            if (dir_y == 1'b0) begin
                if (ny_pos > $signed({1'b0, Y_MAX})) begin
                    ball_y <= Y_MAX;
                    dir_y  <= 1'b1;
                end else begin
                    ball_y <= ny_pos[9:0];
                end
            end else begin
                if (ny_neg < 11'sd0) begin
                    ball_y <= 10'd0;
                    dir_y  <= 1'b0;
                end else begin
                    ball_y <= ny_neg[9:0];
                end
            end
        end
    end

    //---------- 小球 sprite 显存 64x64 ----------
    reg [11:0] ball_mem [0:4095];
    initial begin
        $readmemh("resource/ball.hex", ball_mem);
    end

    // 当前像素是否落在球内（只在有效显示区判断）
    wire in_ball = valid &&
                   (h_addr >= ball_x) && (h_addr < ball_x + BALL_SIZE) &&
                   (v_addr >= ball_y) && (v_addr < ball_y + BALL_SIZE);
    wire [9:0] dx_full = h_addr - ball_x;
    wire [9:0] dy_full = v_addr - ball_y;
    wire [5:0] sx = dx_full[5:0];
    wire [5:0] sy = dy_full[5:0];
    wire [11:0] ball12 = ball_mem[{sx, sy}];
    wire ball_opaque = (ball12 != 12'h000);   // 000 视为透明

    // 12bit RGB444 -> 24bit RGB888（低4位置0）
    wire [11:0] out12 = (mode && in_ball && ball_opaque) ? ball12
                      : { bg_data[23:20], bg_data[15:12], bg_data[7:4] };
    assign vga_data = { out12[11:8], 4'b0000,
                        out12[7:4],  4'b0000,
                        out12[3:0],  4'b0000 };

    //---------- LED 指示 ----------
    assign ld[0]      = mode;
    assign ld[5:1]    = 5'b00000;
    assign ld[9:6]    = ball_x[9:6];
    assign ld[13:10]  = ball_y[9:6];
    assign ld[15:14]  = 2'b00;

endmodule
