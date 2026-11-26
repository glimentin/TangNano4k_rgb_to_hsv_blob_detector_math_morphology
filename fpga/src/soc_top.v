// Cortex-M3 / blob-detector integration.
// The M3 SPI master is connected internally to spi_blob_regs; it does not use
// FPGA pins.  Results written by blob_detector are mirrored into a dual-port
// result store, so they can be fetched by the M3 without contending for PSRAM.
module soc_top (
    input        sys_clk_i,
    input result_clk_i,
    input        sys_rst_n_i,
    input wire result_we,
    input wire [9:0] result_waddr,
    input wire [31:0] result_wdata,
    output       uart_tx_m,
    input       uart_rx_m
    
);
    wire [15:0] gpio;
    wire        pclk;
    wire        preset_n;
    wire        penable;
    wire [7:0]  paddr;
    wire        pwrite;
    wire [31:0] pwdata;
    wire [3:0]  pstrb;
    wire [2:0]  pprot;
    wire        psel1;
    wire [31:0] prdata1;
    wire        pready1;

	Gowin_EMPU_Top EMPU_SocTop(
		.sys_clk(sys_clk_i), //input sys_clk
		.gpio(gpio), //inout [15:0] gpio
		.uart0_rxd(uart_rx_m), //input uart0_rxd
		.uart0_txd(uart_tx_m), //output uart0_txd
		.master_pclk(pclk), //output master_pclk
		.master_prst(preset_n), //output master_prst
		.master_penable(penable), //output master_penable
		.master_paddr(paddr), //output [7:0] master_paddr
		.master_pwrite(pwrite), //output master_pwrite
		.master_pwdata(pwdata), //output [31:0] master_pwdata
		.master_pstrb(pstrb), //output [3:0] master_pstrb
		.master_pprot(pprot), //output [2:0] master_pprot
		.master_psel1(psel1), //output master_psel1
		.master_prdata1(prdata1), //input [31:0] master_prdata1
		.master_pready1(pready1), //input master_pready1
		.master_pslverr1(1'b0), //input master_pslverr1
		.reset_n(1'b1) //input reset_n
	);


    Gowin_APB2_Multiple u_gowin_apb2_multiple (
        .pclk         (pclk),
        .presetn      (preset_n),
        .psel         (psel1),
        .penable      (penable),
        .pwrite       (pwrite),
        .paddr        (paddr),
        .pwdata       (pwdata),
        .prdata       (prdata1),
        .pready       (pready1),

        .result_clk   (result_clk_i),
        .result_we    (result_we),
        .result_waddr (result_waddr),
        .result_wdata (result_wdata)
    );
     
endmodule
