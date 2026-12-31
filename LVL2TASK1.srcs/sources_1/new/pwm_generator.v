
module pwm_generator #(
    parameter integer CLK_FREQ = 50000000,

    // Parameters can be scaled down for simulation
    parameter integer FREQ_0 = 500,
    parameter integer FREQ_1 = 1000,
    parameter integer FREQ_2 = 2000,
    parameter integer FREQ_3 = 5000
)(
    input wire clk,
    input wire rst,
    input wire [3:0] sw,
    output wire pwm_out
);

    reg [31:0] counter;

    reg [31:0] period_count;
    reg [31:0] high_count;

    // Frequency selection
    always @(*) begin
        case (sw[1:0])
            2'b00: period_count = CLK_FREQ / FREQ_0;
            2'b01: period_count = CLK_FREQ / FREQ_1;
            2'b10: period_count = CLK_FREQ / FREQ_2;
            2'b11: period_count = CLK_FREQ / FREQ_3;
            default: period_count = CLK_FREQ / FREQ_0;
        endcase
    end

    // Duty cycle selection
    always @(*) begin
        case (sw[3:2])
            2'b00: high_count = period_count / 4;
            2'b01: high_count = period_count / 2;
            2'b10: high_count = (period_count * 3) / 4;
            2'b11: high_count = period_count;
            default: high_count = period_count / 2;
        endcase
    end

    // PWM counter
    always @(posedge clk) begin
        if (rst) begin
            counter <= 0;
        end
        else if (counter >= period_count - 1) begin
            counter <= 0;
        end
        else begin
            counter <= counter + 1;
        end
    end

    // PWM output generation
    assign pwm_out = (counter < high_count);

endmodule

