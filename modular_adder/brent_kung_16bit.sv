// Brent-Kung 16-bit parallel prefix adder
// Critical path: 4 up-sweep + 3 down-sweep = 7 prefix levels + XOR
// Half the cells of Kogge-Stone; lower fanout at the cost of one extra level
//
// Up-sweep builds complete prefixes at positions {1,3,7,15}.
// Down-sweep fills remaining positions using the up-sweep results.
module brent_kung_16bit (
    input  [15:0] A,
    input  [15:0] B,
    input         C_in,
    output [15:0] S,
    output        C_out
);
    // Combine operator: (g_hi, p_hi) o (g_lo, p_lo)
    //   G = g_hi | (p_hi & g_lo)
    //   P = p_hi & p_lo

    // -------------------------------------------------------
    // Pre-processing
    // -------------------------------------------------------
    wire [15:0] g0, p0;
    genvar i;
    generate
        for (i = 0; i < 16; i++) begin : pp
            assign g0[i] = A[i] & B[i];
            assign p0[i] = A[i] ^ B[i];
        end
    endgenerate

    // -------------------------------------------------------
    // Up-sweep stage 1  (stride 1 — black cells at odd i)
    //   gu1[i] = G[i:i-1],  P[i:i-1]   for i odd
    //   gu1[i] = g0[i],     p0[i]       for i even (pass-through)
    // -------------------------------------------------------
    wire [15:0] gu1, pu1;
    generate
        for (i = 0; i < 16; i++) begin : us1
            if (i[0] == 1'b1) begin  // odd
                assign gu1[i] = g0[i] | (p0[i] & g0[i-1]);
                assign pu1[i] = p0[i] & p0[i-1];
            end else begin           // even — pass through
                assign gu1[i] = g0[i];
                assign pu1[i] = p0[i];
            end
        end
    endgenerate

    // -------------------------------------------------------
    // Up-sweep stage 2  (stride 2 — black cells at {3,7,11,15})
    //   gu2[3]  = G[3:0],  gu2[7]  = G[7:4]
    //   gu2[11] = G[11:8], gu2[15] = G[15:12]
    // -------------------------------------------------------
    wire [15:0] gu2, pu2;
    generate
        for (i = 0; i < 16; i++) begin : us2
            if (i == 3 || i == 7 || i == 11 || i == 15) begin
                assign gu2[i] = gu1[i] | (pu1[i] & gu1[i-2]);
                assign pu2[i] = pu1[i] & pu1[i-2];
            end else begin
                assign gu2[i] = gu1[i];
                assign pu2[i] = pu1[i];
            end
        end
    endgenerate

    // -------------------------------------------------------
    // Up-sweep stage 3  (stride 4 — black cells at {7,15})
    //   gu3[7]  = G[7:0]
    //   gu3[15] = G[15:8]
    // -------------------------------------------------------
    wire [15:0] gu3, pu3;
    generate
        for (i = 0; i < 16; i++) begin : us3
            if (i == 7 || i == 15) begin
                assign gu3[i] = gu2[i] | (pu2[i] & gu2[i-4]);
                assign pu3[i] = pu2[i] & pu2[i-4];
            end else begin
                assign gu3[i] = gu2[i];
                assign pu3[i] = pu2[i];
            end
        end
    endgenerate

    // -------------------------------------------------------
    // Up-sweep stage 4  (stride 8 — single black cell at 15)
    //   gu4[15] = G[15:0]
    // -------------------------------------------------------
    wire [15:0] gu4, pu4;
    generate
        for (i = 0; i < 16; i++) begin : us4
            if (i == 15) begin
                assign gu4[i] = gu3[i] | (pu3[i] & gu3[i-8]);
                assign pu4[i] = pu3[i] & pu3[i-8];
            end else begin
                assign gu4[i] = gu3[i];
                assign pu4[i] = pu3[i];
            end
        end
    endgenerate
    // After up-sweep, complete prefixes G[i:0] are at: 1,3,7,15
    // Partial prefixes: gu4[5]=G[5:4], gu4[9]=G[9:8], gu4[11]=G[11:8], gu4[13]=G[13:12]

    // -------------------------------------------------------
    // Down-sweep stage 1  (stride 8 — gray cell at 11)
    //   gd1[11] = G[11:0]  =  G[11:8] o G[7:0]
    // -------------------------------------------------------
    wire [15:0] gd1, pd1;
    generate
        for (i = 0; i < 16; i++) begin : ds1
            if (i == 11) begin
                assign gd1[i] = gu4[i] | (pu4[i] & gu4[7]);
                assign pd1[i] = pu4[i] & pu4[7];
            end else begin
                assign gd1[i] = gu4[i];
                assign pd1[i] = pu4[i];
            end
        end
    endgenerate

    // -------------------------------------------------------
    // Down-sweep stage 2  (stride 4 — gray cells at {5,9,13})
    //   gd2[5]  = G[5:0]  = G[5:4]  o G[3:0]
    //   gd2[9]  = G[9:0]  = G[9:8]  o G[7:0]
    //   gd2[13] = G[13:0] = G[13:12] o G[11:0]
    // -------------------------------------------------------
    wire [15:0] gd2, pd2;
    generate
        for (i = 0; i < 16; i++) begin : ds2
            if (i == 5) begin
                assign gd2[i] = gd1[i] | (pd1[i] & gd1[3]);
                assign pd2[i] = pd1[i] & pd1[3];
            end else if (i == 9) begin
                assign gd2[i] = gd1[i] | (pd1[i] & gd1[7]);
                assign pd2[i] = pd1[i] & pd1[7];
            end else if (i == 13) begin
                assign gd2[i] = gd1[i] | (pd1[i] & gd1[11]);
                assign pd2[i] = pd1[i] & pd1[11];
            end else begin
                assign gd2[i] = gd1[i];
                assign pd2[i] = pd1[i];
            end
        end
    endgenerate

    // -------------------------------------------------------
    // Down-sweep stage 3  (stride 2 — gray cells at even i, {2,4,6,8,10,12,14})
    //   gd3[2]  = G[2:0]  = g0[2]  o G[1:0]
    //   gd3[4]  = G[4:0]  = g0[4]  o G[3:0]
    //   gd3[6]  = G[6:0]  = g0[6]  o G[5:0]
    //   gd3[8]  = G[8:0]  = g0[8]  o G[7:0]
    //   gd3[10] = G[10:0] = g0[10] o G[9:0]
    //   gd3[12] = G[12:0] = g0[12] o G[11:0]
    //   gd3[14] = G[14:0] = g0[14] o G[13:0]
    // Note: only individual g0/p0 is used for the hi operand (single-bit range)
    // -------------------------------------------------------
    wire [15:0] gd3, pd3;
    generate
        for (i = 0; i < 16; i++) begin : ds3
            if (i == 2) begin
                assign gd3[i] = g0[i] | (p0[i] & gd2[1]);
                assign pd3[i] = p0[i] & pd2[1];
            end else if (i == 4) begin
                assign gd3[i] = g0[i] | (p0[i] & gd2[3]);
                assign pd3[i] = p0[i] & pd2[3];
            end else if (i == 6) begin
                assign gd3[i] = g0[i] | (p0[i] & gd2[5]);
                assign pd3[i] = p0[i] & pd2[5];
            end else if (i == 8) begin
                assign gd3[i] = g0[i] | (p0[i] & gd2[7]);
                assign pd3[i] = p0[i] & pd2[7];
            end else if (i == 10) begin
                assign gd3[i] = g0[i] | (p0[i] & gd2[9]);
                assign pd3[i] = p0[i] & pd2[9];
            end else if (i == 12) begin
                assign gd3[i] = g0[i] | (p0[i] & gd2[11]);
                assign pd3[i] = p0[i] & pd2[11];
            end else if (i == 14) begin
                assign gd3[i] = g0[i] | (p0[i] & gd2[13]);
                assign pd3[i] = p0[i] & pd2[13];
            end else begin
                assign gd3[i] = gd2[i];
                assign pd3[i] = pd2[i];
            end
        end
    endgenerate

    // -------------------------------------------------------
    // Post-processing
    //   After all stages, gd3[i] = G[i:0] for i=1..15, g0[0] for i=0
    //   carry_in[i+1] = G[i:0] | (P[i:0] & C_in)
    //   S[i]          = p0[i]  ^ carry_in[i]
    // -------------------------------------------------------
    wire [16:0] c;
    assign c[0] = C_in;
    generate
        for (i = 0; i < 16; i++) begin : carry_out
            assign c[i+1] = gd3[i] | (pd3[i] & C_in);
        end
    endgenerate

    generate
        for (i = 0; i < 16; i++) begin : sum_bits
            assign S[i] = p0[i] ^ c[i];
        end
    endgenerate

    assign C_out = c[16];

endmodule
