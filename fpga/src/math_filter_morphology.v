module low_complexity #(
      parameter BW,
      parameter BH,
      parameter WIDTH,
      parameter HEIGH,
      parameter START_X,
      parameter START_Y    
)(
    input  wire           clk,
    input  wire           er_dil,
    input  wire [0:0]     data_in,
    input  wire           input_valid,
    input  wire [10:0] x_in,
    input  wire [10:0] y_in,    
    output wire           output_valid,
    output wire [0:0]     data_out
);

localparam END_X = (WIDTH + START_X) - 1;
localparam END_Y = HEIGH - 1;

wire e_bound, s_bound, n_bound, w_bound;

assign n_bound = (y_in == START_Y && x_in == START_X) ? 1'b1 : 1'b0;
assign s_bound = (y_in == END_Y && x_in == END_X) ? 1'b1 : 1'b0;
assign w_bound = (x_in == START_X) ? 1'b1 : 1'b0;
assign e_bound = (x_in == END_X) ? 1'b1 : 1'b0;

// stage 1
wire mux1_out, mux2_out;
wire [2:0] mux3_out;
wire [2:0] mux4_out;
reg  [2:0] ff = 0;
reg  [2:0] ff_d = 0;
wire [2:0] sum1;
wire [2:0] mux5_out;
wire cmp1_out;
wire [8:0] mem_addr = input_valid ? x_in[8:0] - START_X : 9'd0;

assign mux1_out = er_dil ? ~data_in : data_in;
assign mux2_out = (e_bound | s_bound) ? 1'b1 : mux1_out;
assign mux3_out = mux2_out ? sum1 : 3'h0;
assign mux4_out = cmp1_out ? mux5_out : mux3_out;
always @(posedge clk) ff_d = mux4_out;
always @* ff = ff_d;
assign mux5_out = w_bound ? BH - 1'b1 : ff;
assign sum1 = mux5_out + 1'b1;

assign cmp1_out = (mux3_out == BW) ? 1'b1 : 1'b0;

// stage2 2
wire [2:0] sum2;
wire [2:0] mux6_out, mux7_out;

wire cmp2_out;
wire [2:0] mux8_out;
wire [2:0] mem_out;

ram_3bit row_mem (
    .clock(clk),
    .data(mux7_out),
    .rdaddress(mem_addr),
    .wraddress(mem_addr),
    .wren(1'b1),
    .q(mem_out)
);

assign mux6_out = cmp1_out ? sum2 : 3'h0;
assign mux7_out = cmp2_out ? mux8_out : mux6_out;
assign mux8_out = n_bound ? BW : mem_out;
assign sum2 = mux8_out + 1'b1;

assign cmp2_out = (mux6_out == BH) ? 1'b1 : 1'b0;
assign data_out = er_dil ? ~cmp2_out : cmp2_out;
assign output_valid = input_valid;
endmodule

module ram_3bit #(
    parameter integer DEPTH = 160
)(
    input  wire                     clock,
    input  wire [2:0]               data,
    input  wire [$clog2(DEPTH)-1:0] rdaddress,
    input  wire [$clog2(DEPTH)-1:0] wraddress,
    input  wire                     wren,
    output reg  [2:0]               q
);
    reg [2:0] mem [0:DEPTH-1];

    always @(posedge clock) begin
        if (wren)
            mem[wraddress] <= data;
        q <= mem[rdaddress];   // read-first: при rd==wr вернёт СТАРОЕ значение
    end
endmodule