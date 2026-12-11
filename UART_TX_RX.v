module UART_TOP(
    input        clk,
    input        rst,     
    input        rx_in,     
    output       tx_out,    
    output [3:0] LED
);

    wire [7:0] rx_data;
    wire       rx_done;
    wire       tx_start;
    wire [3:0] tx_led;    
    wire [13:0] baud_count;  

    reg rx_sync1, rx_sync2;
    always @(posedge clk) begin
        rx_sync1 <= rx_in;
        rx_sync2 <= rx_sync1;
    end

    assign tx_start = rx_done;

    UART_RX Receiving (
        .clk      (clk),
        .rst      (rst),
        .rx_start (rx_sync2),
        .rx_data  (rx_data),
        .LED      (LED),
        .rx_done  (rx_done)
    );

    UART_TX Sending (
        .clk        (clk),
        .rst        (rst),
        .tx_start   (tx_start),
        .data_in    (rx_data),
        .data_out   (tx_out),
        .LED        (tx_led),
        .baud_count (baud_count)
    );


endmodule
