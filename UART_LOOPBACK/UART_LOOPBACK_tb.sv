

`timescale 1ns/1ps

module tb_uart_loopback;

    
    // PARAMETERS
    

    parameter W = 8;
    parameter CLK_FREQ = 50000000;
    parameter BAUD_RATE = 9600;

    localparam CLK_PERIOD = 20;
    localparam CLKS_PER_BIT = CLK_FREQ / BAUD_RATE;
    localparam MAX_WAIT = CLKS_PER_BIT * 12;

    
    // TESTBENCH SIGNALS
    

    reg clk;
    reg rst;
    reg tx_start;
    reg [W-1:0] data_in;
    reg parity_en;

    wire tx_serial;
    wire [7:0] rx_data;
    wire rx_data_valid;
    wire rx_parity_error;

    integer pass_count;
    integer fail_count;

   
    // DUT INSTANTIATION

    uart_loopback_top #(
        .W(W),
        .CLK_FREQ(CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) DUT (
        .clk(clk),
        .rst(rst),
        .tx_start(tx_start),
        .data_in(data_in),
        .parity_en(parity_en),

        .tx_serial(tx_serial),
        .rx_data(rx_data),
        .rx_data_valid(rx_data_valid),
        .rx_parity_error(rx_parity_error)
    );

    
    // CLOCK GENERATION
    

    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end

  
    // TASK: SEND DATA AND CHECK RECEIVED DATA
    

    task send_and_check;
        input [7:0] tx_byte;

        integer timeout_count;
        reg found;

        begin

            
            $display("TX DATA = 0x%02h", tx_byte);
            

            // Apply data and start pulse at negedge
            @(negedge clk);

            data_in = tx_byte;
            tx_start = 1'b1;

            @(negedge clk);
            tx_start = 1'b0;

            // Wait for RX data_valid
            timeout_count = 0;
            found = 0;

            while ((timeout_count < MAX_WAIT) && !found) begin

                @(negedge clk);

                if (rx_data_valid === 1'b1)
                    found = 1;

                timeout_count = timeout_count + 1;

            end

            // Allow signals to settle
            #1;

            // Check received data
            if (!found) begin

                $display("[FAIL] RX TIMEOUT!");
                $display("Expected Data = 0x%02h", tx_byte);

                fail_count = fail_count + 1;

            end

            else if (rx_data !== tx_byte) begin

                $display("[FAIL] DATA MISMATCH!");
                $display("Expected Data = 0x%02h", tx_byte);
                $display("Received Data = 0x%02h", rx_data);

                fail_count = fail_count + 1;

            end

            else if (rx_parity_error !== 1'b0) begin

                $display("[FAIL] Unexpected Parity Error!");

                fail_count = fail_count + 1;

            end

            else begin

                $display("[PASS] LOOPBACK SUCCESS!");
                $display("TX Data = 0x%02h", tx_byte);
                $display("RX Data = 0x%02h", rx_data);

                pass_count = pass_count + 1;

            end

            // Wait for TX to finish its STOP bit
            // before sending the next byte.
            repeat(CLKS_PER_BIT) @(posedge clk);

        end

    endtask

    
    // MAIN TEST
    

    initial begin

        // Initialize
        clk = 0;
        rst = 1;
        tx_start = 0;
        data_in = 0;

        // Disable parity for initial loopback test
        parity_en = 0;

        pass_count = 0;
        fail_count = 0;

       
        $display(" UART TX-RX LOOPBACK TEST STARTED");
        

        // Apply reset
        repeat(5) @(negedge clk);

        rst = 0;

        repeat(5) @(negedge clk);

        $display("\nReset completed.");
        $display("Clock Frequency = %0d Hz", CLK_FREQ);
        $display("Baud Rate        = %0d", BAUD_RATE);
        $display("Clock Cycles/Bit = %0d", CLKS_PER_BIT);

        send_and_check(8'hA5);

        send_and_check(8'h5A);

        send_and_check(8'h3C);

        send_and_check(8'hF0);

        send_and_check(8'h55);


        $display("       LOOPBACK TEST SUMMARY");

        $display("TOTAL PASS = %0d", pass_count);
        $display("TOTAL FAIL = %0d", fail_count);

        if (fail_count == 0)
            $display("FINAL RESULT: ALL TESTS PASSED");
        else
            $display("FINAL RESULT: TEST FAILED");

        $finish;

    end

endmodule
