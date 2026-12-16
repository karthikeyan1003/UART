module UART_RX (
    input wire clk,
    input wire rst,
    input wire rx_start,
    output reg [7:0] rx_data,
    output reg [3:0] LED,
    output reg rx_done
);

reg [13:0] baud_counter;
reg [3:0] bit_count;
reg rx_meta;
reg rx_sync;
reg [2:0] state;

localparam IDLE  = 3'b000;
localparam START = 3'b001;
localparam DATA  = 3'b010;
localparam STOP  = 3'b011;

always @(posedge clk)
begin
    if (~rst)
    begin
        rx_meta      <= 1'b1;
        rx_sync      <= 1'b1;
        rx_data      <= 0;
        LED          <= 0;
        rx_done      <= 0;
        baud_counter <= 0;
        bit_count    <= 0;
        state <= IDLE;
    end

    else
    begin
        rx_meta <= rx_start;
        rx_sync <= rx_meta;
        rx_done <= 1'b0;
        case (state)
        IDLE:
        begin
            baud_counter <= 0;
            bit_count <= 0;
            if (rx_sync == 1'b0)
            begin
                state <= START;
            end
        end

        START:
        begin
            if (baud_counter == 542)
            begin
                baud_counter <= 0;
                if (rx_sync == 1'b0)
                    state <= DATA;
                else
                    state <= IDLE;
            end
            else
                baud_counter <= baud_counter + 1;
        end

        DATA:
        begin
            if (baud_counter == 1084)
            begin
                baud_counter <= 0;
                rx_data[bit_count] <= rx_sync;
                if (bit_count == 7)
                begin
                    bit_count <= 0;
                    state <= STOP;
                end
                else
                    bit_count <= bit_count + 1;
            end
            else
                baud_counter <= baud_counter + 1;
        end

        STOP:
        begin
            if (baud_counter == 1084)
            begin
                baud_counter <= 0;
                rx_done <= 1'b1;
                LED <= rx_data[3:0];
                state <= IDLE;
            end
            else
                baud_counter <= baud_counter + 1;
        end
        default:
            state <= IDLE;

        endcase
    end
end
endmodule
