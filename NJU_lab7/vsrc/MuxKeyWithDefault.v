// ===== 讲义模板：带默认值的键值选择器（MuxKey） =====
module MuxKeyWithDefault #(
    parameter NR_KEY = 2,
    parameter KEY_LEN = 1,
    parameter DATA_LEN = 1
) (
    output wire [DATA_LEN-1:0] out,
    input  wire [KEY_LEN-1:0]  key,
    input  wire [DATA_LEN-1:0] default_out,
    input  wire [NR_KEY*(KEY_LEN+DATA_LEN)-1:0] lut
);
    MuxKeyInternal #(NR_KEY, KEY_LEN, DATA_LEN, 1) i0
        (out, key, default_out, lut);
endmodule
