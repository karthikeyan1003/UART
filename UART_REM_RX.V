module UART_RX (
    input wire clk,
    input wire rst,
    input wire rx,
    output reg [7:0] rx_data,
    output reg rx_valid
);

    localparam IDLE  = 2'b00,
               START = 2'b01,
               DATA  = 2'b10,
               STOP  = 2'b11;

    reg [1:0] state;
    reg [10:0] baud_counter;
    reg [2:0] bit_count;

    reg rx_sync1;
    reg rx_sync2;
    always @(posedge clk or negedge rst) begin
        if (~rst) begin
            rx_sync1 <= 1'b1;
            rx_sync2 <= 1'b1;
        end
        else begin
            rx_sync1 <= rx;
            rx_sync2 <= rx_sync1;
        end
    end
    always @(posedge clk or negedge rst) begin
        if (~rst) begin
            state        <= IDLE;
            baud_counter <= 0;
            bit_count    <= 0;
            rx_data      <= 8'd0;
            rx_valid     <= 1'b0;
        end
        else begin
            rx_valid <= 1'b0;
            case (state)
                IDLE: begin
                    baud_counter <= 0;
                    bit_count <= 0;
                    if (rx_sync2 == 1'b0) begin
                        state <= START;
                    end
                end
                START: begin
                    if (baud_counter == 542) begin
                        baud_counter <= 0;
                        if (rx_sync2 == 1'b0) begin
                            state <= DATA;
                        end
                        else begin
                            state <= IDLE;
                        end
                    end
                    else begin
                        baud_counter <= baud_counter + 1'b1;
                    end
                end
                DATA: begin
                    if (baud_counter == 1084) begin
                        baud_counter <= 0;
                        rx_data <= {rx_sync2, rx_data[7:1]};
                        if (bit_count == 3'd7) begin
                            state <= STOP;
                        end
                        else begin
                            bit_count <= bit_count + 1'b1;
                        end
                    end
                    else begin
                        baud_counter <= baud_counter + 1'b1;
                    end
                end
                STOP: begin
                    if (baud_counter == 1084) begin
                        baud_counter <= 0;
                        if (rx_sync2 == 1'b1) begin
                            rx_valid <= 1'b1;
                        end
                        state <= IDLE;
                    end
                    else begin
                        baud_counter <= baud_counter + 1'b1;
                    end
                end
                default: begin
                    state <= IDLE;
                end
            endcase
        end
    end
endmodule
