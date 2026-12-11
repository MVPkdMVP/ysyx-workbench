南京大学实验六  移位寄存器及桶形移位器
========================================
（对应讲义 nju-projectn.github.io/dlco-lecture-note/exp/06.html）

【文件结构】
  vsrc/shift_reg.v       8位移位寄存器（8种模式，时序）
  vsrc/barrel_shifter.v  8位桶形移位器（组合，三级MUX）
  vsrc/lfsr.v            8位LFSR伪随机数（周期255）
  vsrc/seg7.v            七段译码（低电平点亮）
  vsrc/top.v             NVBoard顶层（三合一 + 数码管显示）
  csrc/main.cpp          NVBoard上板入口
  constr/top.nxdc        引脚约束
  sim/sim_main.cpp       离线自检（单独编译，不进上板工程）
  Makefile               NVBoard标准构建

【上板】把整个 NJU_lab6 目录拷到 Ubuntu VM 里，然后：
  cd NJU_lab6
  make            # 编译
  make run        # 打开NVBoard窗口

【开关操作】SW[15:14] 选模式：
  00 = 移位寄存器
       SW[11:4]=置数数据, SW[3]=串行输入, SW[2:0]=控制位
       控制位: 000清0 001置数 010逻辑右移 011逻辑左移
               100算术右移 101串行输入 110循环右移 111循环左移
       BTNC按一下=一个时钟沿, LD[7:0]=结果
  01 = 桶形移位器（组合，拨开关立刻出结果）
       SW[7:0]=din, SW[10:8]=shamt, SW[11]=L/R(1左0右), SW[12]=A/L(1算术0逻辑)
       LD[7:0]=dout
  10 = LFSR
       BTNU或SW[0]=复位(种子0x01), BTNC按一下=前进一个随机数
       LD[7:0]=状态, 数码管SEG1/SEG0=两位十六进制

  注：所有模式共用数码管，显示的是 LD[7:0] 的十六进制。

【离线自检】（不装NVBoard也能验证三个模块逻辑）
  verilator --cc --exe --build --top-module top \
      vsrc/*.v sim/sim_main.cpp -o sim --Mdir obj_sim
  ./obj_sim/Vtop
  预期输出：8192组合全过 + 8模式全过 + LFSR period=255，最后 PASSED

【讲义没给在线测试的模块名/端口名】
  三个功能模块用讲义原名(din/dout/shamt/L_R/A_L, Q, ctrl 等)，
  若在线测试平台要求特定端口名，只需改对应模块的端口声明，逻辑不用动。
