
`timescale 1ns/1ps

module tb;

parameter W = 8;

// Signals

reg clk;
reg rst;
reg tx_start;
reg [W-1:0] data_in;

wire tx;

// DUT
  
top #(.W(W)) dut
(
    .clk(clk),
    .rst(rst),
    .tx_start(tx_start),
    .data_in(data_in),
    .tx(tx)
);

localparam integer CLK_PERIOD = 20;
localparam integer DIVIDER = 50_000_000 / 9600;
localparam integer BIT_PERIOD = CLK_PERIOD * DIVIDER;
localparam integer HALF_BIT = BIT_PERIOD / 2;
  
  
// Clock
  
initial
    clk = 0;

  always #(CLK_PERIOD/2) clk = ~clk;
  
integer pass_count = 0;
integer fail_count = 0;

  
// Task

task send_byte(
    input [W-1:0] data);
  
    reg[W-1:0] received;
    reg start_ok;
    reg stop_ok;
    integer i;
begin
  
        received = 8'h00;
        start_ok = 0;
        stop_ok  = 0;

  //Drive input
  fork
    begin
    @(negedge clk);
    data_in  = data;
    tx_start = 1;
    $display("[%0t] tx_start asserted, tx=%b", $time, tx);

    @(negedge clk);
	tx_start = 0;
end

    //checker
begin
  @(negedge tx);

$display("[%0t] TX falling edge detected!", $time);
  
  // Sample START bit at its middle
        #(HALF_BIT);
        if (tx === 1'b0) begin
            start_ok = 1;
            $display("PASS: START bit");
        end
        else begin
            $display("FAIL: START bit");
        end
  
  // Sample 8 data bits, LSB first
  for (i = 0; i < W; i = i + 1) begin
    #(BIT_PERIOD);
    received[i] = tx;
    $display("D%0d = %b", i, tx);
	end
  
  // Sample STOP bit
        #(BIT_PERIOD);

        if (tx === 1'b1) begin
            stop_ok = 1;
            $display("PASS: STOP bit");
        end
        else begin
            $display("FAIL: STOP bit");
        end
end
join
  
// Compare expected and received data
        if (received === data && start_ok && stop_ok) begin
            pass_count = pass_count + 1;
            $display("PASS: Expected=%h Received=%h",
                     data, received);
        end
        else begin
            fail_count = fail_count + 1;
            $display("FAIL: Expected=%h Received=%h",
                     data, received);
        end
  // Wait for STOP completion and return to IDLE
        #(HALF_BIT);
        repeat(2) @(posedge clk);
end
endtask

  
  
  //watchdog
  initial begin
    #20_000_000;
    $display("TIMEOUT: simulation hung");
    $finish;
end

  
  
  
// Stimulus 
initial
begin

    $dumpfile("uart_tx.vcd");
    $dumpvars(0,tb);

    rst = 1;
    tx_start = 0;
    data_in = 0;
  
  
    repeat(5) @(posedge clk);
    @(negedge clk);
    rst = 0;


    repeat(2) @(posedge clk);

    send_byte(8'hA5);
    send_byte(8'h5A);
    send_byte(8'h3C);
    send_byte(8'hF0);
    send_byte(8'h55);

    repeat(20) @(posedge clk);
  
  
  $dumpflush;// to see the pending Waveform
  
    $display("Total PASS = %0d", pass_count);
    $display("Total FAIL = %0d", fail_count);

    $finish;
end

// Monitor

initial
begin
    $monitor(
    "T=%0t rst=%b start=%b data=%h tx=%b",
    $time,
    rst,
    tx_start,
    data_in,
    tx
    );
end
  
endmodule
