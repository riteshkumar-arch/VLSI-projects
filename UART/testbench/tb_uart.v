
`timescale 1ns/1ps

module tb_uart;

    reg clk;
    reg rst;
    reg tx_start;
    reg [7:0] data_in;

    wire tx;
    wire tx_busy;
    wire tx_done;

    wire [7:0] data_out;
    wire rx_done;

    integer pass_count;
    integer fail_count;

    // Transmitter
    uart_tx #(
        .CLKS_PER_BIT(16)
    ) transmitter (
        .clk(clk),
        .rst(rst),
        .tx_start(tx_start),
        .data_in(data_in),
        .tx(tx),
        .tx_busy(tx_busy),
        .tx_done(tx_done)
    );

    // Receiver
    uart_rx #(
        .CLKS_PER_BIT(16)
    ) receiver (
        .clk(clk),
        .rst(rst),
        .rx(tx),
        .data_out(data_out),
        .rx_done(rx_done)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task to transmit and verify data
    task send_byte;
        input [7:0] test_data;

        begin
            $display("");
            $display("Starting test: TX = %h", test_data);

            // Apply input data
            @(negedge clk);
            data_in = test_data;
            tx_start = 1'b1;

            @(negedge clk);
            tx_start = 1'b0;

            // Wait for receiver completion
            fork
                begin
                    @(posedge rx_done);
                    #1;

                    if (data_out === test_data) begin
                        $display("PASS: TX=%h RX=%h",
                                 test_data, data_out);
                        pass_count = pass_count + 1;
                    end
                    else begin
                        $display("FAIL: TX=%h RX=%h",
                                 test_data, data_out);
                        fail_count = fail_count + 1;
                    end
                end

                begin
                    repeat(2500) @(posedge clk);
                    $display("TIMEOUT: No receiver completion");
                    fail_count = fail_count + 1;
                end
            join_any

            disable fork;

            // Allow receiver to return to IDLE
            repeat(5) @(negedge clk);

        end
    endtask

    // Main test sequence
    initial begin

        $dumpfile("UART/simulation/uart.vcd");
        $dumpvars(0, tb_uart);

        clk = 0;
        rst = 1;
        tx_start = 0;
        data_in = 0;

        pass_count = 0;
        fail_count = 0;

        // Reset
        repeat(5) @(negedge clk);
        rst = 0;

        $display("================================");
        $display("UART TRANSMITTER-RECEIVER TEST");
        $display("================================");

        // TEST CASE 1
        send_byte(8'hA5);

        // TEST CASE 2
        send_byte(8'h3C);

        // TEST CASE 3
        send_byte(8'h55);

        // TEST CASE 4
        send_byte(8'hF0);

        // Final report
        $display("");
        $display("================================");
        $display("UART VERIFICATION SUMMARY");
        $display("================================");

        $display("TOTAL TESTS = %0d",
                 pass_count + fail_count);

        $display("PASS COUNT  = %0d", pass_count);
        $display("FAIL COUNT  = %0d", fail_count);

        if (fail_count == 0)
            $display("FINAL RESULT: ALL TESTS PASSED");
        else
            $display("FINAL RESULT: TESTS FAILED");

        $display("================================");

        #20;
        $finish;

    end

endmodule
