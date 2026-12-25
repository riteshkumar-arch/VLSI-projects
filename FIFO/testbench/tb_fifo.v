
`timescale 1ns/1ps

module tb_fifo;

    reg clk;
    reg rst;
    reg wr_en;
    reg rd_en;
    reg [7:0] data_in;

    wire [7:0] data_out;
    wire full;
    wire empty;

    // Instantiate FIFO
    fifo uut (
        .clk(clk),
        .rst(rst),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .data_in(data_in),
        .data_out(data_out),
        .full(full),
        .empty(empty)
    );

    // Generate clock
    always #5 clk = ~clk;

    initial begin

        // Create waveform file
        $dumpfile("FIFO/simulation/fifo.vcd");
        $dumpvars(0, tb_fifo);

        // Initialize signals
        clk = 0;
        rst = 1;
        wr_en = 0;
        rd_en = 0;
        data_in = 0;

        // Reset FIFO
        #10;
        rst = 0;

        $display("FIFO TEST STARTED");

        // Write 8 values into FIFO
        repeat (8) begin
            @(negedge clk);
            wr_en = 1;
            data_in = data_in + 10;
            @(posedge clk);
            #1;
            $display("WRITE: Data = %d, Full = %b", data_in, full);
        end

        // Stop writing
        @(negedge clk);
        wr_en = 0;

        // Try writing when FIFO is full
        data_in = 100;
        wr_en = 1;
        @(posedge clk);
        #1;
        $display("FULL CHECK: Full = %b", full);

        @(negedge clk);
        wr_en = 0;

        // Read all 8 values
        repeat (8) begin
            @(negedge clk);
            rd_en = 1;
            @(posedge clk);
            #1;
            $display("READ: Data = %d, Empty = %b",
                     data_out, empty);
        end

        // Stop reading
        @(negedge clk);
        rd_en = 0;

        // Try reading when FIFO is empty
        @(posedge clk);
        #1;
        $display("EMPTY CHECK: Empty = %b", empty);

        $display("FIFO TEST COMPLETED");

        #10;
        $finish;

    end

endmodule
