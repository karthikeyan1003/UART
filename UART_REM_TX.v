module UART_TX (
    input wire clk,
    input wire rst,
    input wire tx_start,
    input wire [7:0] tx_data,
    output reg tx_busy,
    output reg tx
);

    localparam IDLE  = 2'b00,
               START = 2'b01,
               DATA  = 2'b10,
               STOP  = 2'b11;

    reg [1:0] state;
    reg [10:0] baud_counter;
    reg [2:0] bit_count;
    reg [7:0] data_reg;

    always @(posedge clk or negedge rst) begin
        if (~rst) begin
            state        <= IDLE;
            baud_counter <= 0;
            bit_count    <= 0;
            data_reg     <= 0;
            tx           <= 1'b1;
            tx_busy      <= 1'b0;
        end
        else begin
            case (state)
                IDLE: begin
                    tx <= 1'b1;
                    tx_busy <= 1'b0;
                    baud_counter <= 0;
                    bit_count <= 0;
                    if (tx_start) begin
                        data_reg <= tx_data;
                        tx_busy <= 1'b1;
                        tx <= 1'b0;
                        state <= START;
                    end
                end
                START: begin
                    if (baud_counter == 1084) begin
                        baud_counter <= 0;
                        tx <= data_reg[0];
                        state <= DATA;
                    end
                    else begin
                        baud_counter <= baud_counter + 1'b1;
                    end
                end
                DATA: begin
                    if (baud_counter == 1084) begin
                        baud_counter <= 0;
                        if (bit_count == 3'd7) begin
                            tx <= 1'b1;
                            state <= STOP;
                        end
                        else begin
                            bit_count <= bit_count + 1'b1;
                            tx <= data_reg[bit_count + 1'b1];
                        end
                    end
                    else begin
                        baud_counter <= baud_counter + 1'b1;
                    end
                end
                STOP: begin
                    if (baud_counter == 1084) begin
                        baud_counter <= 0;
                        tx <= 1'b1;
                        tx_busy <= 1'b0;
                        state <= IDLE;
                    end
                    else begin
                        baud_counter <= baud_counter + 1'b1;
                    end
                end
                default: begin
                    state <= IDLE;
                    tx <= 1'b1;
                    tx_busy <= 1'b0;
                end
            endcase
        end
    end
endmodule
