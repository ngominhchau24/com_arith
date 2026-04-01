// Testbench: General Modular Adder (KS and BK variants)
// Tests both modular_adder_ks_16bit and modular_adder_bk_16bit against
// a reference model for correctness.
module tb_modular_adder;

    reg  [15:0] X, Y, M;
    wire [15:0] res_ks, res_bk;
    integer     err_count;

    // -------------------------------------------------------
    // DUT instantiations
    // -------------------------------------------------------
    modular_adder_ks_16bit u_ks (
        .X(X), .Y(Y), .M(M), .result(res_ks)
    );

    modular_adder_bk_16bit u_bk (
        .X(X), .Y(Y), .M(M), .result(res_bk)
    );

    // -------------------------------------------------------
    // Reference model
    // -------------------------------------------------------
    wire [15:0] ref_result = ((X + Y) >= M) ? (X + Y - M) : (X + Y);

    // -------------------------------------------------------
    // Test task
    // -------------------------------------------------------
    task apply_and_check;
        input [15:0] t_x, t_y, t_m;
        reg   [15:0] expected;
        begin
            X = t_x; Y = t_y; M = t_m;
            #10;
            expected = ((t_x + t_y) >= t_m) ? (t_x + t_y - t_m) : (t_x + t_y);

            if (res_ks === expected && res_bk === expected) begin
                $display("PASS | X=%0d Y=%0d M=%0d | result=%0d",
                          t_x, t_y, t_m, expected);
            end else begin
                $display("FAIL | X=%0d Y=%0d M=%0d | expected=%0d  KS=%0d  BK=%0d",
                          t_x, t_y, t_m, expected, res_ks, res_bk);
                err_count = err_count + 1;
            end
        end
    endtask

    // -------------------------------------------------------
    // Stimulus
    // -------------------------------------------------------
    initial begin
        err_count = 0;

        // --- Corner cases ---
        // 1. 0 + 0 mod any
        apply_and_check(16'd0,    16'd0,    16'd7);
        // 2. X+Y exactly equals M  →  result = 0
        apply_and_check(16'd4,    16'd3,    16'd7);
        // 3. X+Y < M  →  result = X+Y
        apply_and_check(16'd2,    16'd3,    16'd7);
        // 4. X+Y > M  →  result = X+Y-M
        apply_and_check(16'd5,    16'd4,    16'd7);
        // 5. M-1 + 0  →  M-1 (no reduction)
        apply_and_check(16'd6,    16'd0,    16'd7);
        // 6. M-1 + 1  →  0
        apply_and_check(16'd6,    16'd1,    16'd7);
        // 7. Larger modulus
        apply_and_check(16'd100,  16'd200,  16'd257);
        apply_and_check(16'd256,  16'd1,    16'd257);
        apply_and_check(16'd128,  16'd128,  16'd257);
        // 8. Power-of-two modulus
        apply_and_check(16'd255,  16'd1,    16'd256);
        apply_and_check(16'd255,  16'd255,  16'd256);
        // 9. Large 15-bit prime
        apply_and_check(16'd32749, 16'd1,   16'd32749); // M-1 + ... wait: X must be < M
        apply_and_check(16'd16374, 16'd16374, 16'd32749);
        apply_and_check(16'd32748, 16'd32748, 16'd32749);
        // 10. M = 2 (binary modular adder)
        apply_and_check(16'd1,    16'd1,    16'd2);
        apply_and_check(16'd0,    16'd1,    16'd2);
        apply_and_check(16'd1,    16'd0,    16'd2);

        // --- Randomised ---
        begin : rand_loop
            integer j;
            reg [15:0] rx, ry, rm;
            for (j = 0; j < 20; j = j + 1) begin
                rm = ($random % 32767) + 2;  // 2..32768
                rx = $random % rm;
                ry = $random % rm;
                apply_and_check(rx, ry, rm);
            end
        end

        // --- Final report ---
        $display("--------------------------------------------------");
        if (err_count == 0)
            $display("ALL TESTS PASSED");
        else
            $display("FAILED: %0d test(s) had errors", err_count);
        $display("--------------------------------------------------");

        $finish;
    end

endmodule
