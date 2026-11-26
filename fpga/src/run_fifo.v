module run_finder #(
    parameter integer WIDTH  = 160,
    parameter integer HEIGHT = 120
)(
    input  wire clk,
    input  wire rst,

    input  wire end_frame_in,
    input  wire end_line_in,
    input  wire new_pixel,
    input  wire pixel,

    output reg [$clog2(WIDTH)-1:0] run_start,
    output reg [$clog2(WIDTH)-1:0] run_end,
    output reg                     new_run,
    output reg                     end_line_out,
    output reg                     end_frame_out
);

    localparam integer X_W = (WIDTH  > 1) ? $clog2(WIDTH)  : 1;
    localparam integer Y_W = (HEIGHT > 1) ? $clog2(HEIGHT) : 1;

    reg [X_W-1:0] col_d, col_q;
    reg [Y_W-1:0] row_d, row_q;
    reg [X_W-1:0] start_d, start_q;

    reg found_start_d, found_start_q;

    always @* begin
        row_d         = row_q;
        col_d         = col_q;
        start_d       = start_q;
        found_start_d = found_start_q;

        run_start    = 'x;
        run_end      = 'x;
        new_run      = 1'b0;
        end_line_out = 1'b0;
        end_frame_out = 1'b0;

        if (new_pixel) begin
            col_d = col_q + 1'b1;

            if (found_start_q) begin
                if (!pixel) begin
                    run_start    = start_q;
                    run_end      = col_q - 1'b1;
                    new_run      = 1'b1;
                    found_start_d = 1'b0;
                end
            end else if (pixel) begin
                found_start_d = 1'b1;
                start_d       = col_q;
            end
        end

        if (end_line_in) begin
            col_d         = '0;
            row_d         = row_q + 1'b1;
            end_line_out  = 1'b1;

            if (found_start_d) begin
                run_start = start_d;

                /*
                 * Если end_line_in приходит одновременно с последним
                 * new_pixel, последний пиксель имеет координату col_q.
                 * Иначе окончание зависит от протокола входа.
                 */
                run_end = new_pixel ? col_q : (col_q - 1'b1);
                new_run = 1'b1;
            end

            found_start_d = 1'b0;
        end

        if (end_frame_in) begin
            col_d          = '0;
            row_d          = '0;
            found_start_d  = 1'b0;
            end_frame_out  = 1'b1;
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            row_q         <= '0;
            col_q         <= '0;
            start_q       <= '0;
            found_start_q <= 1'b0;
        end else begin
            row_q         <= row_d;
            col_q         <= col_d;
            start_q       <= start_d;
            found_start_q <= found_start_d;
        end
    end

endmodule

module run_fifo_manager #(
    parameter integer WIDTH      = 160,
    parameter integer HEIGHT     = 120,
    parameter integer FIFO_DEPTH = 8
)(
    input wire clk,
    input wire rst,

    input wire [$clog2(WIDTH)-1:0] run_start,
    input wire [$clog2(WIDTH)-1:0] run_end,
    input wire                     new_run,
    input wire                     end_line,
    input wire                     end_frame,

    output wire                            empty,
    output wire [2*$clog2(WIDTH):0]        dout,
    input  wire                            rd_en
);

    localparam integer X_W    = (WIDTH > 1) ? $clog2(WIDTH) : 1;
    localparam integer FIFO_W = 1 + 2*X_W;

    wire full;
    reg  wr_en;
    reg  [FIFO_W-1:0] din;

    reg end_frame_d, end_frame_q;
    reg end_line_d,  end_line_q;

    run_fifo #(
        .DEPTH  (FIFO_DEPTH),
        .DWIDTH (FIFO_W)
    ) run_fifo_inst (
        .clk   (clk),
        .rstn  (~rst),
        .din   (din),
        .wr_en (wr_en),
        .rd_en (rd_en),
        .dout  (dout),
        .full  (full),
        .empty (empty)
    );

    always @* begin
    wr_en = 1'b0;
    din   = {FIFO_W{1'b0}};

    end_frame_d = end_frame_q;
    end_line_d  = end_line_q;

    if (!full) begin
        if (new_run) begin
            // Обычная серия: бит 16 равен нулю.
            din   = {1'b0, run_start, run_end};
            wr_en = 1'b1;

            if (end_line)
                end_line_d = 1'b1;

            if (end_frame)
                end_frame_d = 1'b1;
        end
        else if (end_line || end_line_q) begin
            /*
             * Конец строки:
             * bit 16 = 1 — служебное слово;
             * bit 0  = 0 — это не конец кадра.
             */
            din = {FIFO_W{1'b0}};
            din[FIFO_W-1] = 1'b1;
            din[0]        = 1'b0;
            wr_en         = 1'b1;

            end_line_d = 1'b0;

            if (end_frame)
                end_frame_d = 1'b1;
        end
        else if (end_frame || end_frame_q) begin
            /*
             * Конец кадра:
             * bit 16 = 1 — служебное слово;
             * bit 0  = 1 — конец кадра.
             */
            din = {FIFO_W{1'b0}};
            din[FIFO_W-1] = 1'b1;
            din[0]        = 1'b1;
            wr_en         = 1'b1;

            end_frame_d = 1'b0;
        end
    end
end
endmodule
module run_fifo #(
    parameter integer DEPTH  = 8,
    parameter integer DWIDTH = 17
)(
    input  wire              rstn,
    input  wire              clk,
    input  wire              wr_en,
    input  wire              rd_en,
    input  wire [DWIDTH-1:0] din,

    output wire [DWIDTH-1:0] dout,
    output wire              empty,
    output wire              full
);

    localparam integer PTR_W =
        (DEPTH > 1) ? $clog2(DEPTH) : 1;

    reg [PTR_W-1:0] wptr;
    reg [PTR_W-1:0] rptr;

    reg [DWIDTH-1:0] fifo [0:DEPTH-1];

    /*
     * FWFT: текущее слово доступно без предварительного rd_en.
     */
    assign dout = fifo[rptr];

    assign empty = (wptr == rptr);
    assign full  = ((wptr + 1'b1) == rptr);

    always @(posedge clk) begin
        if (!rstn) begin
            wptr <= '0;
        end else if (wr_en && !full) begin
            fifo[wptr] <= din;
            wptr       <= wptr + 1'b1;
        end
    end

    always @(posedge clk) begin
        if (!rstn) begin
            rptr <= '0;
        end else if (rd_en && !empty) begin
            rptr <= rptr + 1'b1;
        end
    end

endmodule