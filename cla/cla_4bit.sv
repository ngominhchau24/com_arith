module cla_4bit(
     input [3:0]  in1
    ,input [3:0]  in2
    ,input        c_in
    ,output [3:0] sum
    ,output       o_generate
    ,output       o_propagate
);
   wire  [3:0] gen  ;
   wire  [3:0] propa;
   wire  [3:0] carry;
   genvar i;
   generate
      for (i=0; i<=3;i++) begin
         assign gen[i] = in_1[i] & in_2[i];
         assign propa[i] = in_1[i] ^ in_2[i];
      end
   endgenerate

   assign o_generate =   gen[3]
               |  propa[3] & gen[2]
               |  propa[3] & propa[2] & gen[1]
               |  propa[3] & propa[2] & propa[1] & gen[0];
   assign o_propagate = propa[3] & propa[2] & propa[1] & propa[0];

   // Carry lookahead equations
   assign carry[0] = c_in;
   assign carry[1] = gen[0] | (propa[0] & c_in);
   assign carry[2] = gen[1] | (propa[1] & gen[0]) | (propa[1] & propa[0] & c_in);
   assign carry[3] = gen[2] | (propa[2] & gen[1]) | (propa[2] & propa[1] & gen[0])
                            | (propa[2] & propa[1] & propa[0] & c_in);

   // Sum
   assign sum = propa ^ carry; // XOR propagate with carry-in to each bit


endmodule