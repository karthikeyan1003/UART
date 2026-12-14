module UART_TOP (
    input  wire clk,
    input  wire rst,
    input  wire rx,
    input  wire sw0,
    output wire tx,
    output reg  [3:0] LED
);

    localparam [23:0] KEY  = "KEY";
    localparam [31:0] LOCK = "LOCK";

    wire [7:0] rx_data;
    wire rx_valid;
    reg [7:0] tx_data;
    reg tx_start;
    wire tx_busy;

    UART_RX u_rx (
        .clk(clk),
        .rst(rst),
        .rx(rx),
        .rx_data(rx_data),
        .rx_valid(rx_valid)
    );

    UART_TX u_tx (
        .clk(clk),
        .rst(rst),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .tx_busy(tx_busy),
        .tx(tx)
    );

    reg [149:0] data_store;
    reg [7:0] used_bits;

    always @(posedge clk or negedge rst) begin
        if (~rst) begin
            data_store <= 150'd0;
            used_bits  <= 8'd0;
        end
        else begin
            if (rx_valid && (used_bits <= 8'd142)) begin
                data_store <= {data_store[141:0], rx_data};
                used_bits <= used_bits + 8'd8;
            end
        end
    end    
    
    wire [7:0] remaining_bits;

    assign remaining_bits = 8'd150 - used_bits;

    wire [7:0] hundreds;
    wire [7:0] tens;
    wire [7:0] ones;

    assign hundreds = remaining_bits / 100;
    assign tens = (remaining_bits % 100) / 10;
    assign ones = remaining_bits % 10;
    
    reg [31:0] history;

    always @(posedge clk or negedge rst) begin
        if (~rst) begin
            history <= 32'd0;
            LED[3] <= 1'b0;
        end
        else if (rx_valid) begin
            history <= {history[23:0], rx_data};
            if ({history[15:0], rx_data} == KEY)
                LED[3] <= 1'b1;
            else if ({history[23:0], rx_data} == LOCK)
                LED[3] <= 1'b0;
        end
    end

    reg s1, s2, s3;

    always @(posedge clk or negedge rst) begin
        if (~rst) begin
            s1 <= 1'b0;
            s2 <= 1'b0;
            s3 <= 1'b0;
        end
        else begin
            s1 <= sw0;
            s2 <= s1;
            s3 <= s2;
        end
    end

    wire sw_rise = s2 & ~s3;
    
    localparam IDLE = 0,
               C_R  = 1,
               C_E  = 2,
               C_M  = 3,
               C_EQ = 4,
               C_H  = 5,
               C_T  = 6,
               C_O  = 7,
               C_CR = 8,
               C_LF = 9;

    reg [3:0] state;
    reg [3:0] next_state;
    reg [7:0] tx_character;
    reg wait_busy;

    always @(*) begin
        case (state)

            C_R: begin
                tx_character = "R";
                next_state = C_E;
            end

            C_E: begin
                tx_character = "E";
                next_state = C_M;
            end

            C_M: begin
                tx_character = "M";
                next_state = C_EQ;
            end

            C_EQ: begin
                tx_character = "=";
                next_state = C_H;
            end

            C_H: begin
                tx_character = 8'h30 + hundreds;
                next_state = C_T;
            end

            C_T: begin
                tx_character = 8'h30 + tens;
                next_state = C_O;
            end

            C_O: begin
                tx_character = 8'h30 + ones;
                next_state = C_CR;
            end

            C_CR: begin
                tx_character = 8'h0D;
                next_state = C_LF;
            end
            
            C_LF: begin
                tx_character = 8'h0A;
                next_state = IDLE;
            end
            default: begin
                tx_character = 8'h00;
                next_state = IDLE;
            end
        endcase
    end
    always @(posedge clk or negedge rst) begin
        if (~rst) begin
            state     <= IDLE;
            tx_data   <= 8'd0;
            tx_start  <= 1'b0;
            wait_busy <= 1'b0;
        end
        else begin
            tx_start <= 1'b0;
            if (state == IDLE) begin
                if (sw_rise)
                    state <= C_R;
            end
            else begin
                if (!tx_busy && !wait_busy) begin
                    tx_data <= tx_character;
                    tx_start <= 1'b1;
                    wait_busy <= 1'b1;
                end
                else if (wait_busy && tx_busy) begin
                    wait_busy <= 1'b0;
                    state <= next_state;
                end
            end
        end
    end
    always @(posedge clk or negedge rst) begin

        if (~rst) begin
            LED[0] <= 1'b0;
            LED[1] <= 1'b0;
            LED[2] <= 1'b0;
        end
        else begin
            LED[0] <= rx_valid;
            if (tx_start)
                LED[1] <= 1'b1;
            else if (tx_busy)
                LED[1] <= 1'b1;
            else
                LED[1] <= 1'b0;
            if (used_bits >= 8'd144)
                LED[2] <= 1'b1;
            else
                LED[2] <= 1'b0;

        end
    end

endmodule
