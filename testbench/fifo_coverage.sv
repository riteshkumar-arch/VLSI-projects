
`timescale 1ns/1ps

module fifo_coverage #(
    parameter integer FIFO_DEPTH = 16,
    parameter integer ADDR_WIDTH = 4
)(
    input logic clk,
    input logic rst,

    input logic wr_en,
    input logic rd_en,

    input logic full,
    input logic empty,

    input logic [ADDR_WIDTH-1:0] wr_ptr,
    input logic [ADDR_WIDTH-1:0] rd_ptr
);

    // Coverage counters
    integer reset_count = 0;

    integer empty_count = 0;
    integer full_count = 0;
    integer partial_count = 0;

    integer write_count = 0;
    integer read_count = 0;

    integer simultaneous_count = 0;
    integer simultaneous_request_count = 0;

    integer overflow_count = 0;
    integer underflow_count = 0;

    integer wr_wrap_count = 0;
    integer rd_wrap_count = 0;

    integer rejected_write_count = 0;
    integer rejected_read_count = 0;

    wire write_accept = wr_en && !full;
    wire read_accept  = rd_en && !empty;

    localparam logic [ADDR_WIDTH-1:0] LAST_PTR =
        ADDR_WIDTH'(FIFO_DEPTH - 1);

    always @(posedge clk) begin

        if (rst) begin
            reset_count <= reset_count + 1;
        end

        else begin

            // Occupancy status coverage

            if (empty)
                empty_count <= empty_count + 1;

            else if (full)
                full_count <= full_count + 1;

            else
                partial_count <= partial_count + 1;

            // Accepted operations

            if (write_accept)
                write_count <= write_count + 1;

            if (read_accept)
                read_count <= read_count + 1;

            // Simultaneous operations

            if (write_accept && read_accept)
                simultaneous_count <= simultaneous_count + 1;

            if (wr_en && rd_en)
                simultaneous_request_count <=
                    simultaneous_request_count + 1;

            // Overflow and underflow

            if (wr_en && full) begin
                overflow_count <= overflow_count + 1;
                rejected_write_count <= rejected_write_count + 1;
            end

            if (rd_en && empty) begin
                underflow_count <= underflow_count + 1;
                rejected_read_count <= rejected_read_count + 1;
            end

            // Pointer wraparound

            if (write_accept && wr_ptr == LAST_PTR)
                wr_wrap_count <= wr_wrap_count + 1;

            if (read_accept && rd_ptr == LAST_PTR)
                rd_wrap_count <= rd_wrap_count + 1;

        end
    end

    // Final coverage report

    final begin

        $display("");
        $display("======================================");
        $display("       FIFO FUNCTIONAL COVERAGE");
        $display("======================================");

        $display("Reset cycles              : %0d", reset_count);

        $display("Empty cycles              : %0d", empty_count);
        $display("Full cycles               : %0d", full_count);
        $display("Partial cycles            : %0d", partial_count);

        $display("Accepted writes           : %0d", write_count);
        $display("Accepted reads            : %0d", read_count);

        $display("Simultaneous accepted     : %0d",
                 simultaneous_count);

        $display("Simultaneous requests     : %0d",
                 simultaneous_request_count);

        $display("Overflow attempts         : %0d", overflow_count);
        $display("Underflow attempts        : %0d", underflow_count);

        $display("Rejected writes           : %0d",
                 rejected_write_count);

        $display("Rejected reads            : %0d",
                 rejected_read_count);

        $display("Write pointer wraps       : %0d", wr_wrap_count);
        $display("Read pointer wraps        : %0d", rd_wrap_count);

        $display("======================================");

        if (reset_count > 0 &&
            empty_count > 0 &&
            full_count > 0 &&
            partial_count > 0 &&
            write_count > 0 &&
            read_count > 0 &&
            simultaneous_count > 0 &&
            wr_wrap_count > 0 &&
            rd_wrap_count > 0) begin

            $display("BASIC FUNCTIONAL COVERAGE: PASSED");

        end
        else begin

            $display("BASIC FUNCTIONAL COVERAGE: INCOMPLETE");

        end

        $display("======================================");

    end

endmodule
