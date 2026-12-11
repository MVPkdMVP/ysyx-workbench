/**********************************************************************************
 * NVBoard 上板入口：死循环刷新画面
 * （来自 nvboard example 模板，实验一/二/三同款）
 **********************************************************************************/
#include <nvboard.h>
#include <Vtop.h>

static TOP_NAME dut;

void nvboard_bind_all_pins(TOP_NAME* top);

int main() {
    nvboard_bind_all_pins(&dut);
    nvboard_init();

    while (1) {
        nvboard_update();
        dut.eval();
    }
    nvboard_quit();
    return 0;
}
