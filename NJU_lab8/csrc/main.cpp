/**********************************************************************************
 * NVBoard 上板入口（实验八 VGA）
 * 与实验七相同：每个仿真周期 toggle clk 产生系统时钟。
 * VGA 窗口在 NVBoard 界面下半部分。
 **********************************************************************************/
#include <nvboard.h>
#include <Vtop.h>

// TOP_NAME 在 Makefile 里定义成字符串 "Vtop"，不能当 C++ 类型名，直接用 Vtop
static Vtop dut;

void nvboard_bind_all_pins(Vtop* top);

static void single_cycle() {
    dut.clk = 0; dut.eval();
    dut.clk = 1; dut.eval();
}

static void reset(int n) {
    dut.rst = 1;
    while (n-- > 0) single_cycle();
    dut.rst = 0;
}

int main() {
    nvboard_bind_all_pins(&dut);
    nvboard_init();

    reset(10);

    // 本版 NVBoard 的 nvboard_update() 返回 void，用 while(1) 循环
    while (1) {
        single_cycle();
        nvboard_update();
    }
    nvboard_quit();
    return 0;
}
