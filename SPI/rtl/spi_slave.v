
`timescale 1ns/1ps

module spi_slave (
    input wire rst,
    input wire sclk,
    input wire ss,
    input wire mosi,
    input wire [7:0] data_in,

    output wire miso,
    output reg [7:0] data_out,
    output reg done
);

    reg [7:0] rx_shift;
    reg [3:0] bit_count;

    // Transmit MSB first.
    assign miso = (ss == 1'b0) ?
                  data_in[7-bit_count] : 1'bz;

    // Receive MOSI on rising edge of SCLK.
    always @(posedge sclk or posedge rst or posedge ss) begin

        if (rst) begin
            rx_shift <= 8'b0;
            bit_count <= 0;
            data_out <= 8'b0;
            done <= 0;
        end

        else if (ss) begin
            rx_shift <= 8'b0;
            bit_count <= 0;
            done <= 0;
        end

        else begin
            done <= 0;

            rx_shift <= {rx_shift[6:0], mosi};

            if (bit_count == 7) begin
                data_out <= {rx_shift[6:0], mosi};
                done <= 1'b1;
            end

            if (bit_count < 8)
                bit_count <= bit_count + 1'b1;
        end

    end

endmodule
