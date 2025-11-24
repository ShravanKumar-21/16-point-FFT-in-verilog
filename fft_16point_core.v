`timescale 1ns / 1ps

module fft_16point_core #(
    parameter WIDTH = 16
)(
    input clk,
    input rst,
    input start,
    // Flattened inputs: 16 points * 16 bits = 256 bits total bus
    input signed [16*WIDTH-1:0] flat_in_r,
    input signed [16*WIDTH-1:0] flat_in_i,
    
    output reg done,
    output reg signed [16*WIDTH-1:0] flat_out_r,
    output reg signed [16*WIDTH-1:0] flat_out_i
);

    reg signed [WIDTH-1:0] st0_r [0:15];
    reg signed [WIDTH-1:0] st0_i [0:15];
    
    integer k;
    always @(*) begin
        for (k=0; k<16; k=k+1) begin
            st0_r[k] = flat_in_r[(k*WIDTH) +: WIDTH];
            st0_i[k] = flat_in_i[(k*WIDTH) +: WIDTH];
        end
    end

    // ==================================================================
    // 16-BIT TWIDDLE FACTORS (Scaled by 16384, 2^14)
    // ==================================================================
    // These constants replace the old 4-bit values.
    // W^0 = 1              -> (16384, 0)
    // W^1 (22.5 deg)       -> (15137, -6270)
    // W^2 (45 deg)         -> (11585, -11585)
    // W^3 (67.5 deg)       -> (6270, -15137)
    // W^4 (90 deg)         -> (0, -16384)
    // W^5 (112.5 deg)      -> (-6270, -15137)
    // W^6 (135 deg)        -> (-11585, -11585)
    // W^7 (157.5 deg)      -> (-15137, -6270)
    
    localparam signed [WIDTH-1:0] WR0 = 16384,  WI0 = 0;
    localparam signed [WIDTH-1:0] WR1 = 15137,  WI1 = -6270;
    localparam signed [WIDTH-1:0] WR2 = 11585,  WI2 = -11585;
    localparam signed [WIDTH-1:0] WR3 = 6270,   WI3 = -15137;
    localparam signed [WIDTH-1:0] WR4 = 0,      WI4 = -16384;
    localparam signed [WIDTH-1:0] WR5 = -6270,  WI5 = -15137;
    localparam signed [WIDTH-1:0] WR6 = -11585, WI6 = -11585;
    localparam signed [WIDTH-1:0] WR7 = -15137, WI7 = -6270;

    wire signed [WIDTH-1:0] st1_r[0:15], st1_i[0:15];
    wire signed [WIDTH-1:0] st2_r[0:15], st2_i[0:15];
    wire signed [WIDTH-1:0] st3_r[0:15], st3_i[0:15];
    wire signed [WIDTH-1:0] st4_r[0:15], st4_i[0:15];

    // ==========================================
    // STAGE 1: 8 Butterflies (Gap 1)
    // ==========================================
    genvar i;
    generate
        for(i=0; i<16; i=i+2) begin : stage1
            butterfly #(.WIDTH(WIDTH)) bf1 (
                .in_r_a(st0_r[i]), .in_i_a(st0_i[i]),
                .in_r_b(st0_r[i+1]), .in_i_b(st0_i[i+1]),
                .w_r(WR0), .w_i(WI0),
                .out_r_a(st1_r[i]), .out_i_a(st1_i[i]),
                .out_r_b(st1_r[i+1]), .out_i_b(st1_i[i+1])
            );
        end
    endgenerate

    // ==========================================
    // STAGE 2: 8 Butterflies (Gap 2)
    // ==========================================
    butterfly #(.WIDTH(WIDTH)) s2_0 (.in_r_a(st1_r[0]), .in_i_a(st1_i[0]), .in_r_b(st1_r[2]), .in_i_b(st1_i[2]), .w_r(WR0), .w_i(WI0), .out_r_a(st2_r[0]), .out_i_a(st2_i[0]), .out_r_b(st2_r[2]), .out_i_b(st2_i[2]));
    butterfly #(.WIDTH(WIDTH)) s2_1 (.in_r_a(st1_r[1]), .in_i_a(st1_i[1]), .in_r_b(st1_r[3]), .in_i_b(st1_i[3]), .w_r(WR4), .w_i(WI4), .out_r_a(st2_r[1]), .out_i_a(st2_i[1]), .out_r_b(st2_r[3]), .out_i_b(st2_i[3]));
    butterfly #(.WIDTH(WIDTH)) s2_2 (.in_r_a(st1_r[4]), .in_i_a(st1_i[4]), .in_r_b(st1_r[6]), .in_i_b(st1_i[6]), .w_r(WR0), .w_i(WI0), .out_r_a(st2_r[4]), .out_i_a(st2_i[4]), .out_r_b(st2_r[6]), .out_i_b(st2_i[6]));
    butterfly #(.WIDTH(WIDTH)) s2_3 (.in_r_a(st1_r[5]), .in_i_a(st1_i[5]), .in_r_b(st1_r[7]), .in_i_b(st1_i[7]), .w_r(WR4), .w_i(WI4), .out_r_a(st2_r[5]), .out_i_a(st2_i[5]), .out_r_b(st2_r[7]), .out_i_b(st2_i[7]));
    butterfly #(.WIDTH(WIDTH)) s2_4 (.in_r_a(st1_r[8]), .in_i_a(st1_i[8]), .in_r_b(st1_r[10]), .in_i_b(st1_i[10]), .w_r(WR0), .w_i(WI0), .out_r_a(st2_r[8]), .out_i_a(st2_i[8]), .out_r_b(st2_r[10]), .out_i_b(st2_i[10]));
    butterfly #(.WIDTH(WIDTH)) s2_5 (.in_r_a(st1_r[9]), .in_i_a(st1_i[9]), .in_r_b(st1_r[11]), .in_i_b(st1_i[11]), .w_r(WR4), .w_i(WI4), .out_r_a(st2_r[9]), .out_i_a(st2_i[9]), .out_r_b(st2_r[11]), .out_i_b(st2_i[11]));
    butterfly #(.WIDTH(WIDTH)) s2_6 (.in_r_a(st1_r[12]), .in_i_a(st1_i[12]), .in_r_b(st1_r[14]), .in_i_b(st1_i[14]), .w_r(WR0), .w_i(WI0), .out_r_a(st2_r[12]), .out_i_a(st2_i[12]), .out_r_b(st2_r[14]), .out_i_b(st2_i[14]));
    butterfly #(.WIDTH(WIDTH)) s2_7 (.in_r_a(st1_r[13]), .in_i_a(st1_i[13]), .in_r_b(st1_r[15]), .in_i_b(st1_i[15]), .w_r(WR4), .w_i(WI4), .out_r_a(st2_r[13]), .out_i_a(st2_i[13]), .out_r_b(st2_r[15]), .out_i_b(st2_i[15]));

    // ==========================================
    // STAGE 3: Gap 4
    // ==========================================
    generate
        for(i=0; i<4; i=i+1) begin: stage3_loop
            butterfly #(.WIDTH(WIDTH)) bf3_a (
                .in_r_a(st2_r[i]), .in_i_a(st2_i[i]), .in_r_b(st2_r[i+4]), .in_i_b(st2_i[i+4]),
                .w_r(i==0?WR0 : i==1?WR2 : i==2?WR4 : WR6),
                .w_i(i==0?WI0 : i==1?WI2 : i==2?WI4 : WI6),
                .out_r_a(st3_r[i]), .out_i_a(st3_i[i]), .out_r_b(st3_r[i+4]), .out_i_b(st3_i[i+4])
            );
            butterfly #(.WIDTH(WIDTH)) bf3_b (
                .in_r_a(st2_r[i+8]), .in_i_a(st2_i[i+8]), .in_r_b(st2_r[i+12]), .in_i_b(st2_i[i+12]),
                .w_r(i==0?WR0 : i==1?WR2 : i==2?WR4 : WR6),
                .w_i(i==0?WI0 : i==1?WI2 : i==2?WI4 : WI6),
                .out_r_a(st3_r[i+8]), .out_i_a(st3_i[i+8]), .out_r_b(st3_r[i+12]), .out_i_b(st3_i[i+12])
            );
        end
    endgenerate

    // ==========================================
    // STAGE 4: Gap 8
    // ==========================================
    butterfly #(.WIDTH(WIDTH)) s4_0 (.in_r_a(st3_r[0]), .in_i_a(st3_i[0]), .in_r_b(st3_r[8]), .in_i_b(st3_i[8]), .w_r(WR0), .w_i(WI0), .out_r_a(st4_r[0]), .out_i_a(st4_i[0]), .out_r_b(st4_r[8]), .out_i_b(st4_i[8]));
    butterfly #(.WIDTH(WIDTH)) s4_1 (.in_r_a(st3_r[1]), .in_i_a(st3_i[1]), .in_r_b(st3_r[9]), .in_i_b(st3_i[9]), .w_r(WR1), .w_i(WI1), .out_r_a(st4_r[1]), .out_i_a(st4_i[1]), .out_r_b(st4_r[9]), .out_i_b(st4_i[9]));
    butterfly #(.WIDTH(WIDTH)) s4_2 (.in_r_a(st3_r[2]), .in_i_a(st3_i[2]), .in_r_b(st3_r[10]), .in_i_b(st3_i[10]), .w_r(WR2), .w_i(WI2), .out_r_a(st4_r[2]), .out_i_a(st4_i[2]), .out_r_b(st4_r[10]), .out_i_b(st4_i[10]));
    butterfly #(.WIDTH(WIDTH)) s4_3 (.in_r_a(st3_r[3]), .in_i_a(st3_i[3]), .in_r_b(st3_r[11]), .in_i_b(st3_i[11]), .w_r(WR3), .w_i(WI3), .out_r_a(st4_r[3]), .out_i_a(st4_i[3]), .out_r_b(st4_r[11]), .out_i_b(st4_i[11]));
    butterfly #(.WIDTH(WIDTH)) s4_4 (.in_r_a(st3_r[4]), .in_i_a(st3_i[4]), .in_r_b(st3_r[12]), .in_i_b(st3_i[12]), .w_r(WR4), .w_i(WI4), .out_r_a(st4_r[4]), .out_i_a(st4_i[4]), .out_r_b(st4_r[12]), .out_i_b(st4_i[12]));
    butterfly #(.WIDTH(WIDTH)) s4_5 (.in_r_a(st3_r[5]), .in_i_a(st3_i[5]), .in_r_b(st3_r[13]), .in_i_b(st3_i[13]), .w_r(WR5), .w_i(WI5), .out_r_a(st4_r[5]), .out_i_a(st4_i[5]), .out_r_b(st4_r[13]), .out_i_b(st4_i[13]));
    butterfly #(.WIDTH(WIDTH)) s4_6 (.in_r_a(st3_r[6]), .in_i_a(st3_i[6]), .in_r_b(st3_r[14]), .in_i_b(st3_i[14]), .w_r(WR6), .w_i(WI6), .out_r_a(st4_r[6]), .out_i_a(st4_i[6]), .out_r_b(st4_r[14]), .out_i_b(st4_i[14]));
    butterfly #(.WIDTH(WIDTH)) s4_7 (.in_r_a(st3_r[7]), .in_i_a(st3_i[7]), .in_r_b(st3_r[15]), .in_i_b(st3_i[15]), .w_r(WR7), .w_i(WI7), .out_r_a(st4_r[7]), .out_i_a(st4_i[7]), .out_r_b(st4_r[15]), .out_i_b(st4_i[15]));


    always @(posedge clk) begin
        if(start) begin
            done <= 0;
        end else begin
            done <= 1; 
            for(k=0; k<16; k=k+1) begin
                flat_out_r[(k*WIDTH) +: WIDTH] <= st4_r[k];
                flat_out_i[(k*WIDTH) +: WIDTH] <= st4_i[k];
            end
        end
    end

endmodule