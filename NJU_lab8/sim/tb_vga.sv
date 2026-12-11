/**********************************************************************************
 * 离线自检：VGA 时序 + 弹球边界反弹
 * 压缩 vga_ctrl 的帧参数（一帧 10x10=100 时钟），快速跑几百帧验证：
 *   1) 球从 (0,0) 向右下移动
 *   2) 碰到 X_MAX/Y_MAX 后 dir 翻转、位置钳位
 *   3) 回到 0 后 dir 再翻回（循环反弹）
 * 在 NJU_lab8 目录下运行：
 *   xvlog -sv vsrc/vga_ctrl.v vsrc/vmem.v vsrc/top.v sim/tb_vga.sv
 *   xelab -debug typical tb_vga -s sim_vga
 *   xsim sim_vga -runall
 **********************************************************************************/
`timescale 1ns/1ps

module tb_vga;
    reg clk = 0;
    reg rst = 1;
    reg [15:0] sw = 16'h0000;
    reg btnc = 0;
    wire [15:0] ld;
    wire VGA_CLK, VGA_HSYNC, VGA_VSYNC, VGA_BLANK_N;
    wire [7:0] VGA_R, VGA_G, VGA_B;

    // 压缩帧参数：一帧 100 个像素时钟（正常是 800x525）
    defparam dut.u_vga.h_frontporch = 1;
    defparam dut.u_vga.h_active     = 2;
    defparam dut.u_vga.h_backporch  = 9;
    defparam dut.u_vga.h_total      = 10;
    defparam dut.u_vga.v_frontporch = 1;
    defparam dut.u_vga.v_active     = 2;
    defparam dut.u_vga.v_backporch  = 9;
    defparam dut.u_vga.v_total      = 10;

    top dut (
        .clk(clk), .rst(rst), .sw(sw), .btnc(btnc), .ld(ld),
        .VGA_CLK(VGA_CLK), .VGA_HSYNC(VGA_HSYNC), .VGA_VSYNC(VGA_VSYNC),
        .VGA_BLANK_N(VGA_BLANK_N), .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B)
    );

    integer errors = 0;
    integer frame = 0;
    integer prev_x, prev_y;
    reg prev_dirx, prev_diry;

    // 每个时钟翻转，帧末检测（在 posedge 后采样）
    always #5 clk = ~clk;

    task check(input cond, input [127:0] msg);
        if (!cond) begin
            $display("FAIL: %0s", msg);
            errors = errors + 1;
        end
    endtask

    initial begin
        // 复位
        rst = 1; sw = 16'h8002;  // bit15=1 弹球模式, bit[2:1]=01 -> speed=1
        repeat(5) @(posedge clk);
        #1 rst = 0;
        @(posedge clk); #1;

        check(dut.ball_x == 0, "reset ball_x=0");
        check(dut.ball_y == 0, "reset ball_y=0");
        check(dut.dir_x == 0, "reset dir_x=right");
        check(dut.dir_y == 0, "reset dir_y=down");

        // 等一帧（100 个时钟 = 压缩后的一帧），确认球移动了
        prev_x = dut.ball_x; prev_y = dut.ball_y;
        repeat(100) @(posedge clk);
        #1;
        check(dut.ball_x > prev_x, "ball_x increases after 1 frame");
        check(dut.ball_y > prev_y, "ball_y increases after 1 frame");

        // 跑 1300 帧，每帧 100 时钟，监控反弹是否发生
        // speed=1, X_MAX=576 => 约 576 帧到右边界，1152 帧回到 0
        for (frame = 0; frame < 1300; frame = frame + 1) begin
            prev_dirx = dut.dir_x;
            prev_diry = dut.dir_y;
            prev_x = dut.ball_x;
            prev_y = dut.ball_y;
            repeat(100) @(posedge clk);
            #1;
            // 位置必须在合法范围
            check(dut.ball_x <= 576, "ball_x within [0,576]");
            check(dut.ball_y <= 416, "ball_y within [0,416]");
            // 到边界后 dir 应翻转
            if (prev_x == 576 && prev_dirx == 0)
                check(dut.dir_x == 1, "dir_x flips to left at right edge");
            if (prev_x == 0 && prev_dirx == 1)
                check(dut.dir_x == 0, "dir_x flips to right at left edge");
            if (prev_y == 416 && prev_diry == 0)
                check(dut.dir_y == 1, "dir_y flips up at bottom edge");
            if (prev_y == 0 && prev_diry == 1)
                check(dut.dir_y == 0, "dir_y flips down at top edge");
        end

        if (errors == 0)
            $display("TEST PASSED: VGA bounce logic OK (1300 frames)");
        else
            $display("TEST FAILED: %0d errors", errors);
        $finish;
    end
endmodule
