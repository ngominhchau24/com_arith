module cla_5bit(
     input  [4:0] in1
    ,input  [4:0] in2
    ,input         c_in
    ,output [4:0] sum
    ,output        o_generate
    ,output        o_propagate
);
   wire  [4:0] gen  ;
   wire  [4:0] propa;
   wire  [4:0] carry;
   genvar i;
   generate
      for (i=0; i<=4; i++) begin
         assign gen[i]   = in1[i] & in2[i];
         assign propa[i] = in1[i] ^ in2[i];
      end
   endgenerate

   assign o_generate  =  gen[4]                                       |
                         propa[4] & gen[3]                            |
                         propa[4] & propa[3] & gen[2]                 |
                         propa[4] & propa[3] & propa[2] & gen[1]      |
                         propa[4] & propa[3] & propa[2] & propa[1] & gen[0];

   assign o_propagate =  propa[4] & propa[3] & propa[2] & propa[1] & propa[0];

   // Carry lookahead equations
   assign carry[0] = c_in;
   assign carry[1] = gen[0] | (propa[0] & c_in);
   assign carry[2] = gen[1] | (propa[1] & gen[0]) | (propa[1] & propa[0] & c_in);
   assign carry[3] = gen[2] | (propa[2] & gen[1]) | (propa[2] & propa[1] & gen[0])
                            | (propa[2] & propa[1] & propa[0] & c_in);
   assign carry[4] = gen[3] | (propa[3] & gen[2]) | (propa[3] & propa[2] & gen[1])
                            | (propa[3] & propa[2] & propa[1] & gen[0])
                            | (propa[3] & propa[2] & propa[1] & propa[0] & c_in);

   // Sum
   assign sum = propa ^ carry;

endmodule