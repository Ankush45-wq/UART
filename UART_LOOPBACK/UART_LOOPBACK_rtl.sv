
/////////////////////// TX BAUD GENERATOR ///////////////////////

module tx_baud_gen(
    input clk,
    input rst,
    input restart,
    output reg baud_tick
);

    parameter clk_fre = 50000000;
    parameter baud_rate = 9600;

    localparam DIVIDER = clk_fre / baud_rate;
    localparam cnt_width = $clog2(DIVIDER);

    reg [cnt_width-1:0] count;

    always @(posedge clk) begin
        if (rst || restart) begin
            count <= 0;
            baud_tick <= 0;
        end
        else begin
            baud_tick <= 0;

            if (count == DIVIDER-1) begin
                count <= 0;
                baud_tick <= 1;
            end
            else
                count <= count + 1'b1;
        end
    end

endmodule


/////////////////////// TX SHIFT REGISTER ///////////////////////

module tx_shift_reg #(parameter W=8)
(
    input clk,
    input rst,
    input load,
    input shift,
    input [W-1:0] data_in,
    output tx_data
);

    reg [W-1:0] shift_reg;

    assign tx_data = shift_reg[0];

    always @(posedge clk) begin
        if (rst)
            shift_reg <= 0;
        else if (load)
            shift_reg <= data_in;
        else if (shift)
            shift_reg <= {1'b1, shift_reg[W-1:1]};
    end

endmodule


/////////////////////// TX BIT COUNTER ///////////////////////

module tx_bit_counter #(
    parameter W = 8,
    parameter COUNT_WIDTH = (W <= 1) ? 1 : $clog2(W)
)
(
    input clk,
    input rst,
    input shift,
    output reg done,
    output reg [COUNT_WIDTH-1:0] bit_count
);

    always @(posedge clk) begin
        done <= 0;

        if (rst) begin
            bit_count <= 0;
            done <= 0;
        end
        else if (shift) begin
            if (bit_count == W-1) begin
                bit_count <= 0;
                done <= 1;
            end
            else
                bit_count <= bit_count + 1'b1;
        end
    end

endmodule


/////////////////////// TX FSM ///////////////////////

module uart_tx_fsm
(
    input clk,
    input rst,
    input tx_start,
    input baud_tick,
    input done,
    input tx_data,

    output reg load,
    output reg shift,
    output reg tx,
    output reg baud_restart
);

    localparam IDLE  = 2'b00;
    localparam START = 2'b01;
    localparam DATA  = 2'b10;
    localparam STOP  = 2'b11;

    reg [1:0] state, next_state;
    reg load_done;

    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            load_done <= 0;
        end
        else begin
            state <= next_state;

            if (state == IDLE)
                load_done <= 0;
            else if (state == START && !load_done)
                load_done <= 1;
        end
    end

    always @(*) begin
        next_state = state;

        case (state)
            IDLE:
                if (tx_start)
                    next_state = START;

            START:
                if (baud_tick)
                    next_state = DATA;

            DATA:
                if (done)
                    next_state = STOP;

            STOP:
                if (baud_tick)
                    next_state = IDLE;

            default:
                next_state = IDLE;
        endcase
    end

    always @(*) begin
        load = 0;
        shift = 0;
        tx = 0;
        baud_restart = 0;

        case (state)
            IDLE: begin
                tx = 1;
                if (tx_start)
                    baud_restart = 1;
            end

            START: begin
                tx = 0;
                if (!load_done)
                    load = 1;
            end

            DATA: begin
                tx = tx_data;
                if (baud_tick)
                    shift = 1;
            end

            STOP: begin
                tx = 1;
            end

            default: tx = 1;
        endcase
    end

endmodule


/////////////////////// TX TOP ///////////////////////

module uart_tx_top #(parameter W=8)
(
    input clk,
    input rst,
    input tx_start,
    input [W-1:0] data_in,
    output tx
);

    localparam COUNT_WIDTH = (W <= 1) ? 1 : $clog2(W);

    wire baud_tick;
    wire load;
    wire shift;
    wire done;
    wire tx_data;
    wire [COUNT_WIDTH-1:0] bit_count;
    wire baud_restart;

    tx_baud_gen b1(
        .clk(clk),
        .rst(rst),
        .baud_tick(baud_tick),
        .restart(baud_restart)
    );

    tx_shift_reg #(.W(W)) s1(
        .clk(clk),
        .rst(rst),
        .load(load),
        .shift(shift),
        .data_in(data_in),
        .tx_data(tx_data)
    );

    tx_bit_counter #(.W(W)) b2(
        .clk(clk),
        .rst(rst),
        .shift(shift),
        .done(done),
        .bit_count(bit_count)
    );

    uart_tx_fsm u1(
        .clk(clk),
        .rst(rst),
        .tx_start(tx_start),
        .baud_tick(baud_tick),
        .done(done),
        .tx_data(tx_data),
        .load(load),
        .shift(shift),
        .tx(tx),
        .baud_restart(baud_restart)
    );

endmodule


/////////////////////// RX SYNCHRONIZER ///////////////////////

module synchronizer (
    input clk,
    input rst,
    input rx,
    output reg rx_sync
);

    reg ff1, ff2;

    always @(posedge clk) begin
        if (rst) begin
            ff1 <= 1'b1;
            ff2 <= 1'b1;
        end
        else begin
            ff1 <= rx;
            ff2 <= ff1;
        end
    end

    always @(*) begin
        rx_sync = ff2;
    end

endmodule


/////////////////////// RX START DETECTOR ///////////////////////

module start_bit_detector (
    input clk,
    input rst,
    input rx_sync,
    output reg start_detect
);

    reg prev_rx;

    always @(posedge clk) begin
        if (rst) begin
            prev_rx <= 1'b1;
            start_detect <= 1'b0;
        end
        else begin
            start_detect <= 0;

            if (!rx_sync && prev_rx)
                start_detect <= 1;

            prev_rx <= rx_sync;
        end
    end

endmodule


/////////////////////// RX BAUD GENERATOR ///////////////////////

module baud_gen #(
    parameter CLK_FREQ = 50000000,
    parameter BAUD_RATE = 9600
)
(
    input clk,
    input rst,
    input baud_en,
    input baud_restart,
    output reg baud_tick,
    output reg half_tick
);

    localparam DIVIDER = CLK_FREQ / BAUD_RATE;

    localparam CNT_WIDTH = $clog2(DIVIDER);

    reg [CNT_WIDTH-1:0] count;

    always @(posedge clk) begin
        if (rst) begin
            count <= 0;
            baud_tick <= 0;
            half_tick <= 0;
        end
        else begin
            baud_tick <= 0;
            half_tick <= 0;

            if (baud_restart)
                count <= 0;

            else if (baud_en) begin
                if (count == (DIVIDER/2)-1)
                    half_tick <= 1;

                if (count == DIVIDER-1) begin
                    count <= 0;
                    baud_tick <= 1;
                end
                else
                    count <= count + 1'b1;
            end
        end
    end

endmodule


/////////////////////// RX BIT COUNTER ///////////////////////

module bit_counter(
    input clk,
    input rst,
    input bit_cnt_en,
    output reg [2:0] bit_count,
    output wire bit_done
);

    always @(posedge clk) begin
        if (rst)
            bit_count <= 3'd0;
        else if (bit_cnt_en) begin
            if (bit_count == 3'd7)
                bit_count <= 3'd0;
            else
                bit_count <= bit_count + 1'b1;
        end
    end

    assign bit_done = (bit_count == 3'd7);

endmodule


/////////////////////// RX SHIFT REGISTER ///////////////////////

module shift_reg (
    input clk,
    input rst,
    input shift_en,
    input rx_sync,
    output reg [7:0] data_out
);

    always @(posedge clk) begin
        if (rst)
            data_out <= 0;
        else if (shift_en)
            data_out <= {rx_sync, data_out[7:1]};
    end

endmodule


/////////////////////// RX PARITY CHECKER ///////////////////////

module parity_checker (
    input [7:0] data_out,
    input parity_rx,
    input parity_check,
    output reg parity_error
);

    always @(*) begin
        if (parity_check)
            parity_error = ((^data_out) != parity_rx);
        else
            parity_error = 0;
    end

endmodule


/////////////////////// RX FSM ///////////////////////

module uart_fsm (
    input clk,
    input rst,
    input rx_sync,
    input start_detect,
    input baud_tick,
    input half_tick,
    input bit_done,
    input parity_en,
    input parity_rx,

    output reg baud_en,
    output reg baud_restart,
    output reg shift_en,
    output reg bit_cnt_en,
    output reg parity_check,
    output reg data_valid
);

    localparam IDLE   = 3'd0;
    localparam START  = 3'd1;
    localparam DATA   = 3'd2;
    localparam PARITY = 3'd3;
    localparam STOP   = 3'd4;
    localparam DONE   = 3'd5;

    reg [2:0] state, next_state;

    always @(posedge clk) begin
        if (rst)
            state <= IDLE;
        else
            state <= next_state;
    end

    always @(*) begin
        next_state = state;

        case (state)
            IDLE:
                if (start_detect)
                    next_state = START;

            START:
                if (half_tick && !rx_sync)
                    next_state = DATA;

            DATA:
                if (baud_tick && bit_done) begin
                    if (parity_en)
                        next_state = PARITY;
                    else
                        next_state = STOP;
                end

            PARITY:
                if (baud_tick)
                    next_state = STOP;

            STOP:
                if (baud_tick)
                    next_state = DONE;

            DONE:
                next_state = IDLE;

            default:
                next_state = IDLE;
        endcase
    end

    always @(*) begin
        baud_en = 0;
        baud_restart = 0;
        shift_en = 0;
        bit_cnt_en = 0;
        parity_check = 0;
        data_valid = 0;

        case (state)
            IDLE: begin
                if (start_detect)
                    baud_restart = 1;
            end

            START: begin
                baud_en = 1;
                if (half_tick && !rx_sync)
                    baud_restart = 1;
            end

            DATA: begin
                baud_en = 1;
                if (baud_tick) begin
                    shift_en = 1;
                    bit_cnt_en = 1;
                end
            end

            PARITY: begin
                baud_en = 1;
                if (baud_tick)
                    parity_check = 1;
            end

            STOP: begin
                baud_en = 1;
            end

            DONE: begin
                data_valid = 1;
            end

            default: begin
                baud_en = 0;
            end
        endcase
    end

endmodule


/////////////////////// RX TOP ///////////////////////

module uart_rx_top #(
    parameter CLK_FREQ = 50000000,
    parameter BAUD_RATE = 9600
)
(
    input wire clk,
    input wire rst,
    input wire rx,
    input wire parity_en,
    output wire [7:0] data_out,
    output wire data_valid,
    output wire parity_error
);

    wire rx_sync;
    wire start_detect;
    wire baud_tick;
    wire half_tick;
    wire baud_en;
    wire baud_restart;
    wire shift_en;
    wire bit_cnt_en;
    wire bit_done;
    wire parity_check;
    wire [2:0] bit_count;
    wire parity_rx;

    synchronizer sync_inst(
        .clk(clk),
        .rst(rst),
        .rx(rx),
        .rx_sync(rx_sync)
    );

    start_bit_detector start_inst(
        .clk(clk),
        .rst(rst),
        .rx_sync(rx_sync),
        .start_detect(start_detect)
    );

    baud_gen #(
        .CLK_FREQ(CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) baud_inst(
        .clk(clk),
        .rst(rst),
        .baud_en(baud_en),
        .baud_restart(baud_restart),
        .baud_tick(baud_tick),
        .half_tick(half_tick)
    );

    bit_counter count_inst(
        .clk(clk),
        .rst(rst),
        .bit_cnt_en(bit_cnt_en),
        .bit_count(bit_count),
        .bit_done(bit_done)
    );

    shift_reg shift_inst(
        .clk(clk),
        .rst(rst),
        .shift_en(shift_en),
        .rx_sync(rx_sync),
        .data_out(data_out)
    );

    parity_checker parity_inst(
        .data_out(data_out),
        .parity_rx(parity_rx),
        .parity_check(parity_check),
        .parity_error(parity_error)
    );

    uart_fsm fsm_inst(
        .clk(clk),
        .rst(rst),
        .rx_sync(rx_sync),
        .start_detect(start_detect),
        .baud_tick(baud_tick),
        .half_tick(half_tick),
        .bit_done(bit_done),
        .parity_en(parity_en),
        .parity_rx(parity_rx),
        .baud_en(baud_en),
        .baud_restart(baud_restart),
        .shift_en(shift_en),
        .bit_cnt_en(bit_cnt_en),
        .parity_check(parity_check),
        .data_valid(data_valid)
    );

    assign parity_rx = rx_sync;

endmodule


/////////////////////// UART LOOPBACK TOP ///////////////////////

module uart_loopback_top #(
    parameter W = 8,
    parameter CLK_FREQ = 50000000,
    parameter BAUD_RATE = 9600
)
(
    input wire clk,
    input wire rst,
    input wire tx_start,
    input wire [W-1:0] data_in,
    input wire parity_en,

    output wire tx_serial,
    output wire [7:0] rx_data,
    output wire rx_data_valid,
    output wire rx_parity_error
);

    wire serial_line;

    uart_tx_top #(.W(W)) TX_INST(
        .clk(clk),
        .rst(rst),
        .tx_start(tx_start),
        .data_in(data_in),
        .tx(serial_line)
    );

    uart_rx_top #(
        .CLK_FREQ(CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) RX_INST(
        .clk(clk),
        .rst(rst),
        .rx(serial_line),
        .parity_en(parity_en),
        .data_out(rx_data),
        .data_valid(rx_data_valid),
        .parity_error(rx_parity_error)
    );

    assign tx_serial = serial_line;

endmodule
