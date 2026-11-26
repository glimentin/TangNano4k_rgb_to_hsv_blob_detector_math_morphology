//Copyright (C)2014-2026 Gowin Semiconductor Corporation.
//All rights reserved.
//File Title: Template file for instantiation
//Tool Version: V1.9.12.03 (64-bit)
//IP Version: 1.0
//Part Number: GW1NSR-LV4CQN48PC6/I5
//Device: GW1NSR-4C
//Created Time: Tue Nov 10 13:55:14 2026

//Change the instance name and port connections to the signal names
//--------Copy here to design--------

    feature_ram your_instance_name(
        .dout(dout), //output [96:0] dout
        .clka(clka), //input clka
        .cea(cea), //input cea
        .reseta(reseta), //input reseta
        .clkb(clkb), //input clkb
        .ceb(ceb), //input ceb
        .resetb(resetb), //input resetb
        .oce(oce), //input oce
        .ada(ada), //input [6:0] ada
        .din(din), //input [96:0] din
        .adb(adb) //input [6:0] adb
    );

//--------Copy end-------------------
