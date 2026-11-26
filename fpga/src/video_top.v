
module video_top(
    input             I_clk           , //27Mhz
    input             I_rst_n         ,
    output     [1:0]  O_led           ,
    inout             SDA             ,
    inout             SCL             ,
    input             VSYNC           ,
    input             HREF            ,
    input      [9:0]  PIXDATA         ,
    input             PIXCLK          ,
    output            XCLK            ,         
    input key
);

//=================================================
    wire sys_clk;
    wire clk_12M;
    wire sys_pll_lock;
    wire sys_resetn;
    wire key_flag;
//==================================================
    reg  [31:0] run_cnt;
    wire        running;
    wire uart_tx_m;

//--------------------------
wire        cam_de;
wire [15:0] cam_data;

//-------------------------
//frame buffer in
wire        ch0_vfb_clk_in ;
wire        ch0_vfb_vs_in  ;
wire        ch0_vfb_de_in  ;
wire [15:0] ch0_vfb_data_in;

//-------------------
//syn_code
wire        off0_syn_de;
wire [15:0] off0_syn_data;

//-------------------------------------
//Hyperram
wire        dma_clk; 
wire        memory_clk;
wire        mem_pll_lock;

//-------------------------------------------------
//memory interface
    wire          cmd;
    wire          cmd_en;
    wire [21:0]   addr; //[ADDR_WIDTH-1:0]
    wire [31:0]   wr_data; //[DATA_WIDTH-1:0]
    wire [3:0]    data_mask;
    wire          rd_data_valid;
    wire [31:0]   rd_data; //[DATA_WIDTH-1:0]
    wire          init_calib;

//------------------------------------------
//rgb data
    wire        rgb_vs;
    wire        rgb_hs;
    wire        rgb_de;
    wire [23:0] rgb_data;  

//hsv data from camera
    wire       hsv_de;
    wire       hsv_vs;
    wire       hsv_hs;
    wire [7:0] h_data;
    wire [7:0] s_data;
    wire [5:0] v_data;


    localparam HActive = 160; //12'd160  //12'd640  //12'd800
    localparam VActive = 120; //12'd120  //12'd480  //12'd600
    localparam X_W =  $clog2(HActive);
    localparam Y_W =  $clog2(VActive);
//===================================================

    assign  O_led[0] = uart_tx_m;
    assign XCLK = clk_12M;
//====================================================


// Camera reset
    Reset_Sync u_Reset_Sync 
    (
      .resetn   (sys_resetn),
      .ext_reset(I_rst_n & sys_pll_lock),
      .clk      (I_clk)
    );


//==============================================================================
//I2C master controller
    sccb_Controller #
    (
        .HACT			(HActive),
        .VACT			(VActive), 
        .HTOL  			(HActive),
        .VTOL  			(VActive),
        .ADDR_IS2BYTE	("false"), //"true":2 bytes; "false":1 byte
        .DEV_ADDR		(8'h60)
    )
    sccb_Controller_inst
    (
        .rst  		(~sys_resetn),
        .clk  		(XCLK),//I_clk
        .done 		(),
        .sioc 		(SCL),
        .siod 		(SDA),
        .cmos_rstn	(),// RESETB signal 
        .cmos_pwdn	() // PWDN signal
    );

//CMOS sensor 8bit data is converted to 16bit data
    cmos_8_16bit cmos_8_16bit_m0
    (
        .rst     (~sys_resetn),
        .pclk    (PIXCLK),
        .pdata_i (PIXDATA[9:2]),
        .de_i    (HREF),
        .pdata_o (cam_data),
        .de_o    (cam_de)
    );

//=====================================================

    key_flag key_flag_inst(
        .clk     (I_clk),
        .rst_n   (I_rst_n),
        .key     (key),
        .key_flag(key_flag)
    );

    Gowin_PLLVR your_instance_name(
        .clkout(sys_clk), //output clkout 60MHz
        .lock(sys_pll_lock), //output lock
        .reset(~I_rst_n     ), //input reset
        .clkin(I_clk) //input clkin
    );

    CLKDIV u_xclk_div (
        .HCLKIN (sys_clk),                 // 60 МГц
        .RESETN (I_rst_n & sys_pll_lock),
        .CALIB  (1'b1),
        .CLKOUT (clk_12M)                  // 60 / 5 = 12 МГц
    );

    defparam u_xclk_div.DIV_MODE = "5";

//===============================================================================

    rgb_to_hsv u_rgb_to_hsv (
        .clk       (PIXCLK               ), //pix_clk
        .rst       (~sys_resetn          ),
        .r         (cam_data[15:11]      ), //off0_syn_data[15:11]
        .g         (cam_data[10:5]       ), //off0_syn_data[10:5]
        .b         (cam_data[4:0]        ), //off0_syn_data[4:0] 
        .h         (h_data               ),
        .s         (s_data               ),
        .v         (v_data               ),
        .I_valid   (cam_de               ), //off0_syn_de 
        .O_valid   (hsv_de               ),
        .I_vsync   (                     ), //syn_off0_vs  
        .O_vsync   (                     ),
        .I_VS      (VSYNC                ), //input VSYNC
        .O_VS      (hsv_vs               ),
        .I_HS      (HREF                 ), //input HREF
        .O_HS      (hsv_hs               )
    );


/*wire red = ((h_data <= 8'd20) | (h_data >= 8'd270))   // Hue красный (0° и 360°)
         & (s_data >= 8'd100)                         // насыщенность
         & (v_data >= 6'd20);                         // яркость */

    wire red = ((h_data <= 8'd10 ) | (h_data >= 8'd245)) 
             & ( s_data >= 8'd100)                                      
             & ( v_data >= 6'd35);                                         

//===========================================
    wire color_end_line, color_end_frame;
    wire [10:0] morph_x;   
    wire [10:0] morph_y; 

    pixel_coord_gen #(.X_W('d11), .Y_W('d11)
        ) pixel_coord_gen_inst (
        .I_clk           (PIXCLK     ),
        .I_rst           (~sys_resetn),
        .I_hsv_de        (hsv_de     ),
        .I_hsv_vs        (hsv_vs     ),
        .I_hsv_hs        (hsv_hs     ),
        .O_morph_x       (morph_x    ),
        .O_morph_y       (morph_y    ),
        .color_end_line  (color_end_line),
        .color_end_frame (color_end_frame)
    );

//====================================

    wire [0:0] er1_out, dil1_out, er2_out, dil2_out;
 
    // CLOSING
    // DILATION 3x3

    low_complexity #(.BW(3'h3), .BH(3'h3), .WIDTH(HActive), .HEIGH(VActive),
                     .START_X(9'd0), .START_Y(9'h0))
    dil_2 (
        .clk(PIXCLK), .er_dil(1'b1),
        .data_in(red), .input_valid(hsv_de),
        .x_in(morph_x), .y_in(morph_y),
        .output_valid(), .data_out(dil2_out)
    );

    low_complexity #(.BW(3'h3), .BH(3'h3), .WIDTH(HActive), .HEIGH(VActive),
                     .START_X(9'd0), .START_Y(9'h0))
    er_2 (
        .clk(PIXCLK), .er_dil(1'b0),
        .data_in(dil2_out), .input_valid(hsv_de),
        .x_in(morph_x), .y_in(morph_y),
        .output_valid(), .data_out(er2_out)
    );


//===========================================
    wire [7:0] run_start, run_end;
    wire new_run, finder_end_line, finder_end_frame;

    run_finder run_finder (
            .clk(PIXCLK),
            .rst(~sys_resetn),
            .end_frame_in(color_end_frame),
            .end_line_in(color_end_line),
            .new_pixel(hsv_de),
            .pixel(er2_out),
            .run_start(run_start),
            .run_end(run_end),
            .new_run(new_run),
            .end_line_out(finder_end_line),
            .end_frame_out(finder_end_frame)
        );

    wire fifo_empty, fifo_rd_en;
    wire [16:0] fifo_dout;

    run_fifo_manager run_fifo_manager (
            .clk(PIXCLK),
            .rst(~sys_resetn),
            .run_start(run_start),
            .run_end(run_end),
            .new_run(new_run),
            .end_line(finder_end_line),
            .end_frame(finder_end_frame),
            .empty(fifo_empty),
            .dout(fifo_dout),
            .rd_en(fifo_rd_en)
        );
    
    wire result_we;
    wire [9:0] result_waddr;
    wire [31:0] result_wdata;

    soc_top soc_top (
        .sys_clk_i    (sys_clk),
        .result_clk_i (PIXCLK),
        .sys_rst_n_i  (I_rst_n),
        .uart_rx_m    (1'b1),
        .uart_tx_m    (uart_tx_m),
        .result_we    (result_we),
        .result_waddr (result_waddr),
        .result_wdata (result_wdata)
    );


    blob_detector #(
        .RUNS_ADDR (0),
        .MIN_SIZE  (1000)
    ) u_blob_detector (
        .clk          (PIXCLK),
        .rst          (~sys_resetn),

        .result_we    (result_we),
        .result_waddr (result_waddr),
        .result_wdata (result_wdata),

        .empty        (fifo_empty),
        .fifo_out     (fifo_dout),
        .rd_en        (fifo_rd_en)
    );


endmodule

module Reset_Sync (
    input clk,
    input ext_reset,
    output resetn
);

    reg [3:0] reset_cnt = 0;
 
    always @(posedge clk or negedge ext_reset) begin
        if (~ext_reset)
            reset_cnt <= 4'b0;
        else
            reset_cnt <= reset_cnt + !resetn;
    end
 
    assign resetn = &reset_cnt;

endmodule

module key_flag#(
    parameter clk_frequency = 27_000_000 ,
    parameter io_num        = 1
)(
    input                   clk , // Clock in
    input                   rst_n,
    input                   key,
    output  reg             key_flag
);

    parameter count_ms = clk_frequency / 1000 ;

    parameter count_20ms = count_ms * 20 -1 ;
    parameter count_500ms = count_ms * 500 -1 ;

    reg [($clog2(count_20ms)-1)+10:0] count_20ms_reg;
    reg [$clog2(count_500ms)-1:0] count_500ms_reg;

// key flag

    reg key_input = 1'd1;

    always @(posedge clk) begin
        key_input <= ~key  ;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            count_20ms_reg <= 'd0;
        else if(key_input)
            count_20ms_reg <= count_20ms_reg ;
        else if(count_20ms_reg >= count_20ms) begin
                key_flag = ~key_flag;
                count_20ms_reg <= 'd0;;
        end
        else
            count_20ms_reg <= 'd0;;
    end

endmodule
