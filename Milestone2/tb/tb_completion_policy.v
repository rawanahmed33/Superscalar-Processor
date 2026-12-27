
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
    integer first_done;
    integer cycle;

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
        input [8*20-1:0] test_name;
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
            first_done = 0;

            $display("");
            $display("--- %0s ---", test_name);

            for (k = 0; k < 12; k = k + 1) begin
                @(posedge clk);
                #1;

                $display("Cycle %0d: done0=%b done1=%b",
                         k, done0, done1);

                if (done0) begin
                    count0 = count0 + 1;
                    if (first_done == 0)
                        first_done = 1;
                end

                if (done1) begin
                    count1 = count1 + 1;
                    if (first_done == 0)
                        first_done = 2;
                end
            end

     
            if (count0 == 1 && count1 == 1 &&
                ((pol == 0 && first_done == 1) ||
                 (pol == 1 && first_done == 2))) begin

                pass = pass + 1;
                $display("PASS: Correct completion behavior");

            end
            else begin

                fail = fail + 1;
                $display("FAIL: Incorrect completion behavior");

                $display("done0 count = %0d", count0);
                $display("done1 count = %0d", count1);
                $display("First completion = %0d", first_done);
            end
        end
    endtask


    task run_single;
        input pol;
        input [8*20-1:0] test_name;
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

    
            valid0 = 1;
            valid1 = 0;

            @(negedge clk);
            valid0 = 0;

            count0 = 0;
            count1 = 0;

            $display("");
            $display("--- %0s ---", test_name);

            for (k = 0; k < 12; k = k + 1) begin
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

  
        $display(" COMPLETION POLICY TESTBENCH");
     

        run_pair(1'b0, "POLICY A", 4'd3, 4'd1);


        run_pair(1'b1, "POLICY B", 4'd3, 4'd1);

        
        run_single(1'b0, "POLICY A SINGLE", 4'd3);

    
        run_single(1'b1, "POLICY B SINGLE", 4'd3);

        $display("");
       
        $display(" TEST SUMMARY");
      

        $display("Total tests : 4");
        $display("Passed      : %0d", pass);
        $display("Failed      : %0d", fail);

        if (fail == 0)
            $display("RESULT: PASS");
        else
            $display("RESULT: FAIL");

       

        $finish;
    end

endmodule
