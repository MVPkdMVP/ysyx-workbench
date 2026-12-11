// ===== 讲义模板：带写使能的状态寄存器 =====
module SimReg #(
    parameter WIDTH = 4,
    parameter INIT_VALUE = 0
) (
    input  wire             clk,
    input  wire             reset,     // 高有效异步复位
    input  wire [WIDTH-1:0] din,
    output wire [WIDTH-1:0] dout,
    input  wire             wen        // 写使能
);
    reg [WIDTH-1:0] reg_data = INIT_VALUE;

    always @(posedge clk or posedge reset) begin
        if (reset)
            reg_data <= INIT_VALUE;
        else if (wen)
            reg_data <= din;
    end

    assign dout = reg_data;
endmodule
