/**********************************************************************************
 * 离线自检（不需要 NVBoard，纯 Verilator 仿真）
 * 验证：键盘控制器能正确接收扫描码 0x1C(A) / 0xF0 断码，并驱动按键次数与显示。
 * 单独编译，不要放进 csrc/（两个 main 会冲突）。
 *
 * 编译运行：
 *   verilator --cc --exe --build --top-module top --public-flat-rw \
 *       ../vsrc/SimReg.v ../vsrc/MuxKeyInternal.v ../vsrc/MuxKeyWithDefault.v \
 *       ../vsrc/fsm_bin.v ../vsrc/scan2ascii.v ../vsrc/seg7.v \
 *       ../vsrc/ps2_keyboard.v ../vsrc/key_decode.v ../vsrc/top.v \
 *       sim_main.cpp -o sim_top --Mdir obj_sim
 *   ./obj_sim/Vtop
 **********************************************************************************/
#include <cstdio>
#include "Vtop.h"
#include "verilated.h"

static Vtop *top;
static vluint64_t sim_time = 0;

// 产生一个系统时钟周期，同时采样
static void tick() {
    top->clk = 0; top->eval();
    top->clk = 1; top->eval();
    sim_time++;
}

// 模拟 PS/2 主机发送一个字节：起始0 + 8数据(低在前) + 奇校验 + 停止1
// 每个 bit 在 ps2_clk 下降沿被键盘控制器采样；这里按“下降沿前置数据，再拉低时钟”的方式
static void ps2_send(unsigned char code) {
    unsigned char parity = code;
    parity ^= parity >> 4; parity ^= parity >> 2; parity ^= parity >> 1;
    parity &= 1;
    // 11 位帧：bit0=start, bit1..8=data, bit9=parity(奇校验=~xor), bit10=stop
    unsigned short frame = (1<<10) | ((~parity & 1)<<9) | (code<<1) | 0;
    for (int i = 0; i < 11; i++) {
        top->ps2_data = (frame >> i) & 1;
        top->ps2_clk = 1; tick(); tick();          // 时钟高，数据稳定
        top->ps2_clk = 0; tick(); tick();          // 下降沿 -> 键盘控制器采样
        top->ps2_clk = 1; tick();                  // 回到高
    }
}

int main() {
    top = new Vtop;
    top->rst = 1; top->BTNU = 0; top->BTNC = 0; top->SW = 0x8000; // 键盘模式
    top->ps2_clk = 1; top->ps2_data = 1;
    for (int i = 0; i < 20; i++) tick();
    top->rst = 0;
    for (int i = 0; i < 20; i++) tick();

    // 按 A 键：通码 0x1C，然后断码 F0 1C
    ps2_send(0x1C);
    for (int i = 0; i < 50; i++) tick();
    printf("after press A: keycode=%02x ascii=%02x cnt=%d\n",
           top->keycode, top->ascii, top->press_cnt);
    ps2_send(0xF0);
    ps2_send(0x1C);
    for (int i = 0; i < 50; i++) tick();
    printf("after release A: cnt=%d\n", top->press_cnt);

    // 按 S 键：通码 0x1B
    ps2_send(0x1B);
    for (int i = 0; i < 50; i++) tick();
    printf("after press S: keycode=%02x ascii=%02x cnt=%d\n",
           top->keycode, top->ascii, top->press_cnt);

    int pass = (top->press_cnt == 2);
    printf(pass ? "SIM PASSED\n" : "SIM FAILED\n");
    delete top;
    return pass ? 0 : 1;
}
