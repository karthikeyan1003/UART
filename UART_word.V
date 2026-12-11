module UART_TX(
    input clk,
    input rst,
    output reg LED,
    output reg uart_tx
);

parameter LOAD  = 3'b000,
          START = 3'b001,
          DATA  = 3'b010,
          STOP  = 3'b011,
          DELAY = 3'b100;

reg [2:0] state;

reg [10:0] baud_counter;
reg [26:0] delay_counter;

reg [7:0] tx_byte;
reg [2:0] bit_count;

reg [5:0] char_index;
reg [2:0] repeat_count;

reg message_select;


always @(posedge clk)
begin
    if(!rst)
    begin
        state <= LOAD;
        uart_tx <= 1'b1;

        baud_counter <= 0;
        delay_counter <= 0;

        tx_byte <= 0;
        bit_count <= 0;

        char_index <= 0;
        repeat_count <= 0;

        message_select <= 0;

        LED <= 1;
    end

    else
    begin
        case(state)

        LOAD:
        begin
            if(message_select == 0)
            begin
                case(char_index)
                    0:  tx_byte <= "J";
                    1:  tx_byte <= "E";
                    2:  tx_byte <= "A";
                    3:  tx_byte <= "N";
                    4:  tx_byte <= "U";
                    5:  tx_byte <= "V";
                    6:  tx_byte <= "S";
                    7:  tx_byte <= " ";
                    8:  tx_byte <= "P";
                    9:  tx_byte <= "V";
                    10: tx_byte <= "T";
                    11: tx_byte <= " ";
                    12: tx_byte <= "L";
                    13: tx_byte <= "T";
                    14: tx_byte <= "D";

                    15: tx_byte <= 8'h0D; 
                    16: tx_byte <= 8'h0A; 

                    default: tx_byte <= 8'h00;
                endcase
            end

            else
            begin
                case(char_index)
                    0:  tx_byte <= "K";
                    1:  tx_byte <= "a";
                    2:  tx_byte <= "r";
                    3:  tx_byte <= "t";
                    4:  tx_byte <= "h";
                    5:  tx_byte <= "i";
                    6:  tx_byte <= "k";
                    7:  tx_byte <= "e";
                    8:  tx_byte <= "y";
                    9:  tx_byte <= "a";
                    10: tx_byte <= "n";
                    11: tx_byte <= " ";
                    12: tx_byte <= "A";
                    13: tx_byte <= " ";
                    14: tx_byte <= "R";
                    15: tx_byte <= "T";
                    16: tx_byte <= "L";
                    17: tx_byte <= " ";
                    18: tx_byte <= "i";
                    19: tx_byte <= "n";
                    20: tx_byte <= "t";
                    21: tx_byte <= "e";
                    22: tx_byte <= "r";
                    23: tx_byte <= "n";

                    24: tx_byte <= 8'h0D;
                    25: tx_byte <= 8'h0A;   

                    default: tx_byte <= 8'h00;
                endcase
            end

            baud_counter <= 0;
            bit_count <= 0;

            state <= START;
        end

        START:
        begin
            uart_tx <= 0;

            if(baud_counter == 1084)
            begin
                baud_counter <= 0;
                state <= DATA;
            end
            else
                baud_counter <= baud_counter + 1;
        end
        
        DATA:
        begin
            uart_tx <= tx_byte[0];

            if(baud_counter == 1084)
            begin
                baud_counter <= 0;

                tx_byte <= tx_byte >> 1;

                if(bit_count == 7)
                    state <= STOP;
                else
                    bit_count <= bit_count + 1;
            end
            else
                baud_counter <= baud_counter + 1;
        end

        STOP:
        begin
            uart_tx <= 1;

            if(baud_counter == 1084)
            begin
                baud_counter <= 0;

                if(message_select == 0)
                begin
                    if(char_index == 16)
                    begin
                        delay_counter <= 0;
                        state <= DELAY;
                    end
                    else
                    begin
                        char_index <= char_index + 1;
                        state <= LOAD;
                    end
                end

                else
                begin
                    if(char_index == 25)
                    begin
                        delay_counter <= 0;
                        state <= DELAY;
                    end
                    else
                    begin
                        char_index <= char_index + 1;
                        state <= LOAD;
                    end
                end
            end
            else
                baud_counter <= baud_counter + 1;
        end

        DELAY:
        begin
            uart_tx <= 1;
            LED <= 0;

            if(delay_counter == 124999999)
            begin
                delay_counter <= 0;
                char_index <= 0;

                LED <= 1;

                if(repeat_count == 4)
                begin
                    repeat_count <= 0;
                    message_select <= ~message_select;
                end
                else
                    repeat_count <= repeat_count + 1;

                state <= LOAD;
            end
            else
            begin
                delay_counter <= delay_counter + 1;
            end
        end


        default:
        begin
            state <= LOAD;
        end

        endcase
    end
end

endmodule
