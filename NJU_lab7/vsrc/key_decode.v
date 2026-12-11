// ===== 按键解析状态机 =====
// 输入是键盘控制器送来的扫描码字节流：
//   通码(make code)   = 按键码本身，表示按下
//   断码前缀 0xF0     = 表示松开，后面跟一字节通码
// 功能：
//   收到通码 -> 锁存键码+ASCII、低四位点亮、次数+1
//   收到 0xF0 -> 松开，低四位全灭
//   按住不放时键盘会重复发通码 -> 忽略，不重复计数
module key_decode (
    input  wire        clk,
    input  wire        rst_n,       // 低有效复位
    input  wire        ready,       // 键盘控制器：有数据
    input  wire [7:0]  data,        // 当前扫描码字节
    output wire        nextdata_n,  // 0 = 取走当前字节
    output reg  [7:0]  keycode,     // 当前按键通码
    output wire [7:0]  ascii,       // 对应 ASCII
    output reg  [7:0]  press_cnt,   // 按键总次数（按住只算一次）
    output reg         seg_en       // 低四位显示使能（松开为0）
);
    localparam [1:0] IDLE = 2'd0, WAIT_BREAK = 2'd1, WAIT_BREAK_CODE = 2'd2;

    reg [1:0] state;
    wire [7:0] ascii_val;

    // 持续取数：每个 ready 周期消费一个字节，不漏键
    assign nextdata_n = 1'b0;

    scan2ascii u_s2a (.scan(keycode), .ascii(ascii_val));
    assign ascii = ascii_val;

    always @(posedge clk) begin
        if (!rst_n) begin
            state      <= IDLE;
            keycode    <= 8'h00;
            seg_en     <= 1'b0;
            press_cnt  <= 8'd0;
        end else if (ready) begin
            case (state)
                IDLE: begin
                    // 忽略断码前缀 0xF0 和扩展前缀 0xE0，其余当作通码
                    if (data != 8'hF0 && data != 8'hE0) begin
                        keycode   <= data;
                        seg_en    <= 1'b1;
                        press_cnt <= press_cnt + 8'd1;
                        state     <= WAIT_BREAK;
                    end
                end
                WAIT_BREAK: begin
                    if (data == 8'hF0) begin
                        seg_en <= 1'b0;             // 松开 -> 低四位全灭
                        state  <= WAIT_BREAK_CODE;
                    end
                    // 否则是按住不放的重复通码：忽略，不重复计数
                end
                WAIT_BREAK_CODE: begin
                    state <= IDLE;                  // 吃掉断码尾字节
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
