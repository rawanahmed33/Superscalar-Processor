
`timescale 1ns/1ps

module tb_completion_policy;

    reg clk = 0;
    reg reset = 1;
    reg policy_b = 0;

    reg valid0 = 0;
    reg valid1 = 0;

    reg [3:0] latency0 = 0;
    reg [3:0] latency1 = 0;

    wire done0, done1;

    integer pass = 0;
    integer fail = 0;

    integer count0;
    integer count1;
    integer cycle0;
    integer cycle1;

    completion_policy dut (
        .clk(clk),
        .reset(reset),
        .policy_b(policy_b),
        .valid0(valid0),
        .valid1(valid1),
        .latency0(latency0),
        .latency1(latency1),
        .done0(done0),
        .done1(done1)
    );

    always #5 clk = ~clk;


  

    task run_pair;

        input pol;
        input [8*30-1:0] test_name;
        input [3:0] lat0, lat1;

        integer k;

        begin

        
            @(negedge clk);

            reset = 1;
            policy_b = pol;

            valid0 = 0;
            valid1 = 0;

            latency0 = lat0;
            latency1 = lat1;

            @(negedge clk);

            reset = 0;

         
            valid0 = 1;
            valid1 = 1;

            @(negedge clk);

            valid0 = 0;
            valid1 = 0;

      
            count0 = 0;
            count1 = 0;

            cycle0 = -1;
            cycle1 = -1;

            $display("");
            $display("----------------------------------");
            $display("--- %0s ---", test_name);

            $display("Policy B = %b | Latency0 = %0d | Latency1 = %0d",
                     pol, lat0, lat1);

           
            for (k = 0; k < 15; k = k + 1) begin

                @(posedge clk);
                #1;

                $display("Cycle %0d: done0=%b done1=%b",
                         k, done0, done1);

                if (done0) begin
                    count0 = count0 + 1;
                    cycle0 = k;
                end

                if (done1) begin
                    count1 = count1 + 1;
                    cycle1 = k;
                end

            end

           

            if (count0 == 1 && count1 == 1) begin

                // Equal latency
                if (lat0 == lat1) begin

                    if (cycle0 == cycle1) begin

                        pass = pass + 1;
                        $display("PASS: Both instructions completed together");

                    end
                    else begin

                        fail = fail + 1;
                        $display("FAIL: Equal-latency completion mismatch");

                    end

                end

             
                else if (pol == 0) begin

                    if (cycle0 <= cycle1) begin

                        pass = pass + 1;
                        $display("PASS: Policy A preserved in-order completion");

                    end
                    else begin

                        fail = fail + 1;
                        $display("FAIL: Policy A violated in-order completion");

                    end

                end

             
                else begin

                    if (lat1 < lat0) begin

                        if (cycle1 < cycle0) begin

                            pass = pass + 1;
                            $display("PASS: Younger instruction completed first");

                        end
                        else begin

                            fail = fail + 1;
                            $display("FAIL: Younger instruction should complete first");

                        end

                    end

                    else begin

                        if (cycle0 < cycle1) begin

                            pass = pass + 1;
                            $display("PASS: Older instruction completed first");

                        end
                        else begin

                            fail = fail + 1;
                            $display("FAIL: Older instruction should complete first");

                        end

                    end

                end

            end
            else begin

                fail = fail + 1;

                $display("FAIL: Incorrect completion count");

            end

            $display("Slot 0 completion cycle = %0d", cycle0);
            $display("Slot 1 completion cycle = %0d", cycle1);

        end

    endtask




    task run_single;

        input pol;
        input [8*30-1:0] test_name;
        input [3:0] lat0;

        integer k;

        begin

            @(negedge clk);

            reset = 1;
            policy_b = pol;

            valid0 = 0;
            valid1 = 0;

            latency0 = lat0;
            latency1 = 0;

            @(negedge clk);

            reset = 0;

            // Issue slot 0 only
            valid0 = 1;
            valid1 = 0;

            @(negedge clk);

            valid0 = 0;

            count0 = 0;
            count1 = 0;

            $display("");
            $display("----------------------------------");
            $display("--- %0s ---", test_name);

            for (k = 0; k < 15; k = k + 1) begin

                @(posedge clk);
                #1;

                $display("Cycle %0d: done0=%b done1=%b",
                         k, done0, done1);

                if (done0)
                    count0 = count0 + 1;

                if (done1)
                    count1 = count1 + 1;

            end

            if (count0 == 1 && count1 == 0) begin

                pass = pass + 1;
                $display("PASS: Only slot 0 completed");

            end
            else begin

                fail = fail + 1;
                $display("FAIL: Incorrect single-slot completion");

                $display("done0 count = %0d", count0);
                $display("done1 count = %0d", count1);

            end

        end

    endtask




    initial begin

        $display("");
     
        $display(" COMPLETION POLICY TESTBENCH");
     


     
        run_pair(
            1'b0,
            "POLICY A: Older Slower",
            4'd3,
            4'd1
        );


    
        run_pair(
            1'b1,
            "POLICY B: Younger Faster",
            4'd3,
            4'd1
        );


     
        run_pair(
            1'b0,
            "POLICY A: Equal Latency",
            4'd3,
            4'd3
        );


       
        run_pair(
            1'b1,
            "POLICY B: Equal Latency",
            4'd3,
            4'd3
        );


        run_pair(
            1'b0,
            "POLICY A: Older Faster",
            4'd1,
            4'd3
        );


        run_pair(
            1'b1,
            "POLICY B: Older Faster",
            4'd1,
            4'd3
        );


        run_pair(
            1'b0,
            "POLICY A: Zero Latency",
            4'd0,
            4'd0
        );


        run_pair(
            1'b1,
            "POLICY B: Zero Latency",
            4'd0,
            4'd0
        );


        run_single(
            1'b0,
            "POLICY A: Single Slot",
            4'd3
        );


        run_single(
            1'b1,
            "POLICY B: Single Slot",
            4'd3
        );


        

        $display("");
       
        $display(" TEST SUMMARY");
        $display("Total tests : %0d", pass + fail);
        $display("Passed      : %0d", pass);
        $display("Failed      : %0d", fail);

        if (fail == 0)
            $display("RESULT: ALL TESTS PASSED");
        else
            $display("RESULT: SOME TESTS FAILED");


        $finish;

    end

endmodule
