module UART_TX (
    input wire clk,
    input wire rst,
    input wire tx_start,
    input wire [7:0] tx_data,
    output reg tx_out,
    output reg tx_done,
    output reg [3:0] led_1,
    output wire [13:0] baud_count
);

reg [13:0] baud_counter;
reg [3:0] bit_count;
reg [7:0] data_reg;

reg [2:0] state;

localparam IDLE  = 3'b000;
localparam START = 3'b001;
localparam DATA  = 3'b010;
localparam STOP  = 3'b011;

assign baud_count = baud_counter;

always @(posedge clk)
begin

    if (~rst)
    begin
        tx_out       <= 1'b1;
        tx_done      <= 1'b0;
        baud_counter <= 0;
        bit_count    <= 0;
        data_reg     <= 0;
        state        <= IDLE;
        led_1        <= 0;
    end

    else
    begin
        tx_done <= 1'b0;
        case (state)
        IDLE:
        begin
            tx_out       <= 1'b1;
            baud_counter <= 0;
            bit_count    <= 0;
            if (tx_start)
            begin
                data_reg <= tx_data;
                state    <= START;
            end
        end

        START:
        begin
            tx_out <= 1'b0;
            if (baud_counter == 1084)
            begin
                baud_counter <= 0;
                state <= DATA;
            end

            else
                baud_counter <= baud_counter + 1;

        end

        DATA:
        begin
            tx_out <= data_reg[bit_count];
            if (baud_counter == 1084)
            begin

                baud_counter <= 0;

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
            tx_out <= 1'b1;
            if (baud_counter == 1084)
            begin
                baud_counter <= 0;
                tx_done <= 1'b1;
                led_1 <= data_reg[3:0];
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
