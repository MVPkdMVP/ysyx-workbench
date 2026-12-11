南京大学实验八  VGA接口控制器实现
========================================
（对应讲义 nju-projectn.github.io/dlco-lecture-note/exp/08.html）

【讲义 vs 本工程的差异】
  讲义用的是 DE10-Standard 开发板 + Quartus + .mif 显存初始化；
  本工程是 NVBoard + Verilator 版本（和实验六/七同一套环境）：
    - 显存用 $readmemh 读 .hex，不用 .mif
    - VGA_CLK 直接用系统 clk（NVBoard 官方 example 同款）
    - 颜色方案用讲义"建议方案"：12bit RGB444（R/G/B 各 4bit），
      输出时 4bit 放高 4 位、低 4 位置 0

【两个验收任务，SW15 切换】
  SW15 = 0  静态图片显示
    VGA 窗口显示 resource/picture.hex（640x480 彩虹条纹 + 中心圆环）
    LD0 灭

  SW15 = 1  弹性碰撞（弹球）
    64x64 红色小球在屏幕内移动，碰到上下左右边界后反弹（速度分量取反）
    SW[2:1] = 速度档：01->1格/帧  10->2  11->3  00->4
    BTNC    = 小球复位到左上角
    LD0 亮，LD[9:6]=球x坐标高4位，LD[13:10]=球y坐标高4位

【文件结构】
  vsrc/vga_ctrl.v     VGA 控制器（讲义Listing26 / NVBoard example，640x480；
                      额外输出 frame_end 帧末脉冲给弹球用）
  vsrc/vmem.v         12bit 显存 640x512，$readmemh 读 picture.hex，地址{h_addr,v_addr[8:0]}
  vsrc/top.v          顶层：模式切换 + 弹球位置/反弹逻辑 + sprite 叠加
  resource/picture.hex 背景图 640x512（327680 words，按列排列，480行以下填白）
  resource/ball.hex    小球 sprite 64x64（4096 words，000 视为透明）
  gen_picture.py       生成上面两个 hex 的脚本（改图案后重跑它）
  csrc/main.cpp       NVBoard 上板入口（while(1)，本版 nvboard_update 返回 void）
  constr/top.nxdc     引脚约束（含 VGA 5+24 信号、SW/LD/BTN）
  sim/tb_vga.sv       离线自检：压缩帧参数，验证 1300 帧反弹逻辑（已通过）
  Makefile            NVBoard 标准构建（与实验七相同）

【上板步骤】把整个 NJU_lab8 目录拷到 Ubuntu VM 里：
  cd NJU_lab8
  make           # 编译，生成 build/top
  make run       # 打开 NVBoard 窗口；VGA 画面在窗口下半部分

  注意：resource/*.hex 用相对路径读取，make run 必须在工程根目录执行。

【离线自检（不需要 NVBoard，在 VM 或本机 Vivado 均可）】
  cd NJU_lab8
  xvlog -sv vsrc/vga_ctrl.v vsrc/vmem.v vsrc/top.v sim/tb_vga.sv
  xelab -debug typical tb_vga -s sim_vga
  xsim sim_vga -runall
  应输出：TEST PASSED: VGA bounce logic OK (1300 frames)

【已做验证】
  - 3 个 .v 通过 xvlog -sv 语法预检，无错误
  - 弹球自检 tb：1300 帧边界反弹全对（位置钳位 + dir 翻转）
  - picture.hex 327680 words / ball.hex 4096 words，格式与 $readmemh 匹配

【几个容易踩的点】
  - 球位置必须"按帧"更新（frame_end），不能每个像素时钟更新，
    否则 25MHz 下球一瞬间飞出屏幕。
  - NVBoard 的 .hex 路径相对运行目录，别在别的目录 make run。
  - 12bit->24bit 是把 4bit 放高 4 位，不是直接赋值。
  - 老版 NVBoard 的 nvboard_update() 返回 void，main.cpp 用 while(1)。
