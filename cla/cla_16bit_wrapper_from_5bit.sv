module cla_16bit_5b(
     input  [15:0] A
    ,input  [15:0] B
    ,input         C_in
    ,output [15:0] S
    ,output        C_out
);
    wire [2:0] gen;    // only 3 blocks
    wire [2:0] propa;
    wire [3:0] c;      // c[0]=C_in, c[1]=C5, c[2]=C10, c[3]=C15

    assign c[0] = C_in;

    //  3 x 5-bit CLA blocks 
    cla_5bit u_cla5_0 (.in1(A[4:0]),   .in2(B[4:0]),   .c_in(c[0]), .sum(S[4:0]),   .o_generate(gen[0]), .o_propagate(propa[0]));
    cla_5bit u_cla5_1 (.in1(A[9:5]),   .in2(B[9:5]),   .c_in(c[1]), .sum(S[9:5]),   .o_generate(gen[1]), .o_propagate(propa[1]));
    cla_5bit u_cla5_2 (.in1(A[14:10]), .in2(B[14:10]), .c_in(c[2]), .sum(S[14:10]), .o_generate(gen[2]), .o_propagate(propa[2]));

    //  Group CLA: compute inter-block carries 
    assign c[1] = gen[0] | (propa[0] & c[0]);
    assign c[2] = gen[1] | (propa[1] & gen[0]) | (propa[1] & propa[0] & c[0]);
    assign c[3] = gen[2] | (propa[2] & gen[1]) | (propa[2] & propa[1] & gen[0])
                         | (propa[2] & propa[1] & propa[0] & c[0]);

    //  Bit 15: single Full Adder 
    assign S[15] = A[15] ^ B[15] ^ c[3];
    assign C_out = (A[15] & B[15]) | (A[15] & c[3]) | (B[15] & c[3]);

endmodule