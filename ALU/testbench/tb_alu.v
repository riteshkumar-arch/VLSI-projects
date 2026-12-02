
`timescale 1ns/1ps

module tb_alu;

reg [7:0] A, B;
reg [2:0] opcode;
wire [7:0] result;

alu uut (
    .A(A),
    .B(B),
    .opcode(opcode),
    .result(result)
);

initial begin

    $dumpfile("ALU/simulation/alu.vcd");
    $dumpvars(0, tb_alu);

    A = 8'd10;
    B = 8'd5;

    opcode = 3'b000; #10;
    $display("ADD: A=%d B=%d Result=%d", A, B, result);

    opcode = 3'b001; #10;
    $display("SUB: A=%d B=%d Result=%d", A, B, result);

    opcode = 3'b010; #10;
    $display("AND: Result=%d", result);

    opcode = 3'b011; #10;
    $display("OR: Result=%d", result);

    opcode = 3'b100; #10;
    $display("XOR: Result=%d", result);

    opcode = 3'b101; #10;
    $display("NOT: Result=%d", result);

    opcode = 3'b110; #10;
    $display("LEFT SHIFT: Result=%d", result);

    opcode = 3'b111; #10;
    $display("RIGHT SHIFT: Result=%d", result);

    $finish;

end

endmodule
