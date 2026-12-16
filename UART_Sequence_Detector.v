module UART_sequence_detector (
    input  wire clk,
    input  wire rst,    
    input  wire rx_start,   
    input  wire sw0,        
    output wire tx_out,
    output wire [3:0] LED
);

localparam [23:0] KEY  = 24'h4B4559;   
localparam [31:0] LOCK = 32'h4C4F434B; 

reg [23:0] key_shift;
reg [31:0] lock_shift;
reg [3:0] led_reg;

assign LED = led_reg;

wire [7:0] rx_data;
wire rx_done;

reg  [7:0] tx_data;
reg        tx_start_reg;
wire       tx_done;
wire [3:0] led_1;
wire [13:0] baud_count;
wire [3:0] rx_led;


UART_TX Sending (
    clk,
    rst,
    tx_start_reg,
    tx_data,
    tx_out,
    tx_done,
    led_1,
    baud_count
);

UART_RX Receiving (
    clk,
    rst,
    rx_start,
    rx_data,
    rx_led,
    rx_done
);

reg [7:0] data_store [0:149];
reg [7:0] data_len;
reg data_loaded;
reg [7:0] line_buf [0:149];

reg [7:0] line_len;

integer i;
reg [7:0] search_word [0:15];
reg [4:0] search_len;
reg search_valid;
reg sw_meta;
reg sw_sync;
reg sw_stable;
reg sw_prev;
reg [21:0] sw_count;

wire sw_event;

assign sw_event = sw_stable & ~sw_prev;

reg [7:0] occurrence_count;
reg [7:0] hundreds;
reg [7:0] tens;
reg [7:0] ones;
reg [7:0] scan_index;
reg [4:0] match_index;
reg [1:0] scan_state;

localparam SCAN_IDLE  = 2'b00;
localparam SCAN_FIND  = 2'b01;
localparam SCAN_MATCH = 2'b10;
reg [2:0] tx_state;

localparam TX_IDLE     = 3'b000;
localparam TX_PREFIX   = 3'b001;
localparam TX_HUNDRED  = 3'b010;
localparam TX_TENS     = 3'b011;
localparam TX_ONES     = 3'b100;
localparam TX_CR       = 3'b101;
localparam TX_LF       = 3'b110;

reg [3:0] tx_index;
reg tx_waiting;

always @(posedge clk)
begin

    if (~rst)
    begin
        tx_data      <= 0;
        tx_start_reg <= 0;
        key_shift  <= 0;
        lock_shift <= 0;
        led_reg <= 0;
        data_len    <= 0;
        data_loaded <= 0;
        line_len <= 0;
        search_len   <= 0;
        search_valid <= 0;
        occurrence_count <= 0;
        hundreds <= 0;
        tens     <= 0;
        ones     <= 0;
        scan_index  <= 0;
        match_index <= 0;
        scan_state <= SCAN_IDLE;
        tx_state   <= TX_IDLE;
        tx_index   <= 0;
        tx_waiting <= 0;
        sw_meta   <= 0;
        sw_sync   <= 0;
        sw_stable <= 0;
        sw_prev   <= 0;
        sw_count  <= 0;

        for (i = 0; i < 150; i = i + 1)
        begin
            data_store[i] <= 0;
            line_buf[i]   <= 0;
        end
        for (i = 0; i < 16; i = i + 1)
        begin
            search_word[i] <= 0;
        end
    end

    else
    begin
        tx_start_reg <= 0;
        sw_meta <= sw0;
        sw_sync <= sw_meta;

        sw_prev <= sw_stable;

        if (sw_sync == sw_stable)
        begin
            sw_count <= 0;
        end

        else if (sw_count == 22'd2499999)
        begin
            sw_stable <= sw_sync;
            sw_count  <= 0;
        end

        else
        begin
            sw_count <= sw_count + 1;
        end
        if (rx_done)
        begin
            key_shift <= {key_shift[15:0], rx_data};

            if ({key_shift[15:0], rx_data} == KEY)
            begin
                led_reg[3] <= 1'b1;
            end
            lock_shift <= {lock_shift[23:0], rx_data};
            if ({lock_shift[23:0], rx_data} == LOCK)
            begin
                led_reg[3] <= 1'b0;
            end

            if (rx_data == 8'h0D || rx_data == 8'h0A)
            begin
                if (line_len != 0)
                begin
                    if (
                        line_len >= 8 &&
                        line_buf[0] == "S" &&
                        line_buf[1] == "E" &&
                        line_buf[2] == "A" &&
                        line_buf[3] == "R" &&
                        line_buf[4] == "C" &&
                        line_buf[5] == "H" &&
                        line_buf[6] == ":"
                    )
                    begin
                        if (line_len > 7)
                        begin
                            if (line_len - 7 > 16)
                                search_len <= 16;
                            else
                                search_len <= line_len - 7;
                            for (i = 0; i < 16; i = i + 1)
                            begin
                                if (i < line_len - 7)
                                    search_word[i] <= line_buf[i+7];
                            end
                            search_valid <= 1'b1;
                        end
                    end
                    else if (!data_loaded)
                    begin
                        if (!(
                            (line_len == 3 &&
                             line_buf[0] == KEY[23:16] &&
                             line_buf[1] == KEY[15:8] &&
                             line_buf[2] == KEY[7:0])
                            ||
                            (line_len == 4 &&
                             line_buf[0] == LOCK[31:24] &&
                             line_buf[1] == LOCK[23:16] &&
                             line_buf[2] == LOCK[15:8] &&
                             line_buf[3] == LOCK[7:0])
                        ))
                        begin
                            for (i = 0; i < 150; i = i + 1)
                            begin
                                if (i < line_len)
                                    data_store[i] <= line_buf[i];
                            end
                            data_len    <= line_len;
                            data_loaded <= 1'b1;
                        end
                    end
                end
                line_len <= 0;
            end
            else
            begin
                if (line_len < 150)
                begin
                    line_buf[line_len] <= rx_data;
                    line_len <= line_len + 1;
                end
            end
        end
        if (sw_event &&
            data_loaded &&
            search_valid &&
            search_len != 0 &&
            scan_state == SCAN_IDLE &&
            tx_state == TX_IDLE)
        begin
            occurrence_count <= 0;
            scan_index  <= 0;
            match_index <= 0;
            scan_state <= SCAN_FIND;
        end
        case (scan_state)
        SCAN_IDLE:
        begin

        end
        SCAN_FIND:
        begin
            if (scan_index >= data_len)
            begin
                hundreds <= occurrence_count / 100;
                tens     <= (occurrence_count % 100) / 10;
                ones     <= occurrence_count % 10;
                scan_state <= SCAN_IDLE;
                tx_state   <= TX_PREFIX;
                tx_index   <= 0;
                tx_waiting <= 0;
            end
            else if (data_store[scan_index] == search_word[0])
            begin
                if (scan_index == 0)
                begin

                    match_index <= 1;
                    scan_state  <= SCAN_MATCH;

                end
                else if (
                    data_store[scan_index-1] == 8'h20 ||
                    data_store[scan_index-1] == 8'h09 ||
                    data_store[scan_index-1] == 8'h2C ||
                    data_store[scan_index-1] == 8'h2E ||
                    data_store[scan_index-1] == 8'h21 ||
                    data_store[scan_index-1] == 8'h3F
                )
                begin
                    match_index <= 1;
                    scan_state  <= SCAN_MATCH;
                end
                else
                begin
                    scan_index <= scan_index + 1;
                end
            end
            else
            begin
                scan_index <= scan_index + 1;
            end
        end
        SCAN_MATCH:
        begin
            if (match_index < search_len)
            begin
                if (
                    (scan_index + match_index < data_len) &&
                    (data_store[scan_index + match_index] ==
                     search_word[match_index])
                )
                begin
                    match_index <= match_index + 1;
                end
                else
                begin
                    scan_index <= scan_index + 1;
                    match_index <= 0;
                    scan_state <= SCAN_FIND;
                end
            end
            else
            begin
                if (scan_index + search_len >= data_len)
                begin

                    occurrence_count <= occurrence_count + 1;

                    scan_index <= scan_index + search_len;

                end

                else if (
                    data_store[scan_index + search_len] == 8'h20 ||
                    data_store[scan_index + search_len] == 8'h09 ||
                    data_store[scan_index + search_len] == 8'h2C ||
                    data_store[scan_index + search_len] == 8'h2E ||
                    data_store[scan_index + search_len] == 8'h21 ||
                    data_store[scan_index + search_len] == 8'h3F
                )
                begin

                    occurrence_count <= occurrence_count + 1;

                    scan_index <= scan_index + search_len;

                end

                else
                begin

                    scan_index <= scan_index + 1;

                end

                match_index <= 0;
                scan_state <= SCAN_FIND;

            end

        end

        default:
        begin
            scan_state <= SCAN_IDLE;
        end

        endcase

        case (tx_state)

        TX_IDLE:
        begin
            tx_waiting <= 0;
        end
        
        TX_PREFIX:
        begin

            if (!tx_waiting)
            begin

                case (tx_index)

                    0: tx_data <= "C";
                    1: tx_data <= "O";
                    2: tx_data <= "U";
                    3: tx_data <= "N";
                    4: tx_data <= "T";
                    5: tx_data <= " ";
                    6: tx_data <= "=";
                    7: tx_data <= " ";

                    default: tx_data <= " ";

                endcase

                tx_start_reg <= 1;
                tx_waiting   <= 1;

            end

            else if (tx_done)
            begin

                tx_waiting <= 0;

                if (tx_index == 7)
                begin
                    tx_state <= TX_HUNDRED;
                end

                else
                begin
                    tx_index <= tx_index + 1;
                end

            end

        end

        TX_HUNDRED:
        begin

            if (!tx_waiting)
            begin

                tx_data      <= hundreds + 8'd48;
                tx_start_reg <= 1;
                tx_waiting   <= 1;

            end

            else if (tx_done)
            begin

                tx_waiting <= 0;
                tx_state   <= TX_TENS;

            end

        end

        TX_TENS:
        begin

            if (!tx_waiting)
            begin

                tx_data      <= tens + 8'd48;
                tx_start_reg <= 1;
                tx_waiting   <= 1;

            end

            else if (tx_done)
            begin

                tx_waiting <= 0;
                tx_state   <= TX_ONES;

            end

        end

        TX_ONES:
        begin

            if (!tx_waiting)
            begin

                tx_data      <= ones + 8'd48;
                tx_start_reg <= 1;
                tx_waiting   <= 1;

            end

            else if (tx_done)
            begin

                tx_waiting <= 0;
                tx_state   <= TX_CR;

            end

        end

        TX_CR:
        begin

            if (!tx_waiting)
            begin

                tx_data      <= 8'h0D;
                tx_start_reg <= 1;
                tx_waiting   <= 1;

            end

            else if (tx_done)
            begin

                tx_waiting <= 0;
                tx_state   <= TX_LF;

            end

        end

        TX_LF:
        begin
            if (!tx_waiting)
            begin

                tx_data      <= 8'h0A;
                tx_start_reg <= 1;
                tx_waiting   <= 1;

            end
            else if (tx_done)
            begin
                tx_waiting <= 0;
                tx_state   <= TX_IDLE;
            end
        end
        default:
        begin
            tx_state <= TX_IDLE;
        end
        endcase
    end
end
endmodule
