// General Modular Adder — 16-bit (Fig. 7.15)
// Adder blocks replaced with Kogge-Stone parallel-prefix adders
//
// Computes:  result = (X + Y) mod M
// Assumes:   0 <= X, Y < M  (single-pass reduction — at most one subtraction)
//
// Architecture:
//   Left  path : KS adder  → sum_xy  = X + Y
//   Right path : CSA(X,Y,~M) then KS adder → sum_xym = X + Y - M
//   Mux        : select sum_xym if X+Y >= M (sign bit = 1), else sum_xy
module modular_adder_ks_16bit (
    input  [15:0] X,
    input  [15:0] Y,
    input  [15:0] M,
    output [15:0] result
);
    genvar i;

    // -------------------------------------------------------
    // Left path: X + Y
    // -------------------------------------------------------
    wire [15:0] sum_xy;
    wire        cout_xy;  // unused in mux; sum_xy[15:0] is valid for X,Y < M
    kogge_stone_16bit u_ks_left (
        .A    (X),
        .B    (Y),
        .C_in (1'b0),
        .S    (sum_xy),
        .C_out(cout_xy)
    );

    // -------------------------------------------------------
    // Right path: Carry-Save Adder  CSA(X, Y, ~M)
    //   csa_s[i] = X[i] ^ Y[i] ^ ~M[i]
    //   csa_c[i] = majority(X[i], Y[i], ~M[i])
    //
    // Property: csa_s + 2*csa_c  = X + Y + ~M  (no carry propagation)
    // -------------------------------------------------------
    wire [15:0] not_M   = ~M;
    wire [15:0] csa_s, csa_c;
    generate
        for (i = 0; i < 16; i++) begin : csa
            assign csa_s[i] = X[i]    ^ Y[i]    ^ not_M[i];
            assign csa_c[i] = (X[i] & Y[i]) | (X[i] & not_M[i]) | (Y[i] & not_M[i]);
        end
    endgenerate

    // -------------------------------------------------------
    // Right path: KS adder  (csa_s + 2*csa_c + 1) = X + Y - M
    //
    //   A     = csa_s[15:0]
    //   B     = {csa_c[14:0], 1'b0}   (lower 16 bits of 2*csa_c)
    //   C_in  = 1   (+1 for two's-complement negation: ~M+1 = -M)
    //
    //   17-bit result:
    //     {sign_bit, sum_xym} = X + Y + 2^16 - M
    //   sign_bit = cout_right | csa_c[15]
    //     => 1 when X+Y >= M  (select sum_xym)
    //     => 0 when X+Y <  M  (select sum_xy)
    // -------------------------------------------------------
    wire [15:0] sum_xym;
    wire        cout_right;
    kogge_stone_16bit u_ks_right (
        .A    (csa_s),
        .B    ({csa_c[14:0], 1'b0}),
        .C_in (1'b1),
        .S    (sum_xym),
        .C_out(cout_right)
    );

    // sign_bit == 1  →  X+Y >= M  →  result = X+Y-M = sum_xym
    // sign_bit == 0  →  X+Y <  M  →  result = X+Y   = sum_xy
    wire sign_bit = cout_right | csa_c[15];

    assign result = sign_bit ? sum_xym : sum_xy;

endmodule
