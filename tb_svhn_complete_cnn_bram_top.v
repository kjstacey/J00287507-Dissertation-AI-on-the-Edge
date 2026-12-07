`timescale 1ns/1ps
module tb_svhn_complete_cnn_bram_top;
 reg clk=0; always #20 clk=~clk;
 reg rst=1,start=0,wr_en=0;
 reg [11:0] wr_addr=0;
 reg [7:0] wr_data=0;
 reg [3:0] score_read_addr=0;
 wire [31:0] score_read_data;
 wire [3:0] predicted_class;
 wire signed [31:0] predicted_score;
 wire feature_overflow_seen,fc_overflow_seen;
 reg [7:0] image [0:3071];
 integer i,cycles=0,ram_errors=0,errors=0;
 reg running=0;
 wire conv1_finished,conv1_write_en; wire [13:0] conv1_write_addr; wire [7:0] conv1_write_data;
 reg [7:0] exp_conv1[0:16383]; integer count_conv1=0,err_conv1=0;
 wire pool1_finished,pool1_write_en; wire [11:0] pool1_write_addr; wire [7:0] pool1_write_data;
 reg [7:0] exp_pool1[0:4095]; integer count_pool1=0,err_pool1=0;
 wire conv2_finished,conv2_write_en; wire [12:0] conv2_write_addr; wire [7:0] conv2_write_data;
 reg [7:0] exp_conv2[0:8191]; integer count_conv2=0,err_conv2=0;
 wire pool2_finished,pool2_write_en; wire [10:0] pool2_write_addr; wire [7:0] pool2_write_data;
 reg [7:0] exp_pool2[0:2047]; integer count_pool2=0,err_pool2=0;
 wire conv3_finished,conv3_write_en; wire [11:0] conv3_write_addr; wire [7:0] conv3_write_data;
 reg [7:0] exp_conv3[0:4095]; integer count_conv3=0,err_conv3=0;
 wire spatial_finished,spatial_write_en; wire [7:0] spatial_write_addr; wire [7:0] spatial_write_data;
 reg [7:0] exp_spatial[0:255]; integer count_spatial=0,err_spatial=0;
 wire fc_finished,fc_write_en; wire [3:0] fc_write_addr; wire [31:0] fc_write_data;
 reg [31:0] exp_fc[0:9]; integer count_fc=0,err_fc=0;
 svhn_complete_cnn_bram_top dut(.image_wr_clk(clk),
 .image_wr_en(wr_en),
 .image_wr_addr(wr_addr),
 .image_wr_data(wr_data),
 .clk(clk),
 .rst(rst),
 .start(start),
 .score_read_addr(score_read_addr),
 .score_read_data(score_read_data),
 .predicted_class(predicted_class),
 .predicted_score(predicted_score),
 .feature_overflow_seen(feature_overflow_seen),
 .fc_overflow_seen(fc_overflow_seen),
 .conv1_finished(conv1_finished),
 .conv1_write_en(conv1_write_en),
 .conv1_write_addr(conv1_write_addr),
 .conv1_write_data(conv1_write_data),
 .pool1_finished(pool1_finished),
 .pool1_write_en(pool1_write_en),
 .pool1_write_addr(pool1_write_addr),
 .pool1_write_data(pool1_write_data),
 .conv2_finished(conv2_finished),
 .conv2_write_en(conv2_write_en),
 .conv2_write_addr(conv2_write_addr),
 .conv2_write_data(conv2_write_data),
 .pool2_finished(pool2_finished),
 .pool2_write_en(pool2_write_en),
 .pool2_write_addr(pool2_write_addr),
 .pool2_write_data(pool2_write_data),
 .conv3_finished(conv3_finished),
 .conv3_write_en(conv3_write_en),
 .conv3_write_addr(conv3_write_addr),
 .conv3_write_data(conv3_write_data),
 .spatial_finished(spatial_finished),
 .spatial_write_en(spatial_write_en),
 .spatial_write_addr(spatial_write_addr),
 .spatial_write_data(spatial_write_data),
 .fc_finished(fc_finished),
 .fc_write_en(fc_write_en),
 .fc_write_addr(fc_write_addr),
 .fc_write_data(fc_write_data));
 initial begin
 $readmemh("svhn_conv1_image.mem",image);
 $readmemh("svhn_conv1_expected.mem",exp_conv1);
 $readmemh("svhn_pool1_expected.mem",exp_pool1);
 $readmemh("svhn_conv2_expected.mem",exp_conv2);
 $readmemh("svhn_pool2_expected.mem",exp_pool2);
 $readmemh("svhn_conv3_expected.mem",exp_conv3);
 $readmemh("svhn_spatial_expected.mem",exp_spatial);
 $readmemh("svhn_fc_expected.mem",exp_fc);
 #1;
 for(i=0;i<3072;i=i+1) if(^image[i]===1'bx) begin $display("FAIL missing image"); $finish;end
 for(i=0;i<16384;i=i+1) if(^exp_conv1[i]===1'bx) begin $display("FAIL missing conv1 reference[%0d]",i); $finish;end
 for(i=0;i<4096;i=i+1) if(^exp_pool1[i]===1'bx) begin $display("FAIL missing pool1 reference[%0d]",i); $finish;end
 for(i=0;i<8192;i=i+1) if(^exp_conv2[i]===1'bx) begin $display("FAIL missing conv2 reference[%0d]",i); $finish;end
 for(i=0;i<2048;i=i+1) if(^exp_pool2[i]===1'bx) begin $display("FAIL missing pool2 reference[%0d]",i); $finish;end
 for(i=0;i<4096;i=i+1) if(^exp_conv3[i]===1'bx) begin $display("FAIL missing conv3 reference[%0d]",i); $finish;end
 for(i=0;i<256;i=i+1) if(^exp_spatial[i]===1'bx) begin $display("FAIL missing spatial reference[%0d]",i); $finish;end
 for(i=0;i<10;i=i+1) if(^exp_fc[i]===1'bx) begin $display("FAIL missing fc reference[%0d]",i); $finish;end
 for(i=0;i<4608;i=i+1) if(^dut.conv2_weights[i]===1'bx) begin $display("FAIL missing conv2 weights"); $finish;end
 for(i=0;i<32;i=i+1) if(^dut.conv2_bias[i]===1'bx) begin $display("FAIL missing conv2 bias"); $finish;end
 for(i=0;i<18432;i=i+1) if(^dut.conv3_weights[i]===1'bx) begin $display("FAIL missing conv3 weights"); $finish;end
 for(i=0;i<64;i=i+1) if(^dut.conv3_bias[i]===1'bx) begin $display("FAIL missing conv3 bias"); $finish;end
 for(i=0;i<2560;i=i+1) if(^dut.fc_weights[i]===1'bx) begin $display("FAIL missing fc weights"); $finish;end
 for(i=0;i<10;i=i+1) if(^dut.fc_bias[i]===1'bx) begin $display("FAIL missing fc bias"); $finish;end
 repeat(3) @(negedge clk);
 for(i=0;i<3072;i=i+1) begin wr_en=1;wr_addr=i;wr_data=image[i];@(negedge clk);end
 wr_en=0;rst=0;@(negedge clk);start=1;running=1;@(negedge clk);start=0;
 wait(fc_finished===1'b1);@(negedge clk);running=0;
 $display("conv1: outputs=%0d/16384 errors=%0d",count_conv1,err_conv1); if(count_conv1!=16384 || err_conv1!=0) errors=errors+1;
 $display("pool1: outputs=%0d/4096 errors=%0d",count_pool1,err_pool1); if(count_pool1!=4096 || err_pool1!=0) errors=errors+1;
 $display("conv2: outputs=%0d/8192 errors=%0d",count_conv2,err_conv2); if(count_conv2!=8192 || err_conv2!=0) errors=errors+1;
 $display("pool2: outputs=%0d/2048 errors=%0d",count_pool2,err_pool2); if(count_pool2!=2048 || err_pool2!=0) errors=errors+1;
 $display("conv3: outputs=%0d/4096 errors=%0d",count_conv3,err_conv3); if(count_conv3!=4096 || err_conv3!=0) errors=errors+1;
 $display("spatial: outputs=%0d/256 errors=%0d",count_spatial,err_spatial); if(count_spatial!=256 || err_spatial!=0) errors=errors+1;
 $display("fc: outputs=%0d/10 errors=%0d",count_fc,err_fc); if(count_fc!=10 || err_fc!=0) errors=errors+1;
 for(i=0;i<10;i=i+1) begin score_read_addr=i;@(posedge clk);#1;
  if(score_read_data!==exp_fc[i]) ram_errors=ram_errors+1;
  $display("score[%0d]=%0d expected=%0d",i,$signed(score_read_data),$signed(exp_fc[i]));@(negedge clk);end
 $display("Score RAM: %0d/10 matched",10-ram_errors);
 $display("class=%0d score=%0d cycles=%0d feature_overflow=%b fc_overflow=%b",predicted_class,predicted_score,cycles,feature_overflow_seen,fc_overflow_seen);
 if(errors==0 && ram_errors==0 && predicted_class===4'd5 && predicted_score===32'sd2286 && feature_overflow_seen===1'b0 && fc_overflow_seen===1'b0) $display("PASS: SVHN complete CNN RTL verification");
 else $display("FAIL: SVHN complete CNN RTL verification");
 $finish;
 end
 always @(posedge clk) if(running) begin
 cycles=cycles+1;
 if(conv1_write_en) begin
 if(count_conv1>=16384 || conv1_write_addr!==count_conv1[13:0] || conv1_write_data!==exp_conv1[count_conv1]) begin
 if(err_conv1<5) $display("FAIL conv1 index=%0d addr=%0d actual=%h expected=%h",count_conv1,conv1_write_addr,conv1_write_data,exp_conv1[count_conv1]); err_conv1=err_conv1+1;end
 count_conv1=count_conv1+1;
 end
 if(pool1_write_en) begin
 if(count_pool1>=4096 || pool1_write_addr!==count_pool1[11:0] || pool1_write_data!==exp_pool1[count_pool1]) begin
 if(err_pool1<5) $display("FAIL pool1 index=%0d addr=%0d actual=%h expected=%h",count_pool1,pool1_write_addr,pool1_write_data,exp_pool1[count_pool1]); err_pool1=err_pool1+1;end
 count_pool1=count_pool1+1;
 end
 if(conv2_write_en) begin
 if(count_conv2>=8192 || conv2_write_addr!==count_conv2[12:0] || conv2_write_data!==exp_conv2[count_conv2]) begin
 if(err_conv2<5) $display("FAIL conv2 index=%0d addr=%0d actual=%h expected=%h",count_conv2,conv2_write_addr,conv2_write_data,exp_conv2[count_conv2]); err_conv2=err_conv2+1;end
 count_conv2=count_conv2+1;
 end
 if(pool2_write_en) begin
 if(count_pool2>=2048 || pool2_write_addr!==count_pool2[10:0] || pool2_write_data!==exp_pool2[count_pool2]) begin
 if(err_pool2<5) $display("FAIL pool2 index=%0d addr=%0d actual=%h expected=%h",count_pool2,pool2_write_addr,pool2_write_data,exp_pool2[count_pool2]); err_pool2=err_pool2+1;end
 count_pool2=count_pool2+1;
 end
 if(conv3_write_en) begin
 if(count_conv3>=4096 || conv3_write_addr!==count_conv3[11:0] || conv3_write_data!==exp_conv3[count_conv3]) begin
 if(err_conv3<5) $display("FAIL conv3 index=%0d addr=%0d actual=%h expected=%h",count_conv3,conv3_write_addr,conv3_write_data,exp_conv3[count_conv3]); err_conv3=err_conv3+1;end
 count_conv3=count_conv3+1;
 end
 if(spatial_write_en) begin
 if(count_spatial>=256 || spatial_write_addr!==count_spatial[7:0] || spatial_write_data!==exp_spatial[count_spatial]) begin
 if(err_spatial<5) $display("FAIL spatial index=%0d addr=%0d actual=%h expected=%h",count_spatial,spatial_write_addr,spatial_write_data,exp_spatial[count_spatial]); err_spatial=err_spatial+1;end
 count_spatial=count_spatial+1;
 end
 if(fc_write_en) begin
 if(count_fc>=10 || fc_write_addr!==count_fc[3:0] || fc_write_data!==exp_fc[count_fc]) begin
 if(err_fc<5) $display("FAIL fc index=%0d addr=%0d actual=%h expected=%h",count_fc,fc_write_addr,fc_write_data,exp_fc[count_fc]); err_fc=err_fc+1;end
 count_fc=count_fc+1;
 end
 end
 initial begin #400000000; $display("FAIL watchdog cycles=%0d",cycles); $finish; end
endmodule
