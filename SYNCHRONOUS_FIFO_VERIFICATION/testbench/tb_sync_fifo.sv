
`timescale 1ns/1ps

module tb_sync_fifo;

    // =============================================
    // 1. PARAMETERS
    // =============================================

    parameter integer DATA_WIDTH  = 8;
    parameter integer FIFO_DEPTH  = 16;
    parameter integer ADDR_WIDTH  = 4;
    parameter integer COUNT_WIDTH = 5;

    // =============================================
    // 2. SIGNAL DECLARATIONS
    // =============================================

    logic clk;
    logic rst;

    logic wr_en;
    logic rd_en;

    logic [DATA_WIDTH-1:0] data_in;
    wire  [DATA_WIDTH-1:0] data_out;

    wire full;
    wire empty;

    // =============================================
    // 3. REFERENCE MODEL
    // =============================================

    logic [DATA_WIDTH-1:0] model_mem [0:FIFO_DEPTH-1];

    integer model_wr_ptr;
    integer model_rd_ptr;
    integer model_count;

    integer errors;
    integer tests;

    logic [DATA_WIDTH-1:0] expected_data;

    logic write_accepted;
    logic read_accepted;

    // Deterministic pseudo-random generator
    logic [31:0] lfsr;

    // =============================================
    // 4. CLOCK GENERATION
    // =============================================

    initial clk = 0;

    always #5 clk = ~clk;

    // =============================================
    // 5. DUT INSTANTIATION
    // =============================================

    sync_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .FIFO_DEPTH(FIFO_DEPTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .COUNT_WIDTH(COUNT_WIDTH)
    ) dut (
        .clk(clk),
        .rst(rst),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .data_in(data_in),
        .data_out(data_out),
        .full(full),
        .empty(empty)
    );

    // =============================================
    // 6. SVA INSTANTIATION
    // =============================================

    fifo_sva #(
        .FIFO_DEPTH(FIFO_DEPTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .COUNT_WIDTH(COUNT_WIDTH)
    ) sva_checker (
        .clk(clk),
        .rst(rst),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .full(full),
        .empty(empty),
        .wr_ptr(dut.wr_ptr),
        .rd_ptr(dut.rd_ptr),
        .count(dut.count)
    );

    // =============================================
    // 7. FUNCTIONAL COVERAGE
    // =============================================

    fifo_coverage #(
        .FIFO_DEPTH(FIFO_DEPTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) coverage_checker (
        .clk(clk),
        .rst(rst),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .full(full),
        .empty(empty),
        .wr_ptr(dut.wr_ptr),
        .rd_ptr(dut.rd_ptr)
    );

    // =============================================
    // 8. RESET REFERENCE MODEL
    // =============================================

    task automatic reset_model;

        begin
            model_wr_ptr = 0;
            model_rd_ptr = 0;
            model_count  = 0;

            expected_data = '0;

            for (integer j = 0; j < FIFO_DEPTH; j++)
                model_mem[j] = '0;
        end

    endtask

    // =============================================
    // 9. CHECK FIFO STATUS
    // =============================================

    task automatic check_status;

        begin

            if (full !== (model_count == FIFO_DEPTH)) begin

                $display(
                    "ERROR: FULL mismatch. Expected=%b Actual=%b",
                    (model_count == FIFO_DEPTH), full
                );

                errors = errors + 1;

            end

            if (empty !== (model_count == 0)) begin

                $display(
                    "ERROR: EMPTY mismatch. Expected=%b Actual=%b",
                    (model_count == 0), empty
                );

                errors = errors + 1;

            end

            if (model_count < 0 ||
                model_count > FIFO_DEPTH) begin

                $display("ERROR: Reference model count out of range");

                errors = errors + 1;

            end

        end

    endtask

    // =============================================
    // 10. TRANSACTION TASK
    // =============================================

    task automatic transact(
        input logic write_request,
        input logic read_request,
        input logic [DATA_WIDTH-1:0] write_data
    );

        begin

            // Drive inputs away from active clock edge.
            @(negedge clk);

            wr_en   = write_request;
            rd_en   = read_request;
            data_in = write_data;

            // Determine accepted operations before
            // the DUT samples them.

            write_accepted = write_request && !full;
            read_accepted  = read_request && !empty;

            // Capture expected read data.
            if (read_accepted)
                expected_data = model_mem[model_rd_ptr];

            // Execute DUT transaction.
            @(posedge clk);

            // Allow nonblocking assignments to settle.
            #1;

            // -------------------------------------
            // CHECK READ DATA
            // -------------------------------------

            if (read_accepted) begin

                if (data_out !== expected_data) begin

                    $display(
                        "DATA ERROR: Expected=%02h Actual=%02h",
                        expected_data,
                        data_out
                    );

                    errors = errors + 1;

                end

            end

            // -------------------------------------
            // UPDATE REFERENCE WRITE POINTER
            // -------------------------------------

            if (write_accepted) begin

                model_mem[model_wr_ptr] = write_data;

                if (model_wr_ptr == FIFO_DEPTH-1)
                    model_wr_ptr = 0;
                else
                    model_wr_ptr = model_wr_ptr + 1;

            end

            // -------------------------------------
            // UPDATE REFERENCE READ POINTER
            // -------------------------------------

            if (read_accepted) begin

                if (model_rd_ptr == FIFO_DEPTH-1)
                    model_rd_ptr = 0;
                else
                    model_rd_ptr = model_rd_ptr + 1;

            end

            // -------------------------------------
            // UPDATE REFERENCE OCCUPANCY
            // -------------------------------------

            case ({write_accepted, read_accepted})

                2'b10:
                    model_count = model_count + 1;

                2'b01:
                    model_count = model_count - 1;

                default:
                    model_count = model_count;

            endcase

            tests = tests + 1;

            // Check DUT status against reference model.
            check_status();

        end

    endtask

    // =============================================
    // 11. MAIN TEST SEQUENCE
    // =============================================

    initial begin
$dumpfile("simulation/fifo.vcd");
$dumpvars(0, tb_sync_fifo);
        // Initial values.
        clk     = 0;
        rst     = 1;
        wr_en   = 0;
        rd_en   = 0;
        data_in = 0;

        errors = 0;
        tests  = 0;

        lfsr = 32'hACE1_1234;

        reset_model();

        $display("");
        $display("======================================");
        $display(" SYNCHRONOUS FIFO VERIFICATION START");
        $display("======================================");

        // -----------------------------------------
        // TEST 1: RESET
        // -----------------------------------------

        $display("\nTEST 1: RESET");

        repeat (3) @(negedge clk);

        rst = 0;

        @(posedge clk);
        #1;

        check_status();

        if (dut.wr_ptr !== 0 ||
            dut.rd_ptr !== 0 ||
            dut.count !== 0) begin

            $display("RESET ERROR: Internal state incorrect");

            errors = errors + 1;

        end

        $display("RESET TEST COMPLETED");

        // -----------------------------------------
        // TEST 2: SINGLE WRITE AND READ
        // -----------------------------------------

        $display("\nTEST 2: SINGLE WRITE AND READ");

        transact(1, 0, 8'hA5);
        transact(0, 1, 8'h00);

        // -----------------------------------------
        // TEST 3: MULTIPLE WRITES
        // -----------------------------------------

        $display("\nTEST 3: MULTIPLE WRITES");

        for (integer i = 0; i < 8; i++)
            transact(1, 0, 8'h10 + i);

        // -----------------------------------------
        // TEST 4: FIFO FULL
        // -----------------------------------------

        $display("\nTEST 4: FIFO FULL");

        while (model_count < FIFO_DEPTH)
            transact(1, 0, 8'h55);

        if (!full) begin
            $display("ERROR: FIFO did not become full");
            errors = errors + 1;
        end
        else begin
            $display("FIFO FULL condition detected");
        end

        // Attempt overflow.
        transact(1, 0, 8'hFF);

        // -----------------------------------------
        // TEST 5: FIFO READ AND EMPTY
        // -----------------------------------------

        $display("\nTEST 5: FIFO READ AND EMPTY");

        while (model_count > 0)
            transact(0, 1, 8'h00);

        if (!empty) begin
            $display("ERROR: FIFO did not become empty");
            errors = errors + 1;
        end
        else begin
            $display("FIFO EMPTY condition detected");
        end

        // Attempt underflow.
        transact(0, 1, 8'h00);

        // -----------------------------------------
        // TEST 6: POINTER WRAPAROUND
        // -----------------------------------------

        $display("\nTEST 6: POINTER WRAPAROUND");

        for (integer i = 0; i < FIFO_DEPTH * 3; i++) begin

            transact(1, 0, 8'h30 + i);

            if (model_count == FIFO_DEPTH)
                transact(0, 1, 8'h00);

        end

        while (model_count > 0)
            transact(0, 1, 8'h00);

        // -----------------------------------------
        // TEST 7: SIMULTANEOUS READ AND WRITE
        // -----------------------------------------

        $display("\nTEST 7: SIMULTANEOUS READ AND WRITE");

        transact(1, 0, 8'h11);
        transact(1, 0, 8'h22);

        transact(1, 1, 8'h33);
        transact(1, 1, 8'h44);

        transact(0, 1, 8'h00);
        transact(0, 1, 8'h00);

        // -----------------------------------------
        // TEST 8: SIMULTANEOUS REQUEST AT EMPTY
        // -----------------------------------------

        $display("\nTEST 8: SIMULTANEOUS REQUEST AT EMPTY");

        transact(1, 1, 8'hAA);

        // Under current FIFO policy, only write
        // is accepted when the FIFO is empty.

        transact(0, 1, 8'h00);

        // -----------------------------------------
        // TEST 9: SIMULTANEOUS REQUEST AT FULL
        // -----------------------------------------

        $display("\nTEST 9: SIMULTANEOUS REQUEST AT FULL");

        while (model_count < FIFO_DEPTH)
            transact(1, 0, 8'h66);

        transact(1, 1, 8'h77);

        // Under current FIFO policy, only read
        // is accepted when the FIFO is full.

        while (model_count > 0)
            transact(0, 1, 8'h00);

        // -----------------------------------------
        // TEST 10: RANDOMIZED TRAFFIC
        // -----------------------------------------

        $display("\nTEST 10: RANDOMIZED TRAFFIC");

        for (integer i = 0; i < 500; i++) begin

            // Deterministic pseudo-random generator.
            lfsr = {
                lfsr[30:0],
                lfsr[31] ^ lfsr[21] ^
                lfsr[1] ^ lfsr[0]
            };

            transact(
                lfsr[8],
                lfsr[9],
                lfsr[23:16]
            );

        end

        // -----------------------------------------
        // TEST 11: FINAL FIFO DRAIN
        // -----------------------------------------

        $display("\nTEST 11: FINAL FIFO DRAIN");

        while (model_count > 0)
            transact(0, 1, 8'h00);

        check_status();

        // -----------------------------------------
        // FINAL REPORT
        // -----------------------------------------

        // Stop applying requests.
        @(negedge clk);

        wr_en = 0;
        rd_en = 0;

        $display("");
        $display("======================================");
        $display("           FINAL REPORT");
        $display("======================================");

        $display("Transactions checked: %0d", tests);
        $display("Errors detected     : %0d", errors);

        $display("");

        if (errors == 0) begin

            $display("ALL FIFO TESTS PASSED SUCCESSFULLY");

        end
        else begin

            $display("FIFO VERIFICATION FAILED");

        end

        $display("======================================");

        #10;

        $finish;

    end

endmodule
