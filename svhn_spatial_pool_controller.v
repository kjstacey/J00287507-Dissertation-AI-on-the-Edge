`timescale 1ns/1ps
// CHW regional pooling: four 4x4 regions per 8x8 channel.
module svhn_spatial_pool_controller(input wire clk,rst,start,
 output wire [11:0] source_addr,input wire [7:0] source_data,
 output wire write_en,output wire [7:0] write_addr,write_data,output reg finished);
 localparam IDLE=0, REQUEST=1, CAPTURE=2, EMIT=3;
 reg [1:0] state;
 reg [7:0] feature;
 reg [3:0] tap;
 reg [11:0] sum;
 wire [2:0] row={feature[1],tap[3:2]};
 wire [2:0] col={feature[0],tap[1:0]};
 assign source_addr={feature[7:2],row,col};
 assign write_en=state==EMIT;
 assign write_addr=feature;
 assign write_data=(sum+12'd8)>>4;
 always @(posedge clk) begin
  if(rst) begin state<=IDLE;feature<=0;tap<=0;sum<=0;finished<=0;end
  else case(state)
   IDLE: if(start) begin feature<=0;tap<=0;sum<=0;finished<=0;state<=REQUEST;end
   REQUEST: state<=CAPTURE;
   CAPTURE: begin sum<=sum+source_data; if(tap==15) state<=EMIT;else begin tap<=tap+1'b1;state<=REQUEST;end end
   EMIT: if(feature==255) begin finished<=1;state<=IDLE;end
         else begin feature<=feature+1'b1;tap<=0;sum<=0;state<=REQUEST;end
  endcase
 end
endmodule
