`timescale 1ns / 1ps

module butterfly #(
    parameter WIDTH = 16,     // 16-bit Precision
    parameter SHIFT = 14      // 2^14 = 16384 scaling for Twiddles
)(
    input signed [WIDTH-1:0] in_r_a,
    input signed [WIDTH-1:0] in_i_a,
    input signed [WIDTH-1:0] in_r_b,
    input signed [WIDTH-1:0] in_i_b,
    input signed [WIDTH-1:0] w_r,
    input signed [WIDTH-1:0] w_i,
    
    output signed [WIDTH-1:0] out_r_a,
    output signed [WIDTH-1:0] out_i_a,
    output signed [WIDTH-1:0] out_r_b,
    output signed [WIDTH-1:0] out_i_b
);

    // Intermediate signals for Complex Multiplication (32-bit results)
    wire signed [2*WIDTH-1:0] mult_r_1, mult_r_2, mult_i_1, mult_i_2;
    wire signed [WIDTH-1:0] b_w_real, b_w_imag;

    // Perform Multiplications (16-bit * 16-bit = 32-bit)
    assign mult_r_1 = in_r_b * w_r;
    assign mult_r_2 = in_i_b * w_i;
    assign mult_i_1 = in_r_b * w_i;
    assign mult_i_2 = in_i_b * w_r;

    // Apply scaling: Divide by 16384 (Shift Right by 14)
    assign b_w_real = (mult_r_1 - mult_r_2) >>> SHIFT;
    assign b_w_imag = (mult_i_1 + mult_i_2) >>> SHIFT;

    // Butterfly Add/Sub
    assign out_r_a = in_r_a + b_w_real;
    assign out_i_a = in_i_a + b_w_imag;
    
    assign out_r_b = in_r_a - b_w_real;
    assign out_i_b = in_i_a - b_w_imag;

endmodule