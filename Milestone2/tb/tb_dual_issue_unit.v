
`timescale 1ns/1ps

module tb_dual_issue_unit;

    reg valid1, valid2;
    reg raw, war, waw;
    reg resource1_ok, resource2_ok;

    wire issue1, issue2, pair_blocked;

    dual_issue_unit dut (
        .valid1(valid1),
        .valid2(valid2),
        .raw(raw),
        .war(war),
        .waw(waw),
        .resource1_ok(resource1_ok),
        .resource2_ok(resource2_ok),
        .issue1(issue1),
        .issue2(issue2),
        .pair_blocked(pair_blocked)
    );

    integer pass, fail;

    task test_case;
        input [6:0] inputs;
        input exp_i1, exp_i2, exp_blocked;
        input [200*8-1:0] test_name;

        begin
            {valid1, valid2, raw, war, waw,
             resource1_ok, resource2_ok} = inputs;

            #1;

            if (issue1 === exp_i1 &&
                issue2 === exp_i2 &&
                pair_blocked === exp_blocked) begin

                pass = pass + 1;
                $display("PASS: %0s", test_name);

            end else begin

                fail = fail + 1;
                $display("FAIL: %0s", test_name);

                $display("Expected: %b %b %b",
                         exp_i1, exp_i2, exp_blocked);

                $display("Actual:   %b %b %b",
                         issue1, issue2, pair_blocked);
            end
        end
    endtask

    initial begin
        pass = 0;
        fail = 0;

        $display("=== DUAL ISSUE UNIT TEST ===");


        test_case(7'b1100011, 1, 1, 0, "Both instructions issue");
      
        test_case(7'b1110011, 1, 0, 1, "RAW hazard");

        test_case(7'b1101011, 1, 0, 1, "WAR hazard");
      
        test_case(7'b1100111, 1, 0, 1, "WAW hazard");

        test_case(7'b1100010, 1, 0, 1, "Second resource unavailable");
      
        test_case(7'b1000011, 1, 0, 0, "Only instruction 1 valid");
       
        test_case(7'b0100011, 0, 1, 0, "Only instruction 2 valid");
      
        test_case(7'b0000011, 0, 0, 0, "No valid instructions");
  
        test_case(7'b1100011, 1, 1, 0, "Both resources available");
      
        test_case(7'b1100001, 0, 0, 0, "Cannot issue either instruction");

        $display("--------------------------------");
        $display("Total: 10");
        $display("Passed: %0d", pass);
        $display("Failed: %0d", fail);

        if (fail == 0)
            $display("RESULT: PASS");
        else
            $display("RESULT: FAIL");

        $display("--------------------------------");

        $finish;
    end

endmodule

