// Kogge-Stone 16-bit parallel prefix adder
// Critical path: 4 prefix levels + XOR (O(log2 N) depth)
// All N-1 intermediate prefixes computed simultaneously (high fanout)
module kogge_stone_16bit (
    input  [15:0] A,
    input  [15:0] B,
    input         C_in,
    output [15:0] S,
    output        C_out
);
    genvar i;

    // -------------------------------------------------------
    // Pre-processing: per-bit generate & propagate
    // -------------------------------------------------------
    wire [15:0] g0, p0;
    generate
        for (i = 0; i < 16; i++) begin : pp
            assign g0[i] = A[i] & B[i];
            assign p0[i] = A[i] ^ B[i];
        end
    endgenerate

    // -------------------------------------------------------
    // Level 1: stride 1
    //   g1[i] = G[i:i-1], p1[i] = P[i:i-1]  (i>=1)
    //   g1[0] = G[0:0],   p1[0] = P[0:0]
    // -------------------------------------------------------
    wire [15:0] g1, p1;
    assign g1[0] = g0[0];
    assign p1[0] = p0[0];
    generate
        for (i = 1; i < 16; i++) begin : l1
            assign g1[i] = g0[i] | (p0[i] & g0[i-1]);
            assign p1[i] = p0[i] & p0[i-1];
        end
    endgenerate

    // -------------------------------------------------------
    // Level 2: stride 2
    //   g2[i] = G[i:i-3]  (i>=2)
    // -------------------------------------------------------
    wire [15:0] g2, p2;
    assign g2[0] = g1[0]; assign p2[0] = p1[0];
    assign g2[1] = g1[1]; assign p2[1] = p1[1];
    generate
        for (i = 2; i < 16; i++) begin : l2
            assign g2[i] = g1[i] | (p1[i] & g1[i-2]);
            assign p2[i] = p1[i] & p1[i-2];
        end
    endgenerate

    // -------------------------------------------------------
    // Level 3: stride 4
    //   g3[i] = G[i:i-7]  (i>=4)
    // -------------------------------------------------------
    wire [15:0] g3, p3;
    generate
        for (i = 0; i < 4; i++) begin : l3_pass
            assign g3[i] = g2[i];
            assign p3[i] = p2[i];
        end
        for (i = 4; i < 16; i++) begin : l3
            assign g3[i] = g2[i] | (p2[i] & g2[i-4]);
            assign p3[i] = p2[i] & p2[i-4];
        end
    endgenerate

    // -------------------------------------------------------
    // Level 4: stride 8
    //   g4[i] = G[i:0]  for all i (complete prefix)
    // -------------------------------------------------------
    wire [15:0] g4, p4;
    generate
        for (i = 0; i < 8; i++) begin : l4_pass
            assign g4[i] = g3[i];
            assign p4[i] = p3[i];
        end
        for (i = 8; i < 16; i++) begin : l4
            assign g4[i] = g3[i] | (p3[i] & g3[i-8]);
            assign p4[i] = p3[i] & p3[i-8];
        end
    endgenerate

    // -------------------------------------------------------
    // Post-processing
    //   carry_in[i+1] = G[i:0] | (P[i:0] & C_in)
    //   S[i]          = p0[i] ^ carry_in[i]
    // -------------------------------------------------------
    wire [16:0] c;
    assign c[0] = C_in;
    generate
        for (i = 0; i < 16; i++) begin : carry_out
            assign c[i+1] = g4[i] | (p4[i] & C_in);
        end
    endgenerate

    generate
        for (i = 0; i < 16; i++) begin : sum_bits
            assign S[i] = p0[i] ^ c[i];
        end
    endgenerate

    assign C_out = c[16];

endmodule
