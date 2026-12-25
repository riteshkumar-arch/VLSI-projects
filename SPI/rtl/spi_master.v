
`timescale 1ns/1ps

module spi_master #(
    parameter CLK_DIV = 4
)(
    input wire clk,
    input wire rst,
    input wire start,
    input wire [7:0] data_in,
    input wire miso,

    output reg mosi,
    output reg sclk,
    output reg ss,
    output reg busy,
    output reg done,
    output reg [7:0] data_out
);

    localparam IDLE = 1'b0;
    localparam TRANSFER = 1'b1;

    reg state;
    reg [7:0] tx_shift;
    reg [7:0] rx_shift;
    reg [3:0] bit_count;
    reg [15:0] clk_count;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= IDLE;
            tx_shift <= 0;
            rx_shift <= 0;
            bit_count <= 0;
            clk_count <= 0;
            mosi <= 0;
            sclk <= 0;
            ss <= 1;
            busy <= 0;
            done <= 0;
            data_out <= 0;
        end
        else begin
            done <= 0;

            case (state)

                IDLE: begin
                    sclk <= 0;
                    ss <= 1;
                    busy <= 0;
                    clk_count <= 0;

                    if (start) begin
                        tx_shift <= data_in;
                        rx_shift <= 0;
                        mosi <= data_in[7];
                        bit_count <= 0;
                        ss <= 0;
                        busy <= 1;
                        state <= TRANSFER;
                    end
                end

                TRANSFER: begin
                    if (clk_count == CLK_DIV-1) begin
                        clk_count <= 0;

                        if (sclk == 0) begin
                            // Rising edge: sample MISO
                            sclk <= 1;
                            rx_shift <= {rx_shift[6:0], miso};

                            if (bit_count == 7)
                                data_out <= {rx_shift[6:0], miso};
                        end

                        else begin
                            // Falling edge
                            sclk <= 0;

                            if (bit_count == 7) begin
                                ss <= 1;
                                busy <= 0;
                                done <= 1;
                                state <= IDLE;
                            end

                            else begin
                                bit_count <= bit_count + 1'b1;
                                tx_shift <= {tx_shift[6:0], 1'b0};
                                mosi <= tx_shift[6];
                            end
                        end
                    end

                    else begin
                        clk_count <= clk_count + 1'b1;
                    end
                end

                default: state <= IDLE;

            endcase
        end
    end

endmodule
