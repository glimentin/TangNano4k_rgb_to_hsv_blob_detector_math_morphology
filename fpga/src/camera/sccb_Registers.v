module sccb_Registers #(
    parameter HACT = 12'd160,
    parameter VACT = 12'd120,
    parameter HTOL = 13'd1632,
    parameter VTOL = 13'd1232
)(
    input         clk,
    input         rst,
    input         advance,
    output [23:0] command,
    output        finished
);

(* syn_romstyle = "logic" *) reg [23:0] rom [0:176];

reg [9:0]  address;
reg [23:0] sreg;
reg        finished_temp;

initial begin
    rom[0]   = 24'h00FF01;  // BANK_SEL: SENSOR bank
    rom[1]   = 24'h001280;  // COM7: software reset
    rom[2]   = 24'h00FF00;  // BANK_SEL: DSP bank
    rom[3]   = 24'h002CFF;
    rom[4]   = 24'h002EDF;
    rom[5]   = 24'h00FF01;  // BANK_SEL: SENSOR bank

    rom[6]   = 24'h003C32;
    rom[7]   = 24'h001101;
    rom[8]   = 24'h000902;
    rom[9]   = 24'h000420;
    rom[10]  = 24'h0013E5;
    rom[11]  = 24'h001448;
    rom[12]  = 24'h002C0C;
    rom[13]  = 24'h003378;
    rom[14]  = 24'h003A33;
    rom[15]  = 24'h003BFB;
    rom[16]  = 24'h003E00;
    rom[17]  = 24'h004311;
    rom[18]  = 24'h001610;
    rom[19]  = 24'h003992;
    rom[20]  = 24'h0035DA;
    rom[21]  = 24'h00221A;
    rom[22]  = 24'h0037C3;
    rom[23]  = 24'h002300;
    rom[24]  = 24'h0034C0;
    rom[25]  = 24'h00361A;
    rom[26]  = 24'h000688;
    rom[27]  = 24'h0007C0;
    rom[28]  = 24'h000D87;
    rom[29]  = 24'h000E41;
    rom[30]  = 24'h004C00;
    rom[31]  = 24'h004800;
    rom[32]  = 24'h005B00;
    rom[33]  = 24'h004203;
    rom[34]  = 24'h004A81;
    rom[35]  = 24'h002199;
    rom[36]  = 24'h002440;
    rom[37]  = 24'h002538;
    rom[38]  = 24'h002682;
    rom[39]  = 24'h005C00;
    rom[40]  = 24'h006300;
    rom[41]  = 24'h004600;
    rom[42]  = 24'h000C3C;
    rom[43]  = 24'h006170;
    rom[44]  = 24'h006280;
    rom[45]  = 24'h007C05;
    rom[46]  = 24'h002080;
    rom[47]  = 24'h002830;
    rom[48]  = 24'h006C00;
    rom[49]  = 24'h006D80;
    rom[50]  = 24'h006E00;
    rom[51]  = 24'h007002;
    rom[52]  = 24'h007194;
    rom[53]  = 24'h0073C1;

    rom[54]  = 24'h001240;
    rom[55]  = 24'h001711;
    rom[56]  = 24'h001843;
    rom[57]  = 24'h001900;
    rom[58]  = 24'h001A4B;
    rom[59]  = 24'h003209;
    rom[60]  = 24'h0037C0;
    rom[61]  = 24'h004FCA;
    rom[62]  = 24'h0050A8;
    rom[63]  = 24'h005A23;
    rom[64]  = 24'h006D00;
    rom[65]  = 24'h003D38;

    rom[66]  = 24'h00FF00;  // BANK_SEL: DSP bank
    rom[67]  = 24'h00E57F;
    rom[68]  = 24'h00F9C0;
    rom[69]  = 24'h004124;
    rom[70]  = 24'h00E014;
    rom[71]  = 24'h0076FF;
    rom[72]  = 24'h0033A0;
    rom[73]  = 24'h004220;
    rom[74]  = 24'h004318;
    rom[75]  = 24'h004C00;
    rom[76]  = 24'h0087D0;
    rom[77]  = 24'h00883F;
    rom[78]  = 24'h00D703;
    rom[79]  = 24'h00D910;
    rom[80]  = 24'h00D382;
    rom[81]  = 24'h00C808;
    rom[82]  = 24'h00C980;

    rom[83]  = 24'h007C00;
    rom[84]  = 24'h007D00;
    rom[85]  = 24'h007C03;
    rom[86]  = 24'h007D48;
    rom[87]  = 24'h007D48;
    rom[88]  = 24'h007C08;
    rom[89]  = 24'h007D20;
    rom[90]  = 24'h007D10;
    rom[91]  = 24'h007D0E;

    rom[92]  = 24'h009000;
    rom[93]  = 24'h00910E;
    rom[94]  = 24'h00911A;
    rom[95]  = 24'h009131;
    rom[96]  = 24'h00915A;
    rom[97]  = 24'h009169;
    rom[98]  = 24'h009175;
    rom[99]  = 24'h00917E;
    rom[100] = 24'h009188;
    rom[101] = 24'h00918F;
    rom[102] = 24'h009196;
    rom[103] = 24'h0091A3;
    rom[104] = 24'h0091AF;
    rom[105] = 24'h0091C4;
    rom[106] = 24'h0091D7;
    rom[107] = 24'h0091E8;
    rom[108] = 24'h009120;

    rom[109] = 24'h009200;
    rom[110] = 24'h009306;
    rom[111] = 24'h0093E3;
    rom[112] = 24'h009305;
    rom[113] = 24'h009305;
    rom[114] = 24'h009300;
    rom[115] = 24'h009304;
    rom[116] = 24'h009300;
    rom[117] = 24'h009300;
    rom[118] = 24'h009300;
    rom[119] = 24'h009300;
    rom[120] = 24'h009300;
    rom[121] = 24'h009300;
    rom[122] = 24'h009300;
    rom[123] = 24'h009600;
    rom[124] = 24'h009708;
    rom[125] = 24'h009719;
    rom[126] = 24'h009702;
    rom[127] = 24'h00970C;
    rom[128] = 24'h009724;
    rom[129] = 24'h009730;
    rom[130] = 24'h009728;
    rom[131] = 24'h009726;
    rom[132] = 24'h009702;
    rom[133] = 24'h009798;
    rom[134] = 24'h009780;
    rom[135] = 24'h009700;
    rom[136] = 24'h009700;

    rom[137] = 24'h00C3ED;
    rom[138] = 24'h00A400;
    rom[139] = 24'h00A800;
    rom[140] = 24'h00C511;
    rom[141] = 24'h00C651;
    rom[142] = 24'h00BF80;
    rom[143] = 24'h00C710;
    rom[144] = 24'h00B666;
    rom[145] = 24'h00B8A5;
    rom[146] = 24'h00B764;
    rom[147] = 24'h00B97C;
    rom[148] = 24'h00B3AF;
    rom[149] = 24'h00B497;
    rom[150] = 24'h00B5FF;
    rom[151] = 24'h00B0C5;
    rom[152] = 24'h00B194;
    rom[153] = 24'h00B20F;
    rom[154] = 24'h00C45C;

    rom[155] = 24'h00C064;
    rom[156] = 24'h00C14B;
    rom[157] = 24'h008C00;
    rom[158] = 24'h00863D;
    rom[159] = 24'h005092;  // 0x50 = 0x92 — децимация для 160x120
    rom[160] = 24'h0051C8;
    rom[161] = 24'h005296;
    rom[162] = 24'h005300;
    rom[163] = 24'h005400;
    rom[164] = 24'h005500;
    rom[165] = {16'h005A, HACT[9:2]};  // ZMOW
    rom[166] = {16'h005B, VACT[9:2]};  // ZMOH
    rom[167] = 24'h005C00;
    rom[168] = 24'h00D382;
    rom[169] = 24'h00C3FD;

    rom[170] = 24'h007F00;
    rom[171] = 24'h00DA08;
    rom[172] = 24'h00E51F;
    rom[173] = 24'h00E167;
    rom[174] = 24'h00E000;
    rom[175] = 24'h00DD7F;
    rom[176] = 24'h000500;
end

assign command  = sreg;
assign finished = finished_temp;

always @(*) begin
    finished_temp = (sreg == 24'hFFFFFF);
end

always @(posedge clk) begin
    if (rst == 1'b1)
        address <= 10'd0;
    else if (advance == 1'b1)
        address <= address + 1'b1;

    if (address <= 10'd176)
        sreg <= rom[address];
    else
        sreg <= 24'hFFFFFF;   // конец конфигурации
end

endmodule