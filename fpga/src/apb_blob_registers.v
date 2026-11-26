module Gowin_APB2_Multiple (
    // APB-порт чтения
    input  wire        pclk,
    input  wire        presetn,
    input  wire        psel,
    input  wire        penable,
    input  wire        pwrite,
    input  wire [7:0]  paddr,
    input   [31:0] pwdata,     //write data
    output reg  [31:0] prdata,
    output reg         pready,

    // Отдельный порт записи blob_detector
    input  wire        result_clk,
    input  wire        result_we,
    input  wire [9:0]  result_waddr,
    input  wire [31:0] result_wdata
);

    /*
     * APB-окно имеет 256 байт:
     * 256 / 4 = 64 слова.
     */
    reg [31:0] result_mem [0:63];

    /*
     * Это не APB-запись.
     * Память записывает blob_detector в домене PIXCLK.
     */
    always @(posedge result_clk) begin
        if (result_we && (result_waddr < 10'd64))
            result_mem[result_waddr[5:0]] <= result_wdata;
    end

    /*
     * Процессор только читает память через APB.
     * APB работает от master_pclk, выданного EMPU.
     */
    always @(posedge pclk or negedge presetn) begin
        if (!presetn) begin
            prdata <= 32'd0;
            pready <= 1'b0;
        end else begin
            if (psel && !penable && !pwrite) begin
                prdata <= result_mem[paddr[7:2]];
                pready <= 1'b1;
            end else begin
                pready <= 1'b0;
            end
        end
    end

endmodule

`timescale 100 ps/100 ps
/*
//Gowin_APB2_Multiple
module Gowin_APB2_Multiple
(
    //---------------------The Port declartion--------
    input          pclk,       // master clock input
    input          presetn,    //synchronous active low reset    
    input          psel,       //slave sel
    input          penable,    //enable
    input          pwrite,     //transmit direction
    input   [11:2] paddr,      //lower address bits
    input   [31:0] pwdata,     //write data
    output  [31:0] prdata,     //read data
    output         pready,      //ready 

    input          result_we,
    input   [9:0] result_waddr,
    input   [31:0] result_wdata
);

// 1024 32-битных слова, адресуются result_waddr[9:0].
reg [31:0] result_mem [0:1023];

always @(posedge pclk) begin
    if (!presetn) begin
    end
    else if (result_we) begin
        result_mem[result_waddr] <= result_wdata;
    end
end

//wire write_enable = psel    & pwrite    & (!penable);
wire read_enable  = psel    & (!pwrite) &   penable;
assign pready = 1'b1;

reg [31:0] prdata_out;
//Read Block
always @(posedge pclk) begin
    if (read_enable) begin
        prdata_out = result_mem[paddr];
    end else begin
        prdata_out  = 32'hFFFFFFFF;
    end
end

assign prdata = prdata_out;

endmodule
*/