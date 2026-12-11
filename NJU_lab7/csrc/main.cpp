/**********************************************************************************
 * NVBoard 上板入口（example 标准模板）
 * 与实验六不同：实验七键盘控制器需要系统时钟，这里每个仿真周期 toggle clk 产生时钟。
 **********************************************************************************/
#include <nvboard.h>
#include <Vtop.h>

// TOP_NAME 在本工程 Makefile 里定义成字符串 "Vtop"（给 nvboard 用），
// 不能当 C++ 类型名。这里直接用类型名 Vtop（与已跑通的 f3_exp 工程一致）。
static Vtop dut;

void nvboard_bind_all_pins(Vtop* top);

// 一个完整时钟周期：拉低->eval->拉高->eval
static void single_cycle() {
    dut.clk = 0; dut.eval();
    dut.clk = 1; dut.eval();
}

// 复位 n 个周期
static void reset(int n) {
    dut.rst = 1;
    while (n-- > 0) single_cycle();
    dut.rst = 0;
}

int main() {
    nvboard_bind_all_pins(&dut);
    nvboard_init();

    reset(10);

    // nvboard_update() in this NVBoard version returns void, not bool.
    // Cannot be used as a while condition; call it as a statement inside the loop.
    while (1) {
        single_cycle();
        nvboard_update();
    }
    nvboard_quit();
    return 0;
}
