module top#(
	parameter int IDLE = 0,
	parameter int CONV = 2,
	parameter int Rd = 3,
	parameter int WRST = 5,
	parameter int C1 = 6,
	parameter int C2 = 7,
	parameter int C3= 1,
	parameter int LOADING = 8
)(
input logic clk,
input logic rst,
input logic [3:0]wren,
input logic [7:0]wr_data,
input logic [12:0] wr_addr,//dense layer needs 160*32 independent weights
input logic start,

input logic [7:0] n_in0,//input matrix load
input logic [7:0] n_in1,
input logic [7:0] n_in2,
input logic [7:0] n_in3,
input logic [7:0] n_in4,
input logic [7:0] n_in5,
input logic [7:0] n_in6,
input logic [7:0] n_in7,
input logic [2:0] load_index,

output logic [4:0] state,
output logic [7:0] n_out0,
output logic [7:0] n_out1,
output logic [7:0] n_out2,
output logic [7:0] n_out3,
output logic [7:0] n_out4
);




logic [7:0] input_data [7:0][7:0];
logic signed [15:0] conv_out [9:0][5:0][5:0]; //hold output of conv layer
//logic [7:0] relu_out [9:0][5:0][5:0]; //hold output of conv layer
 
//conv data
logic signed [7:0] c_data [89:0]; //3x3x10 3x3 row major in series 10 times

logic [2:0 ]rdcount;

//systolic and conv values:

logic [2:0] x0,x1,x2;
logic [2:0] y0,y1,y2;//position on x and y input

logic signed [15:0] psum[11:0];//partial sum
logic [7:0] num[11:0]; //passing number
logic [5:0] count; //clock cycles from conv start
logic [4:0] row_count;

logic [7:0] in_num[2:0]; //left side num input for array
logic [7:0] float [2:0]; //leave right side num output floating
logic wrst; //reset weights per neuron
logic [3:0]c_neur;//neuron number in conv layer

logic [2:0] ro_ind [17:0]; //indices for reading
logic [2:0] wr_ind [23:0]; //indices for writing
assign ro_ind = '{3'd0,3'd1,3'd2, 3'd1,3'd2,3'd3, 3'd2,3'd3,3'd4, 3'd3,3'd4,3'd5, 3'd4,3'd5,3'd6, 3'd5,3'd6,3'd7};
assign wr_ind = '{3'd0,3'd0,3'd0, 3'd0,3'd0,3'd0, 3'd1,3'd1,3'd1, 3'd2,3'd2,3'd2, 3'd3,3'd3,3'd3, 3'd4,3'd4,3'd4, 3'd5,3'd5,3'd5, 3'd5,3'd5,3'd5 };
logic [2:0] cstate;




assign n_out0= conv_out[0][0][0];
assign  n_out1= conv_out[0][0][1];
assign n_out2= conv_out[0][0][2];
assign n_out3= conv_out[0][0][3];
assign  n_out4= conv_out[0][0][4];
always@(posedge clk)begin
if(~rst) begin
for(int i = 0; i<90; i++)
	c_data[i]<=0;
end
else begin
	if(wren==3'b100) 
		c_data[wr_addr]<=$signed(wr_data);
		end
end




always@(posedge clk, negedge rst) begin

if(~rst)begin
		state <= IDLE;
		for(int i = 0; i<10; i++)
		begin 
			for(int j= 0; j<5; j++)
			begin
				for(int k= 0; k<5; k++)
				begin
			
				conv_out[i][j][k]<=0;;
			end
			end
		end
	
	for(int i = 0; i<8;i++)
		begin
		input_data[i][0] <=0;
		input_data[i][1] <=0;
		input_data[i][2] <=0;
		input_data[i][3] <=0;
		input_data[i][4] <=0;
		input_data[i][5] <=0;
		input_data[i][6] <=0;
		input_data[i][7] <=0;
	
	end
	end//rst if
else begin
	if(wren==3'b111)begin //write to input matrix
		input_data[load_index][0] <=n_in0;
		input_data[load_index][1] <=n_in1;
		input_data[load_index][2] <=n_in2;
		input_data[load_index][3] <=n_in3;
		input_data[load_index][4] <=n_in4;
		input_data[load_index][5] <=n_in5;
		input_data[load_index][6] <=n_in6;
		input_data[load_index][7] <=n_in7;
	end
	if(state == WRST) begin //load weights and reset values
	count <=0;
	state<=CONV;
	cstate <=C1;
	wrst<=0;
	in_num[0]<=input_data[row_count][0];
	in_num[1]<=0;
	in_num[2]<=0;
	end
	
	 else if(state ==CONV) begin
	//CONV LAYER input
	if(count==0||count>19)
		in_num[1]<=0;
	else 
		in_num[1]<=input_data[row_count+1][ro_ind[count-1]];// col is one behind and row matches the array row
	
	
	if(count<2||count>20)
		in_num[2]<=0;
	else 
		in_num[2]<=input_data[row_count+2][ro_ind[count-2]];
	
	
	if(count>18)
		in_num[0]<=0;
	else 
		in_num[0]<=input_data[row_count][ro_ind[count]];
	
	
	
	
		
	if(count<23)//move right 18 values + 2 delay from zeros + 3 delay to write the last value
		count<=count+1; 
	else if(row_count<6)//move down
	begin
		count<=0;
		row_count<=row_count+1;
	end
	else if(c_neur<9) //next neuron
	begin
		state<=WRST;
		row_count<=0;
		c_neur<=c_neur+1;
	end
	else //last input of last neuron. assume full conv output data and transition
	begin
	state<=Rd;
	rdcount<=0;
	end
	
	
	
	//conv layer output/ layer out write
	if(count>2) begin // first value is ready at this point
			
			//first of the newest entry is at spot 0
			if(cstate == C1) begin
			cstate<=C2;
			conv_out[c_neur][row_count][wr_ind[count]]<=conv_out[c_neur][row_count][wr_ind[count]] + psum[6];
			conv_out[c_neur][row_count][wr_ind[count+1]]<=conv_out[c_neur][row_count][wr_ind[count+1]] + psum[8]+psum[7];
			end
			//newest entry takes up 0 and 1
			else if(cstate == C2) begin
			cstate<=C3;
			conv_out[c_neur][row_count][wr_ind[count]]<=conv_out[c_neur][row_count][wr_ind[count]] + psum[6]+psum[7];
			conv_out[c_neur][row_count][wr_ind[count+1]]<=conv_out[c_neur][row_count][wr_ind[count+1]] + psum[8];

			end
			//entry takes 0 1 2
			else if(cstate == C3) begin
			cstate<=C1;
			conv_out[c_neur][row_count][wr_ind[count]]<=conv_out[c_neur][row_count][wr_ind[count]] + psum[6]+ psum[7]+ psum[8];

			end
			
	end
	end//conv
	
	else if(state==Rd) begin
		/*
		if(rdcount>=5)
			state<=IDLE;
		else
			begin
			n_out0<= conv_out[0][rdcount][0];
			n_out1<= conv_out[0][rdcount][1];
			n_out2<= conv_out[0][rdcount][2];
			n_out3<= conv_out[0][rdcount][3];
			n_out4<= conv_out[0][rdcount][4];
			rdcount<=rdcount+1;
			end
		*/
	
	end
	else if(start) begin//assume input is loaded and send conv layer
		state<=WRST;
		c_neur <=0;
		wrst<=1;//set weights
		row_count<=0;
	end
	end//clk else
end//always


genvar r,c;
generate for(r = 0; r<3; r++) begin :row
for(c = 0; c<3; c++) begin : col
	
	if(c==2)
	mcell m(
	.clk(clk),
	.rst(wrst),
	.weight(c_data[c_neur*9 + r*3+c]),
	.psum((r == 0)?16'd0:psum[r*3+c-3]),
	.num((c == 0)?(in_num[r]):num[r*3+c-1]),
	.sum(psum[r*3+c]), 
	.num_out(float[r]));
	else
	mcell m(
	.clk(clk),
	.rst(wrst),
	.weight(c_data[c_neur*9 + r*3+c]),
	.psum((r == 0)?16'd0:psum[r*3+c-3]),
	.num((c == 0)?(in_num[r]):num[r*3+c-1]),
	.sum(psum[r*3+c]), 
	.num_out( num[r*3+c])  );
	end
end
endgenerate



endmodule 
