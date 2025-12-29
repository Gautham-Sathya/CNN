`timescale 1ns/1ps

module top_tb;

  logic clk;
  logic rst;
logic [3:0]wren;
logic [7:0]wr_data;
logic [12:0] wr_addr;//dense layer needs 160*32 independent weights
logic start;

logic [7:0] n_in0;//input matrix load
logic [7:0] n_in1;
logic [7:0] n_in2;
logic [7:0] n_in3;
logic [7:0] n_in4;
logic [7:0] n_in5;
logic [7:0] n_in6;
logic [7:0] n_in7;
logic [2:0] load_index;

logic [4:0] state;
logic [7:0] n_out0;
logic [7:0] n_out1;
logic [7:0] n_out2;
logic [7:0] n_out3;
logic [7:0] n_out4;

logic [7:0] n_out5;

top2 uut(
.clk(clk),
.rst(rst),
.wren(wren),
.wr_data(wr_data),
.wr_addr(wr_addr),
.start(start),
.n_in0(n_in0),
.n_in1(n_in1),
.n_in2(n_in2),
.n_in3(n_in3),
.n_in4(n_in4),
.n_in5(n_in5),
.n_in6(n_in6),
.n_in7(n_in7),
.load_index(load_index),
.state(state),
.n_out0(n_out0),
.n_out1(n_out1),
.n_out2(n_out2),
.n_out3(n_out3),
.n_out4(n_out4),
.n_out5(n_out5));


initial clk = 0;
initial rst = 0;

initial forever begin
#5;
clk = ~clk;
end

initial begin //main block
#12;
rst = 1; //2 ns into low edge
//write input
wren<=3'b111;
n_in0 <= 1;
n_in1 <= 0;
n_in2 <= 1;
n_in3 <= 2;
n_in4 <= 0;
n_in5 <= 2;
n_in6 <= 1;
n_in7 <= 2;
load_index<=0;
#5;
load_index<=1;
#10;
load_index<=2;
#10;
load_index<=3;
#10;
load_index<=4;
#10;
load_index<=5;
#10;
load_index<=6;
#10;
load_index<=7;
#10;
wren <= 3'b100;
wr_addr<=8'd0;
wr_data<=8'd0;
#10;
for(int i = 1; i< 90; i++) begin
wr_addr<=i;
wr_data<=i;
#10;
end 
wren<=0;
start <=1;
#10;
start<=0;
#20000;




$finish;
end




endmodule