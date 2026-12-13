

`timescale 1ns/1ps

module uart_rx_tb;


    parameter CLK_FREQ  = 50_000_000;
    parameter BAUD_RATE = 9_600;

    localparam integer DIVIDER = CLK_FREQ / BAUD_RATE;

    localparam time CLK_PERIOD = 20ns;
    localparam time BIT_PERIOD = DIVIDER * CLK_PERIOD;

    
    // Testbench signals
    

    logic clk;
    logic rst;
    logic rx;
    logic parity_en;

    wire [7:0] data_out;
    wire data_valid;
    wire parity_error;

    integer pass_count = 0;
    integer fail_count = 0;

    
    // DUT instantiation
    

    uart_rx_top #(
        .CLK_FREQ(CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) DUT (
        .clk(clk),
        .rst(rst),
        .rx(rx),
        .parity_en(parity_en),
        .data_out(data_out),
        .data_valid(data_valid),
        .parity_error(parity_error)
    );

   
    // Clock generation
    

    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end

    
    // Reset
    

    initial begin
        rst = 1;
        rx = 1'b1;
        parity_en = 1'b0;

        repeat(5) @(negedge clk);

        rst = 0;

        
        $display(" UART RX SIMULATION STARTED");
        
    end

  
    // UART Transmit Task
    

    task automatic send_byte(input logic [7:0] tx_data);

        integer i;
        integer timeout_count;
        logic got_valid;

        begin

            got_valid = 0;

            $display("");
            $display("Sending Data = %h", tx_data);

            // START BIT
            @(negedge clk);
            rx = 1'b0;

            $display("START BIT = 0");

            repeat(DIVIDER)
                @(negedge clk);

            // DATA BITS - LSB FIRST
            for(i = 0; i < 8; i = i + 1) begin

                rx = tx_data[i];

                $display("D%0d = %b", i, tx_data[i]);

                repeat(DIVIDER)
                    @(negedge clk);

            end

            // STOP BIT
            rx = 1'b1;

            $display("STOP BIT = 1");
            
            // Wait for data_valid
            

            for(timeout_count = 0;
                timeout_count < (2*DIVIDER);
                timeout_count = timeout_count + 1) begin

                @(negedge clk);

                if(data_valid === 1'b1) begin
                    got_valid = 1'b1;
                    timeout_count = 2*DIVIDER;
                end

            end

            
            // Scoreboard checking
           

            if(got_valid) begin

                if(data_out === tx_data) begin

                    $display("PASS: Expected=%h Received=%h",
                             tx_data, data_out);

                    pass_count = pass_count + 1;

                end
                else begin

                    $display("FAIL: Expected=%h Received=%h",
                             tx_data, data_out);

                    fail_count = fail_count + 1;

                end

            end
            else begin

                $display("FAIL: data_valid timeout for %h", tx_data);

                fail_count = fail_count + 1;

            end

            // Wait until FSM returns to IDLE
            wait(data_valid == 1'b0);
          @(negedge clk);
        end

    endtask

    //main test

    initial begin

        wait(rst == 1'b0);

        repeat(5) @(negedge clk);

        send_byte(8'hA5);

        send_byte(8'h5A);

        send_byte(8'h3C);

        send_byte(8'hF0);

        send_byte(8'h55);

        
        // Final Report
        


        $display("       UART RX TEST REPORT");
       

        $display("TOTAL PASS = %0d", pass_count);
        $display("TOTAL FAIL = %0d", fail_count);

        if(fail_count == 0)
            $display("OVERALL RESULT: ALL TESTS PASSED");
        else
            $display("OVERALL RESULT: TEST FAILED");


        #100;
        $finish;

    end
    
    // Waveform
    

    initial begin
        $dumpfile("uart_rx.vcd");
        $dumpvars(0, uart_rx_tb);
    end

endmodule
