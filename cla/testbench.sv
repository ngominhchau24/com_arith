module tb_cla_16bit;

   // Inputs
   reg  [15:0] a, b;
   reg         c_in;

   // Outputs: DUT16from4
   wire [15:0] sum_4b;
   wire        cout_4b;

   // Outputs: DUT16from5
   wire [15:0] sum_5b;
   wire        cout_5b;

   // Outputs: reference model
   wire [16:0] ref_result;
   wire [15:0] sum_ref;
   wire        cout_ref;

   // Error counter
   integer err_count;

   // DUT instantiations
   cla_16bit u_dut16from4 (
      .A    (a),
      .B    (b),
      .C_in (c_in),
      .S    (sum_4b),
      .C_out(cout_4b)
   );

   cla_16bit_5b u_dut16from5 (
      .A    (a),
      .B    (b),
      .C_in (c_in),
      .S    (sum_5b),
      .C_out(cout_5b)
   );

   // Reference model
   assign ref_result = {1'b0, a} + {1'b0, b} + c_in;
   assign sum_ref    = ref_result[15:0];
   assign cout_ref   = ref_result[16];

   // Task: apply one test and check
   task apply_and_check;
      input [15:0] t_a, t_b;
      input        t_cin;
      begin
         a     = t_a;
         b     = t_b;
         c_in  = t_cin;
         #10;

         if ((sum_4b  === sum_ref)  && (cout_4b === cout_ref) &&
             (sum_5b  === sum_ref)  && (cout_5b === cout_ref)) begin
            $display("PASS | A=%0h B=%0h Cin=%0b | Sum=%0h Cout=%0b",
                      t_a, t_b, t_cin, sum_ref, cout_ref);
         end else begin
            $display("FAIL | A=%0h B=%0h Cin=%0b", t_a, t_b, t_cin);
            if (sum_4b !== sum_ref || cout_4b !== cout_ref)
               $display("      DUT16from4: sum=%0h cout=%0b | expected: sum=%0h cout=%0b",
                         sum_4b, cout_4b, sum_ref, cout_ref);
            if (sum_5b !== sum_ref || cout_5b !== cout_ref)
               $display("      DUT16from5: sum=%0h cout=%0b | expected: sum=%0h cout=%0b",
                         sum_5b, cout_5b, sum_ref, cout_ref);
            err_count = err_count + 1;
         end
      end
   endtask

   // Stimulus
   initial begin
      err_count = 0;

      // corner cases
      apply_and_check(16'h0000, 16'h0000, 0);  // 1.  zero + zero
      apply_and_check(16'hFFFF, 16'h0000, 0);  // 2.  max + zero
      apply_and_check(16'h0000, 16'hFFFF, 0);  // 3.  zero + max
      apply_and_check(16'hFFFF, 16'hFFFF, 0);  // 4.  max + max (overflow)
      apply_and_check(16'hFFFF, 16'h0001, 0);  // 5.  max + 1  (overflow)
      apply_and_check(16'h0000, 16'h0000, 1);  // 6.  zero + zero + cin
      apply_and_check(16'hFFFF, 16'hFFFF, 1);  // 7.  max + max + cin
      apply_and_check(16'h8000, 16'h8000, 0);  // 8.  MSB only
      apply_and_check(16'h0001, 16'h0001, 0);  // 9.  LSB only
      apply_and_check(16'hAAAA, 16'h5555, 0);  // 10. alternating bits

      // random values
      repeat(10) begin
         apply_and_check($random(), $random(), $random() % 2);
      end

      // final report
      $display("-------------------------------------");
      if (err_count == 0)
         $display("ALL 20 TESTS PASSED");
      else
         $display("FAILED: %0d / 20 tests had errors", err_count);
      $display("-------------------------------------");

      $finish;
   end

endmodule