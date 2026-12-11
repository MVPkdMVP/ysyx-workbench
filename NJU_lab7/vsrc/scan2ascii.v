// ===== 扫描码转 ASCII（MuxKeyWithDefault 查表）=====
// 只处理字母/数字/常用符号（第二套扫描码，NVBoard 的 at_scancode.h 定义）。
// key = 8位通码，data = 8位 ASCII；查不到的键输出 0。
module scan2ascii (
    input  wire [7:0] scan,
    output wire [7:0] ascii
);
    // 45 个键值对：key(8) + data(8) = 16 位/对
    MuxKeyWithDefault #(45, 8, 8) lut (
        .out(ascii), .key(scan), .default_out(8'h00),
        .lut({
            8'h1C, 8'h41,   // A
            8'h32, 8'h42,   // B
            8'h21, 8'h43,   // C
            8'h23, 8'h44,   // D
            8'h24, 8'h45,   // E
            8'h2B, 8'h46,   // F
            8'h34, 8'h47,   // G
            8'h33, 8'h48,   // H
            8'h43, 8'h49,   // I
            8'h3B, 8'h4A,   // J
            8'h42, 8'h4B,   // K
            8'h4B, 8'h4C,   // L
            8'h3A, 8'h4D,   // M
            8'h31, 8'h4E,   // N
            8'h44, 8'h4F,   // O
            8'h4D, 8'h50,   // P
            8'h15, 8'h51,   // Q
            8'h2D, 8'h52,   // R
            8'h1B, 8'h53,   // S
            8'h2C, 8'h54,   // T
            8'h3C, 8'h55,   // U
            8'h2A, 8'h56,   // V
            8'h1D, 8'h57,   // W
            8'h22, 8'h58,   // X
            8'h35, 8'h59,   // Y
            8'h1A, 8'h5A,   // Z
            8'h45, 8'h30,   // 0
            8'h16, 8'h31,   // 1
            8'h1E, 8'h32,   // 2
            8'h26, 8'h33,   // 3
            8'h25, 8'h34,   // 4
            8'h2E, 8'h35,   // 5
            8'h36, 8'h36,   // 6
            8'h3D, 8'h37,   // 7
            8'h3E, 8'h38,   // 8
            8'h46, 8'h39,   // 9
            8'h29, 8'h20,   // SPACE
            8'h5A, 8'h0A,   // ENTER -> LF
            8'h0D, 8'h09,   // TAB
            8'h66, 8'h08,   // BACKSPACE
            8'h0E, 8'h60,   // ` (grave)
            8'h4E, 8'h2D,   // -
            8'h55, 8'h3D,   // =
            8'h4C, 8'h3B,   // ;
            8'h52, 8'h27    // '
        })
    );
endmodule
