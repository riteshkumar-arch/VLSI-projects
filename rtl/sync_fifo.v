
`timescale 1ns/1ps

module sync_fifo #(
    parameter DATA_WIDTH  = 8,
    parameter FIFO_DEPTH  = 16,
    parameter ADDR_WIDTH  = 4,
    parameter COUNT_WIDTH = 5
)(
    input wire clk,
    input wire rst,

    input wire wr_en,
    input wire rd_en,

    input wire [DATA_WIDTH-1:0] data_in,

    output reg [DATA_WIDTH-1:0] data_out,

    output wire full,
    output wire empty
);

    // =============================================
    // LOCAL PARAMETERS
    // =============================================

    localparam [ADDR_WIDTH-1:0] LAST_PTR =
        ADDR_WIDTH'(FIFO_DEPTH - 1);

    localparam [COUNT_WIDTH-1:0] DEPTH_COUNT =
        COUNT_WIDTH'(FIFO_DEPTH);

    // =============================================
    // FIFO STORAGE
    // =============================================

    reg [DATA_WIDTH-1:0] mem [0:FIFO_DEPTH-1];

    // =============================================
    // POINTERS
    // =============================================

    reg [ADDR_WIDTH-1:0] wr_ptr;
    reg [ADDR_WIDTH-1:0] rd_ptr;

    // =============================================
    // OCCUPANCY COUNTER
    // =============================================

    reg [COUNT_WIDTH-1:0] count;

    // =============================================
    // OPERATION ACCEPTANCE
    // =============================================

    wire write_accept = wr_en && !full;
    wire read_accept  = rd_en && !empty;

    // =============================================
    // FIFO STATUS
    // =============================================

    assign full  = (count == DEPTH_COUNT);
    assign empty = (count == 0);

    // =============================================
    // FIFO OPERATION
    // =============================================

    always @(posedge clk) begin

        if (rst) begin

            wr_ptr   <= 0;
            rd_ptr   <= 0;
            count    <= 0;
            data_out <= 0;

        end

        else begin

            // WRITE OPERATION
            if (write_accept) begin

                mem[wr_ptr] <= data_in;

                if (wr_ptr == LAST_PTR)
                    wr_ptr <= 0;
                else
                    wr_ptr <= wr_ptr + 1'b1;

            end

            // READ OPERATION
            if (read_accept) begin

                data_out <= mem[rd_ptr];

                if (rd_ptr == LAST_PTR)
                    rd_ptr <= 0;
                else
                    rd_ptr <= rd_ptr + 1'b1;

            end

            // OCCUPANCY COUNTER
            case ({write_accept, read_accept})

                2'b10:
                    count <= count + 1'b1;

                2'b01:
                    count <= count - 1'b1;

                default:
                    count <= count;

            endcase

        end

    end

    // =============================================
    // PARAMETER VALIDATION
    // =============================================

    initial begin

        if (FIFO_DEPTH < 2)
            $error("FIFO_DEPTH must be at least 2");

        if ((2 ** ADDR_WIDTH) < FIFO_DEPTH)
            $error("ADDR_WIDTH is insufficient");

        if ((2 ** COUNT_WIDTH) <= FIFO_DEPTH)
            $error("COUNT_WIDTH is insufficient");

    end

endmodule
