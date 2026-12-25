
`timescale 1ns/1ps

module fifo_sva #(
    parameter integer FIFO_DEPTH  = 16,
    parameter integer ADDR_WIDTH  = 4,
    parameter integer COUNT_WIDTH = 5
)(
    input logic clk,
    input logic rst,

    input logic wr_en,
    input logic rd_en,

    input logic full,
    input logic empty,

    input logic [ADDR_WIDTH-1:0] wr_ptr,
    input logic [ADDR_WIDTH-1:0] rd_ptr,

    input logic [COUNT_WIDTH-1:0] count
);

    // Sized constants
    localparam logic [ADDR_WIDTH-1:0] LAST_PTR =
        FIFO_DEPTH - 1;

    localparam logic [COUNT_WIDTH-1:0] DEPTH_COUNT =
        FIFO_DEPTH;

    // Accepted operations
    wire write_accept = wr_en && !full;
    wire read_accept  = rd_en && !empty;

    // Startup protection
    logic past_valid = 1'b0;

    always_ff @(posedge clk) begin
        if (rst)
            past_valid <= 1'b0;
        else
            past_valid <= 1'b1;
    end

    // =============================================
    // 1. FULL AND EMPTY MUTUALLY EXCLUSIVE
    // =============================================

    property p_not_full_and_empty;
        @(posedge clk)
        disable iff (rst || !past_valid)
        !(full && empty);
    endproperty

    a_not_full_and_empty:
        assert property (p_not_full_and_empty)
        else $error("SVA FAIL: FULL and EMPTY together");


    // =============================================
    // 2. OCCUPANCY RANGE
    // =============================================

    property p_count_range;
        @(posedge clk)
        disable iff (rst || !past_valid)
        count <= DEPTH_COUNT;
    endproperty

    a_count_range:
        assert property (p_count_range)
        else $error("SVA FAIL: Occupancy exceeds FIFO depth");


    // =============================================
    // 3. FULL FLAG
    // =============================================

    property p_full_correct;
        @(posedge clk)
        disable iff (rst || !past_valid)
        full == (count == DEPTH_COUNT);
    endproperty

    a_full_correct:
        assert property (p_full_correct)
        else $error("SVA FAIL: FULL flag incorrect");


    // =============================================
    // 4. EMPTY FLAG
    // =============================================

    property p_empty_correct;
        @(posedge clk)
        disable iff (rst || !past_valid)
        empty == (count == 0);
    endproperty

    a_empty_correct:
        assert property (p_empty_correct)
        else $error("SVA FAIL: EMPTY flag incorrect");


    // =============================================
    // 5. WRITE POINTER RANGE
    // =============================================

    property p_wr_ptr_valid;
        @(posedge clk)
        disable iff (rst || !past_valid)
        wr_ptr <= LAST_PTR;
    endproperty

    a_wr_ptr_valid:
        assert property (p_wr_ptr_valid)
        else $error("SVA FAIL: Write pointer out of range");


    // =============================================
    // 6. READ POINTER RANGE
    // =============================================

    property p_rd_ptr_valid;
        @(posedge clk)
        disable iff (rst || !past_valid)
        rd_ptr <= LAST_PTR;
    endproperty

    a_rd_ptr_valid:
        assert property (p_rd_ptr_valid)
        else $error("SVA FAIL: Read pointer out of range");


    // =============================================
    // 7. ACCEPTED WRITE POINTER UPDATE
    // =============================================

    property p_write_pointer_update;
        @(posedge clk)
        disable iff (rst || !past_valid)

        write_accept |=>

        wr_ptr == (
            ($past(wr_ptr) == LAST_PTR)
            ? '0
            : $past(wr_ptr) + 1'b1
        );

    endproperty

    a_write_pointer_update:
        assert property (p_write_pointer_update)
        else $error("SVA FAIL: Write pointer update incorrect");


    // =============================================
    // 8. ACCEPTED READ POINTER UPDATE
    // =============================================

    property p_read_pointer_update;
        @(posedge clk)
        disable iff (rst || !past_valid)

        read_accept |=>

        rd_ptr == (
            ($past(rd_ptr) == LAST_PTR)
            ? '0
            : $past(rd_ptr) + 1'b1
        );

    endproperty

    a_read_pointer_update:
        assert property (p_read_pointer_update)
        else $error("SVA FAIL: Read pointer update incorrect");


    // =============================================
    // 9. WRITE ONLY: COUNT INCREMENT
    // =============================================

    property p_write_count_update;
        @(posedge clk)
        disable iff (rst || !past_valid)

        (write_accept && !read_accept) |=>

        count == ($past(count) + 1'b1);

    endproperty

    a_write_count_update:
        assert property (p_write_count_update)
        else $error("SVA FAIL: Write count update incorrect");


    // =============================================
    // 10. READ ONLY: COUNT DECREMENT
    // =============================================

    property p_read_count_update;
        @(posedge clk)
        disable iff (rst || !past_valid)

        (read_accept && !write_accept) |=>

        count == ($past(count) - 1'b1);

    endproperty

    a_read_count_update:
        assert property (p_read_count_update)
        else $error("SVA FAIL: Read count update incorrect");


    // =============================================
    // 11. BOTH OR NEITHER: COUNT STABLE
    // =============================================

    property p_count_stable;
        @(posedge clk)
        disable iff (rst || !past_valid)

        (write_accept == read_accept) |=>

        count == $past(count);

    endproperty

    a_count_stable:
        assert property (p_count_stable)
        else $error("SVA FAIL: Unexpected count change");


    // =============================================
    // 12. REJECTED WRITE: POINTER STABLE
    // =============================================

    property p_rejected_write;
        @(posedge clk)
        disable iff (rst || !past_valid)

        (wr_en && full) |=>

        $stable(wr_ptr);

    endproperty

    a_rejected_write:
        assert property (p_rejected_write)
        else $error("SVA FAIL: Rejected write moved pointer");


    // =============================================
    // 13. REJECTED READ: POINTER STABLE
    // =============================================

    property p_rejected_read;
        @(posedge clk)
        disable iff (rst || !past_valid)

        (rd_en && empty) |=>

        $stable(rd_ptr);

    endproperty

    a_rejected_read:
        assert property (p_rejected_read)
        else $error("SVA FAIL: Rejected read moved pointer");


    // =============================================
    // INITIALIZATION MESSAGE
    // =============================================

    initial begin
        $display("");
        $display("====================================");
        $display(" FIFO SVA CHECKER INITIALIZED");
        $display(" 13 ASSERTION PROPERTIES ENABLED");
        $display("====================================");
    end

endmodule
