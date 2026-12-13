//===========================Top Module=========================
module uart_rx_top #(
    parameter CLK_FREQ  = 50_000_000,
    parameter BAUD_RATE = 9_600
)(
    input wire clk,
    input wire rst,
    input wire rx,
    input wire parity_en,

    output wire [7:0] data_out,
    output wire data_valid,
    output wire parity_error
);

    
    // Internal wires
    

    wire rx_sync;
    wire start_detect;

    wire baud_en;
    wire baud_restart;
    wire baud_tick;
    wire half_tick;

    wire shift_en;
    wire bit_cnt_en;
    wire bit_done;
    wire [2:0] bit_count;

    wire parity_check;

    
    // 1. Synchronizer
    

    synchronizer u_sync (
        .clk(clk),
        .rst(rst),
        .rx(rx),
        .rx_sync(rx_sync)
    );

    
    // 2. Start Bit Detector
    

    start_bit_detector u_start (
        .clk(clk),
        .rst(rst),
        .rx_sync(rx_sync),
        .start_detect(start_detect)
    );

    
    // 3. Baud Generator
    

    baud_gen #(
        .CLK_FREQ(CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) u_baud (
        .clk(clk),
        .rst(rst),
        .baud_en(baud_en),
        .baud_restart(baud_restart),
        .baud_tick(baud_tick),
        .half_tick(half_tick)
    );

    
    // 4. UART FSM
    

    uart_fsm u_fsm (
        .clk(clk),
        .rst(rst),
        .start_detect(start_detect),
        .half_tick(half_tick),
        .baud_tick(baud_tick),
        .rx_sync(rx_sync),
        .bit_done(bit_done),
        .parity_en(parity_en),

        .baud_en(baud_en),
        .baud_restart(baud_restart),
        .shift_en(shift_en),
        .bit_cnt_en(bit_cnt_en),
        .data_valid(data_valid),
        .parity_check(parity_check)
    );

    
    // 5. Bit Counter
    

    bit_counter u_counter (
        .clk(clk),
        .rst(rst),
        .bit_cnt_en(bit_cnt_en),
        .bit_count(bit_count),
        .bit_done(bit_done)
    );

    
    // 6. Shift Register
    

    shift_reg u_shift (
        .clk(clk),
        .rst(rst),
        .shift_en(shift_en),
        .rx_sync(rx_sync),
        .data_out(data_out)
    );

    
    // 7. Parity Checker
   

    parity_checker u_parity (
        .clk(clk),
        .rst(rst),
        .parity_check(parity_check),
        .data_out(data_out),
        .parity_rx(rx_sync),
        .parity_error(parity_error)
    );

endmodule




//=======================synchronizer==================================
module synchronizer (
  input clk,
  input rst,
  input rx,
  output rx_sync
);
  reg ff1,ff2;
  always@(posedge clk)
    begin
      if(rst)
        begin
          ff1 <= 1'b1;
          ff2 <= 1'b1; // UART line is idle high
        end
      else
        begin
          ff1 <= rx;
          ff2 <= ff1;
        end
    end
  assign rx_sync = ff2;
endmodule

//==========================start_detector======================
module start_bit_detector(
  input clk,
  input rst,
  input rx_sync,
  output reg start_detect
);
  reg prev_rx;
  always @(posedge clk)
    begin
      if(rst)
        begin
          start_detect <= 0;
          prev_rx <= 1'b1;
        end
      else
        begin
        if(!rx_sync && prev_rx)
          begin
            start_detect <= 1'b1;
          end
        else
          begin
            start_detect <= 1'b0;
          end
         prev_rx <= rx_sync;
       end
    end
  endmodule

//====================================Baud_generator=======================
module baud_gen #(
    parameter CLK_FREQ  = 50_000_000,
    parameter BAUD_RATE = 9_600
)(
    input  wire clk,
    input  wire rst,
    input  wire baud_en,
    input wire baud_restart,
  
  
    output reg  baud_tick,
    output reg  half_tick
);

    localparam integer DIVIDER   = CLK_FREQ / BAUD_RATE;
    localparam integer CNT_WIDTH = $clog2(DIVIDER);

    reg [CNT_WIDTH-1:0] counter;

    always @(posedge clk) begin
        if (rst) begin
            counter   <= 0;
            baud_tick <= 1'b0;
            half_tick <= 1'b0;
        end
        else begin
            // Default outputs (1-clock pulses)
            baud_tick <= 1'b0;
            half_tick <= 1'b0;
          
           if (baud_restart) begin
                counter <= 0;
           end

            else if (baud_en) begin

                // Half-bit pulse
              if (counter == (DIVIDER/2)-1)
                    half_tick <= 1'b1;

                // Full-bit pulse
                if (counter == (DIVIDER - 1)) begin
                    baud_tick <= 1'b1;
                    counter   <= 0;
                end
              
                else begin
                    counter <= counter + 1'b1;
                end
            end
          
            else begin
                // Hold counter when receiver is idle
                counter <= counter;
            end
        end
    end

endmodule
  
//=========================FSM==========================
module uart_fsm(
  input clk,
  input rst,
  input start_detect,
  input half_tick,
  input baud_tick,
  input rx_sync,
  input bit_done,
  input parity_en,
  
  output reg baud_en,
  output reg shift_en,
  output reg bit_cnt_en,
  output reg data_valid,
  output reg parity_check,
  output reg baud_restart
);
  localparam IDLE =  3'b000;
  localparam START = 3'b001;
  localparam DATA =  3'b010;
  localparam PARITY =3'b011;
  localparam STOP =  3'b100;
  localparam DONE =  3'b101;
   
  // states
  reg[2:0]state,next_state;
  
  //state register
  always @(posedge clk)
    begin
      if(rst)
        begin
          state <= IDLE;
        end
      else 
        begin
          state <= next_state;
        end
    end
  
  // next logic
  always@(*)
    begin
      next_state = state;
      case(state)
        IDLE:
          begin
            if(start_detect)
              begin
                next_state = START;
              end
            else
              begin
                next_state = IDLE;
              end
          end
            START:
              begin
                if(half_tick)
                  begin
                    if(!rx_sync)
                      begin
                        next_state = DATA;
                      end
                    else
                      begin
                        next_state =  IDLE;
                      end
                  end
                else
                  begin
                    next_state =  START;
                  end
            
              end
            DATA:
              begin
                if(baud_tick && bit_done) 
                  begin
                    if(parity_en)
                      begin
                        next_state = PARITY;
                      end
                    else
                      begin
                        next_state =  STOP;
                      end
                  end
                else
                  begin
                    next_state = DATA;
                  end
              end
            PARITY:
              begin
                if(baud_tick)
                  begin
                    next_state = STOP;
                  end
                else
                  begin
                    next_state = PARITY;
                  end
              end
            STOP:
              begin
                if(baud_tick)
                  begin
                    next_state = DONE;
                  end
                else
                  begin
                    next_state = STOP;
                  end
              end
        DONE:
          begin
            next_state = IDLE;
          end
        default:
          next_state = IDLE;
      endcase
    end
  
  //output logic
  always@(*)
    begin
     baud_en = 0;
     shift_en = 0;
     bit_cnt_en = 0;
     data_valid = 0;
     parity_check = 0;
     baud_restart = 0;
      case(state)
        IDLE:
          begin
            
          end
        START:
          begin
            baud_en = 1'b1;
            if(half_tick && !rx_sync)
                baud_restart = 1'b1;
          end
        DATA:
          begin
            baud_en    = 1'b1;
            shift_en   = baud_tick;
            bit_cnt_en = baud_tick;
          end
        PARITY:
          begin
            baud_en = 1'b1;
            parity_check = baud_tick;
          end
        STOP:
          begin
            baud_en = 1'b1;
          end
        DONE:
          begin
            data_valid = 1'b1;
          end
      endcase
    end
endmodule
  
  
//===================Bit_Counter=================================
module bit_counter(
  input clk,
  input rst,
  input bit_cnt_en,
  
  output reg [2:0]bit_count,
  output  wire bit_done
);
  always@(posedge clk)
    begin
      if(rst)
        begin
          bit_count  <= 3'd0;
        end
      else if(bit_cnt_en)
            begin
              if(bit_count == 3'd7)
                begin
                  bit_count <= 3'd0;
                  
                end
              else
                begin
                  bit_count <= bit_count+1'b1;
                  
                end
            end
    end
  
  
  assign bit_done = (bit_count == 3'd7);
  
endmodule
//===============shift register========================
module shift_reg(
  input clk,
  input rst,
  input shift_en,
  input rx_sync,
  
  output reg [7:0]data_out
);
  always@(posedge clk)
    begin
      if(rst)
        begin
          data_out <= 8'b0;
        end
      else
        begin
            if(shift_en)
              begin
                data_out <= {rx_sync,data_out[7:1]};
              end
        end
      end
endmodule

//======================parity_cheker======================
module parity_checker(
  input clk,
  input rst,
  input parity_check,
  input [7:0]data_out,
  input parity_rx,
  
  output  reg parity_error
  
);
  wire calc_parity;
  assign calc_parity = ^data_out;
  always@(posedge clk)
    begin
      if(rst)
        begin
          parity_error <= 1'b0;
        end
      else
        begin
          parity_error <= 1'b0;   // Default
          if(parity_check)
            begin
              parity_error <= (calc_parity != parity_rx);
            end
        end
    end
endmodule
  
  
  
  
  
  
  
  
  
  
  
  
  
