南京大学实验七  状态机及键盘输入
========================================
（对应讲义 nju-projectn.github.io/dlco-lecture-note/exp/07.html）

【文件结构】
  vsrc/SimReg.v            讲义模板：带写使能的状态寄存器
  vsrc/MuxKeyInternal.v    讲义模板：MuxKey 查找逻辑
  vsrc/MuxKeyWithDefault.v 讲义模板：带默认值的 MuxKey
  vsrc/fsm_bin.v           任务一：9状态FSM（连续4个0或4个1 -> out=1）
  vsrc/ps2_keyboard.v      任务二：PS/2键盘控制器（讲义Listing22，带FIFO）
  vsrc/scan2ascii.v        扫描码转ASCII（45键查表）
  vsrc/key_decode.v        按键解析：通码/断码、计数、松开熄灭
  vsrc/seg7.v              七段译码（低电平点亮）
  vsrc/top.v               NVBoard顶层（两任务二合一，SW15切换）
  csrc/main.cpp            NVBoard上板入口（带系统时钟）
  constr/top.nxdc          引脚约束
  sim/sim_main.cpp         离线自检（单独编译，不进上板工程）
  Makefile                 NVBoard标准构建

【重要：与实验六的区别】
  实验六不需要系统时钟，main.cpp 是死循环刷屏；
  实验七的键盘控制器必须有时钟采样 PS2，所以 main.cpp 里每个仿真周期
  toggle 一次 clk 产生系统时钟。Makefile 与实验六相同。

【上板】把整个 NJU_lab7 目录拷到 Ubuntu VM 里：
  cd NJU_lab7
  make          # 编译
  make run      # 打开NVBoard窗口（键盘在窗口下半部分，用鼠标点按）

【模式选择】SW[15]：0=状态机任务，1=键盘任务

  ── 模式0：状态机（SW15=0）────────────────────
    讲义要求：连续4个0或连续4个1时输出z=1，允许重叠。
    SW[1]   = 输入 w
    BTNU 或 SW[0] = 复位（高有效）
    BTNC    = 手动时钟，按一下打一拍（按讲义 KEY0 的用法）
    LD[0]   = 输出 z
    LD[4:1] = 4位状态编码（可对照讲义 Table 7 的 A~I）
    SEG0    = 状态编码（十六进制显示）
    测试：SW[1] 保持1，连按 BTNC 4下，第4下起 LD[0] 亮；
          再按第5下仍亮（允许重叠）。SW[1]=0 连按4下同理。

  ── 模式1：键盘（SW15=1）验收要求 ──────────────
    SEG1/SEG0 = 当前按键的键码（十六进制，如 A 键=1C）
    SEG3/SEG2 = 对应 ASCII 码（如 A=41）
    SEG5/SEG4 = 按键总次数（十进制 BCD，按住不放只算一次）
    松开按键时 SEG3~SEG0 全灭（次数仍显示）
    LD[0] = ready（有键码待读）, LD[1] = overflow
    测试：鼠标点 NVBoard 键盘上的 A 键，应显示 键码1C / ASCII41 / 次数+1；
          松开后低四位熄灭，次数保持。

【在线测试】讲义三个在线测试项对应三个核心模块，可单独提交：
  状态机 -> fsm_bin.v（依赖 SimReg/MuxKeyInternal/MuxKeyWithDefault）
  桶形? 无，实验七在线测试主要是状态机与键盘控制器
  键盘控制器 -> ps2_keyboard.v
  若平台要求特定模块名/端口名，改对应模块的端口声明即可，逻辑不用动。

【离线自检】（不装NVBoard也能验证键盘接收）
  cd NJU_lab7/sim
  verilator --cc --exe --build --top-module top --public-flat-rw \
      ../vsrc/SimReg.v ../vsrc/MuxKeyInternal.v ../vsrc/MuxKeyWithDefault.v \
      ../vsrc/fsm_bin.v ../vsrc/scan2ascii.v ../vsrc/seg7.v \
      ../vsrc/ps2_keyboard.v ../vsrc/key_decode.v ../vsrc/top.v \
      sim_main.cpp -o sim_top --Mdir obj_sim
  ./obj_sim/Vtop
  预期：按A键 keycode=1c ascii=41 cnt=1，松开后 cnt=1，按S键 cnt=2，最后 SIM PASSED

【数码管说明（重要）】
  NVBoard 物理上有 8 位数码管（SEG0~SEG7），低电平点亮。
  本实验只用 6 位（SEG0~SEG5），高两位 SEG6/SEG7 必须在 top.v 里
  显式驱动全 1（熄灭）并在 top.nxdc 里绑定，否则悬空=0=点亮，会显示成 "88"。
  已修复：top.v 的 SEG6/SEG7/DEC6P/DEC7P 均已驱动熄灭，nxdc 已绑定。

【按键显示说明（重要）】
  键盘任务必须先拨 SW15=1 才启用；SW15=0 是状态机任务，点键盘无显示变化。
  进入键盘模式后，必须【按住】NVBoard 窗口下半部分的按键（鼠标点住不放）才有显示；
  松开后 SEG3~SEG0 熄灭，只保留 SEG5/SEG4 的次数。
  若按住仍无变化，检查 LD0：LD0=kb_ready，有键码待读时会亮，可据此定位是
  键盘采样问题还是显示译码问题。

【已做验证】
  - 9个.v 文件全部通过 xvlog -sv 语法预检，无错误无警告
  - 状态机逻辑穷举验证：连续4连0/4连1、允许重叠、连续5个1第4/5拍均输出1，全对
  - 扫描码表45键无重复，键值与 NVBoard at_scancode.h 一致
  - Makefile 命令行为真 Tab 缩进（不会 missing separator）

【高级选做（未做）】
  支持 Shift/CTRL 组合键、大小写转换、LED 显示组合键状态。
  需要的话告诉我，我在 key_decode 里加组合键状态跟踪。
