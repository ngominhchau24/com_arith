module cla_16bit(
     input  [15:0] A
    ,input  [15:0] B
    ,input         C_in
    ,output [15:0] S
    ,output        C_out
);
    wire [3:0] gen;
    wire [3:0] propa;
    wire [3:0] c;

    assign c[0] = C_in;

    //  4 CLA blocks 
    cla_4bit u_cla4_0 (.in1(A[3:0]),   .in2(B[3:0]),   .c_in(c[0]), .sum(S[3:0]),   .o_generate(gen[0]), .o_propagate(propa[0]));
    cla_4bit u_cla4_1 (.in1(A[7:4]),   .in2(B[7:4]),   .c_in(c[1]), .sum(S[7:4]),   .o_generate(gen[1]), .o_propagate(propa[1]));
    cla_4bit u_cla4_2 (.in1(A[11:8]),  .in2(B[11:8]),  .c_in(c[2]), .sum(S[11:8]),  .o_generate(gen[2]), .o_propagate(propa[2]));
    cla_4bit u_cla4_3 (.in1(A[15:12]), .in2(B[15:12]), .c_in(c[3]), .sum(S[15:12]), .o_generate(gen[3]), .o_propagate(propa[3]));

    //  Group CLA: compute inter-block carries 
    assign c[1]  = gen[0] | (propa[0] & c[0]);
    assign c[2]  = gen[1] | (propa[1] & gen[0]) | (propa[1] & propa[0] & c[0]);
    assign c[3]  = gen[2] | (propa[2] & gen[1]) | (propa[2] & propa[1] & gen[0]) | (propa[2] & propa[1] & propa[0] & c[0]);
    assign C_out = gen[3] | (propa[3] & gen[2]) | (propa[3] & propa[2] & gen[1]) | (propa[3] & propa[2] & propa[1] & gen[0])
                          | (propa[3] & propa[2] & propa[1] & propa[0] & c[0]);

endmodule