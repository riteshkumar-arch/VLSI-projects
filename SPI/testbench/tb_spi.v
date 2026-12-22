
`timescale 1ns/1ps

module tb_spi;

    reg clk;
    reg rst;
    reg start;

    reg [7:0] master_data;
    reg [7:0] slave_data;

    wire mosi;
    wire miso;
    wire sclk;
    wire ss;
    wire busy;
    wire master_done;

    wire [7:0] master_rx;
    wire [7:0] slave_rx;
    wire slave_done;

    reg slave_done_seen;
    reg timed_out;

    integer pass_count;
    integer fail_count;

    // SPI Master
    spi_master #(
        .CLK_DIV(4)
    ) master (
        .clk(clk),
        .rst(rst),
        .start(start),
        .data_in(master_data),
        .miso(miso),
        .mosi(mosi),
        .sclk(sclk),
        .ss(ss),
        .busy(busy),
        .done(master_done),
        .data_out(master_rx)
    );

    // SPI Slave
    spi_slave slave (
        .rst(rst),
        .sclk(sclk),
        .ss(ss),
        .mosi(mosi),
        .data_in(slave_data),
        .miso(miso),
        .data_out(slave_rx),
        .done(slave_done)
    );

    // System clock: 10 ns period
    always #5 clk = ~clk;

    // Remember the slave done pulse.
    always @(posedge slave_done)
        slave_done_seen = 1'b1;

    // SPI test task
    task spi_test;
        input [7:0] tx_value;
        input [7:0] rx_value;

        begin
            $display("");
            $display("--------------------------------");
            $display("MASTER TX = %h", tx_value);
            $display("SLAVE TX  = %h", rx_value);

            slave_done_seen = 0;
            timed_out = 0;

            @(negedge clk);
            master_data = tx_value;
            slave_data = rx_value;
            start = 1;

            @(negedge clk);
            start = 0;

            fork
                begin
                    @(posedge master_done);
                end

                begin
                    repeat(1000) @(posedge clk);
                    timed_out = 1;
                end
            join_any

            disable fork;

            #1;

            if (!timed_out &&
                master_rx === rx_value &&
                slave_rx === tx_value &&
                slave_done_seen == 1'b1) begin

                $display("MASTER RECEIVED = %h", master_rx);
                $display("SLAVE RECEIVED  = %h", slave_rx);
                $display("SLAVE DONE SEEN = %b", slave_done_seen);
                $display("PASS: SPI COMMUNICATION SUCCESS");

                pass_count = pass_count + 1;
            end

            else begin
                $display("EXPECTED MASTER RX = %h", rx_value);
                $display("ACTUAL MASTER RX   = %h", master_rx);

                $display("EXPECTED SLAVE RX  = %h", tx_value);
                $display("ACTUAL SLAVE RX    = %h", slave_rx);

                $display("SLAVE DONE SEEN = %b", slave_done_seen);

                if (timed_out)
                    $display("ERROR: SPI TIMEOUT");

                $display("FAIL: SPI COMMUNICATION ERROR");

                fail_count = fail_count + 1;
            end

            repeat(5) @(negedge clk);
        end
    endtask

    // Main test sequence
    initial begin

        $dumpfile("SPI/simulation/spi.vcd");
        $dumpvars(0, tb_spi);

        clk = 0;
        rst = 1;
        start = 0;

        master_data = 0;
        slave_data = 0;

        slave_done_seen = 0;
        timed_out = 0;

        pass_count = 0;
        fail_count = 0;

        repeat(5) @(negedge clk);
        rst = 0;

        $display("");
        $display("================================");
        $display("SPI MASTER-SLAVE VERIFICATION");
        $display("SPI MODE 0");
        $display("================================");

        spi_test(8'hA5, 8'h3C);
        spi_test(8'h55, 8'hAA);
        spi_test(8'hF0, 8'h0F);
        spi_test(8'h12, 8'h34);

        $display("");
        $display("================================");
        $display("FINAL VERIFICATION REPORT");
        $display("================================");

        $display("TOTAL TESTS = %0d", pass_count + fail_count);
        $display("PASS COUNT = %0d", pass_count);
        $display("FAIL COUNT = %0d", fail_count);

        if (fail_count == 0)
            $display("RESULT: ALL TESTS PASSED");
        else
            $display("RESULT: TESTS FAILED");

        $display("================================");

        #20;
        $finish;
    end

endmodule
