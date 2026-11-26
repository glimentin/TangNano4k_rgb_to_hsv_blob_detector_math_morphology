
module pixel_coord_gen #(
    parameter X_W,
    parameter Y_W
) (
    input I_clk,
    input I_rst,
    
    input I_hsv_de,
    input I_hsv_vs, 
    input I_hsv_hs, 

    output [X_W-1:0] O_morph_x,  
    output [Y_W-1:0] O_morph_y,

    output color_end_line,
    output color_end_frame

);
// Детектирование спада задержанных HREF и VSYNC.

    reg hsv_hs_q;
    reg hsv_vs_q;


    always @(posedge I_clk) begin
        if (I_rst) begin
            hsv_hs_q <= 1'b0;
            hsv_vs_q <= 1'b0;
        end else begin
            hsv_hs_q <= I_hsv_hs;
            hsv_vs_q <= I_hsv_vs;
        end
    end

    assign color_end_line  = hsv_hs_q && !I_hsv_hs;
    assign color_end_frame = hsv_vs_q && !I_hsv_vs;

//================================================
//Входные координаты x_in y_in


    reg [X_W-1:0] morph_x;
    reg [Y_W-1:0] morph_y;

    assign O_morph_x = morph_x;
    assign O_morph_y = morph_y;

    always @(posedge I_clk or posedge I_rst) begin
        if (I_rst) begin
            morph_x <= {X_W{1'b0}};
            morph_y <= {Y_W{1'b0}};
        end else if (color_end_frame) begin
            morph_x <= {X_W{1'b0}};
            morph_y <= {Y_W{1'b0}};
        end else if (color_end_line) begin
            morph_x <= {X_W{1'b0}};
            morph_y <= morph_y + 1'd1;
        end else if (I_hsv_de) begin
            morph_x <= morph_x + 1'd1;
        end
    end
endmodule