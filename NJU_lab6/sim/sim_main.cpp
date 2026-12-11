/**********************************************************************************
 * 实验六 仿真自检：穷举验证三个功能模块（对应讲义三个在线测试项）
 * 用法（Linux/VM，无需 NVBoard）：
 *   verilator --cc --exe --build --top-module top \
 *       vsrc/*.v csrc/sim_main.cpp -o sim  --Mdir obj_sim
 *   ./obj_sim/Vtop
 **********************************************************************************/
#include <cstdio>
#include <cstdlib>
#include "Vtop.h"
#include "verilated.h"

static int errors = 0;
#define CHECK(cond, fmt, ...) do { if (!(cond)) { \
    printf("FAIL " fmt "\n", ##__VA_ARGS__); errors++; } } while (0)

// 参考模型：桶形移位器
static unsigned ref_barrel(unsigned din, unsigned shamt, int LR, int AL) {
    if (LR) return (din << shamt) & 0xff;                 // 左移
    if (!AL) return din >> shamt;                          // 逻辑右移
    if (shamt == 0) return din;                            // 算术右移0位
    if (din & 0x80) return (din >> shamt) | (0xff << (8 - shamt)) & 0xff; // 补符号位
    return din >> shamt;
}

int main(int argc, char **argv) {
    Verilated::commandArgs(argc, argv);
    Vtop *dut = new Vtop;

    // ---------- 测试1：桶形移位器 8192 组合（mode=01） ----------
    // 端口映射: SW[7:0]=din, SW[10:8]=shamt, SW[11]=L_R, SW[12]=A_L, SW[15:14]=01
    for (unsigned din = 0; din < 256; din++)
    for (unsigned sh = 0; sh < 8; sh++)
    for (unsigned LR = 0; LR < 2; LR++)
    for (unsigned AL = 0; AL < 2; AL++) {
        dut->SW = (1 << 14) | (AL << 12) | (LR << 11) | (sh << 8) | din;
        dut->eval();
        unsigned got = dut->LD & 0xff;
        unsigned exp = ref_barrel(din, sh, LR, AL);
        CHECK(got == exp, "barrel din=%u sh=%u LR=%u AL=%u got=%02x exp=%02x",
              din, sh, LR, AL, got, exp);
    }
    printf("[1] barrel_shifter: 8192 patterns done\n");

    // ---------- 测试2：移位寄存器 8 种模式（mode=00） ----------
    // 端口映射: SW[2:0]=ctrl, SW[3]=serial_in, SW[11:4]=load, SW[15:14]=00
    auto tick = [&](unsigned ctrl, unsigned serial, unsigned load) {
        dut->SW = (load << 4) | (serial << 3) | ctrl;
        dut->BTNC = 0; dut->eval();
        dut->BTNC = 1; dut->eval();
        return (unsigned)(dut->LD & 0xff);
    };
    dut->BTNU = 1; dut->eval();                    // 全局复位
    dut->BTNU = 0; dut->eval();
    CHECK(tick(0,0,0) == 0x00, "shift clear");     // 清0
    CHECK(tick(1,0,0xA5) == 0xA5, "shift load");   // 置数
    CHECK(tick(2,0,0) == 0x52, "shift logic right 0xA5>>1");  // 逻辑右移
    CHECK(tick(3,0,0) == 0xA4, "shift logic left  0x52<<1");  // 逻辑左移
    CHECK(tick(6,0,0) == 0x52, "shift rotate right");           // 循环右移
    CHECK(tick(7,0,0) == 0xA4, "shift rotate left");            // 循环左移
    printf("[2] shift_reg: 8 modes done\n");

    // ---------- 测试3：LFSR 周期 255（mode=10） ----------
    dut->SW = (2 << 14) | (1 << 0);   // mode=10, reset=1
    dut->BTNU = 0;
    dut->BTNC = 0; dut->eval();
    dut->BTNC = 1; dut->eval();       // 复位 -> 种子 0x01
    dut->SW = (2 << 14);              // reset=0，开始跑
    unsigned first = dut->LD & 0xff;
    int period = 1;
    for (int i = 0; i < 300; i++) {
        dut->BTNC = 0; dut->eval();
        dut->BTNC = 1; dut->eval();
        unsigned cur = dut->LD & 0xff;
        if (cur == first) break;
        period++;
    }
    CHECK(period == 255, "LFSR period=%d (expect 255)", period);
    printf("[3] lfsr: period=%d (seed=0x%02x)\n", period, first);

    printf("\n==== %s: %d errors ====\n", errors ? "FAILED" : "PASSED", errors);
    delete dut;
    return errors ? 1 : 0;
}
