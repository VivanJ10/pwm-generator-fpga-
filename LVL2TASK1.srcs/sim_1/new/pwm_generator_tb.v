
`timescale 1ns / 1ps

module pwm_generator_tb;

    reg clk;
    reg rst;
    reg [3:0] sw;

    wire pwm_out;

    // Scaled simulation configuration:
    // 1000 Hz clock
    // PWM frequencies: 10, 20, 25, 40 Hz

    pwm_generator #(
        .CLK_FREQ(1000),
        .FREQ_0(10),
        .FREQ_1(20),
        .FREQ_2(25),
        .FREQ_3(40)
    ) DUT (
        .clk(clk),
        .rst(rst),
        .sw(sw),
        .pwm_out(pwm_out)
    );

    // 10 ns clock period
    always #5 clk = ~clk;

    task reset_dut;
        begin
            @(negedge clk);
            rst = 1;
            repeat(2) @(negedge clk);
            rst = 0;
            repeat(2) @(negedge clk);
        end
    endtask

    initial begin

        clk = 0;
        rst = 0;
        sw = 4'b0000;

        $monitor("Time=%0t | SW=%b | PWM=%b",
                 $time, sw, pwm_out);

        // Initial reset
        reset_dut();

        // Test 1: 10 Hz, 25% duty
        sw = 4'b0000;
        reset_dut();
        repeat(220) @(posedge clk);

        // Test 2: 20 Hz, 50% duty
        sw = 4'b0101;
        reset_dut();
        repeat(120) @(posedge clk);

        // Test 3: 25 Hz, 75% duty
        sw = 4'b1010;
        reset_dut();
        repeat(100) @(posedge clk);

        // Test 4: 40 Hz, 100% duty
        sw = 4'b1111;
        reset_dut();
        repeat(70) @(posedge clk);

        $display("PWM TESTBENCH COMPLETED");

        $finish;

    end

    initial begin
        #100000;
        $display("Simulation timeout");
        $finish;
    end

endmodule
