`timescale 1ns/1ps
/**********************************************************************************
 * 12bit 低比特显存（讲义"建议方案"）
 *   容量 640 x 512 word，每 word 12bit（R/G/B 各 4bit）
 *   地址 = {h_addr[9:0], v_addr[8:0]}（19bit），行按 512 分配方便寻址
 *   用 $readmemh 从 resource/picture.hex 初始化（NVBoard/Verilator 不认 .mif）
 *   输出 RGB888：4bit 值放到高 4 位，低 4 位置 0
 **********************************************************************************/
module vmem (
    input  wire [9:0]  h_addr,
    input  wire [8:0]  v_addr,
    output wire [23:0] vga_data
);

    // 640 * 512 = 327680 个 12bit 单元
    reg [11:0] mem [0:327679];

    initial begin
        $readmemh("resource/picture.hex", mem);
    end

    wire [18:0] addr = {h_addr, v_addr};

    assign vga_data = { mem[addr][11:8], 4'b0000,   // R
                        mem[addr][7:4],  4'b0000,   // G
                        mem[addr][3:0],  4'b0000 }; // B

endmodule
