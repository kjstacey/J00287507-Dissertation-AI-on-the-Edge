`timescale 1ns/1ps
// One inference per reset; same sequential layer schedule as EMNIST.
module svhn_complete_cnn_bram_top(
 input wire image_wr_clk,image_wr_en,
 input wire [11:0] image_wr_addr,
 input wire [7:0] image_wr_data,
 input wire clk,rst,start,
 input wire [3:0] score_read_addr,
 output reg [31:0] score_read_data,
 output wire [3:0] predicted_class,
 output wire signed [31:0] predicted_score,
 output wire feature_overflow_seen,fc_overflow_seen,
 output wire conv1_finished,conv1_write_en,
 output wire [13:0] conv1_write_addr,
 output wire [7:0] conv1_write_data,
 output wire pool1_finished,pool1_write_en,
 output wire [11:0] pool1_write_addr,
 output wire [7:0] pool1_write_data,
 output wire conv2_finished,conv2_write_en,
 output wire [12:0] conv2_write_addr,
 output wire [7:0] conv2_write_data,
 output wire pool2_finished,pool2_write_en,
 output wire [10:0] pool2_write_addr,
 output wire [7:0] pool2_write_data,
 output wire conv3_finished,conv3_write_en,
 output wire [11:0] conv3_write_addr,
 output wire [7:0] conv3_write_data,
 output wire spatial_finished,spatial_write_en,
 output wire [7:0] spatial_write_addr,
 output wire [7:0] spatial_write_data,
 output wire fc_finished,fc_write_en,
 output wire [3:0] fc_write_addr,
 output wire [31:0] fc_write_data
);
 reg pool1_launched;
 wire pool1_start=conv1_finished && !pool1_launched;
 always @(posedge clk) if(rst) pool1_launched<=0; else if(pool1_start) pool1_launched<=1;
 reg conv2_launched;
 wire conv2_start=pool1_finished && !conv2_launched;
 always @(posedge clk) if(rst) conv2_launched<=0; else if(conv2_start) conv2_launched<=1;
 reg pool2_launched;
 wire pool2_start=conv2_finished && !pool2_launched;
 always @(posedge clk) if(rst) pool2_launched<=0; else if(pool2_start) pool2_launched<=1;
 reg conv3_launched;
 wire conv3_start=pool2_finished && !conv3_launched;
 always @(posedge clk) if(rst) conv3_launched<=0; else if(conv3_start) conv3_launched<=1;
 reg spatial_launched;
 wire spatial_start=conv3_finished && !spatial_launched;
 always @(posedge clk) if(rst) spatial_launched<=0; else if(spatial_start) spatial_launched<=1;
 reg fc_launched;
 wire fc_start=spatial_finished && !fc_launched;
 always @(posedge clk) if(rst) fc_launched<=0; else if(fc_start) fc_launched<=1;
 wire [13:0] conv1_read_addr;
 wire [7:0] conv1_read_data;
 wire [11:0] pool1_read_addr;
 wire [7:0] pool1_read_data;
 wire [12:0] conv2_read_addr;
 wire [7:0] conv2_read_data;
 wire [10:0] pool2_read_addr;
 wire [7:0] pool2_read_data;
 wire [11:0] conv3_read_addr;
 wire [7:0] conv3_read_data;
 wire [7:0] spatial_read_addr;
 wire [7:0] spatial_read_data;
 wire [3:0] c1_ch; wire [4:0] c1_y,c1_x; wire signed [31:0] c1_acc;
 wire c1_ov,c2_ov,c3_ov; assign feature_overflow_seen=c1_ov|c2_ov|c3_ov;
 assign conv1_write_addr={c1_ch,c1_y,c1_x};
 svhn_conv1_bram_top conv1(.image_wr_clk(image_wr_clk),.image_wr_en(image_wr_en),.image_wr_addr(image_wr_addr),.image_wr_data(image_wr_data),.clk(clk),.rst(rst),.start(start),.read_addr(conv1_read_addr),.read_data(conv1_read_data),.finished(conv1_finished),.overflow_seen(c1_ov),.out_accumulator(c1_acc),.out_valid(conv1_write_en),.out_pixel(conv1_write_data),.out_channel(c1_ch),.out_y(c1_y),.out_x(c1_x));
 (* ram_style="block" *) reg [7:0] pool1_ram [0:4095];
 reg [7:0] pool1_q; assign pool1_read_data=pool1_q;
 always @(posedge clk) begin if(pool1_write_en) pool1_ram[pool1_write_addr]<=pool1_write_data; pool1_q<=pool1_ram[pool1_read_addr]; end
 svhn_maxpool1_controller pool1(.clk(clk),.rst(rst),.start(pool1_start),.src_addr(conv1_read_addr),.src_data(conv1_read_data),.write_en(pool1_write_en),.write_addr(pool1_write_addr),.write_data(pool1_write_data),.finished(pool1_finished));
 (* ram_style="block" *) reg [7:0] conv2_ram [0:8191];
 reg [7:0] conv2_q; assign conv2_read_data=conv2_q;
 always @(posedge clk) begin if(conv2_write_en) conv2_ram[conv2_write_addr]<=conv2_write_data; conv2_q<=conv2_ram[conv2_read_addr]; end
 (* rom_style="block" *) reg [7:0] conv2_weights [0:4607];
 (* rom_style="block" *) reg [31:0] conv2_bias [0:31];
 initial begin $readmemh("svhn_conv2_weights.mem",conv2_weights); $readmemh("svhn_conv2_bias.mem",conv2_bias); end
 wire [12:0] conv2_wa; reg [7:0] conv2_wd;
 always @(posedge clk) conv2_wd<=conv2_weights[conv2_wa];
 wire [4:0] conv2_ba; reg [31:0] conv2_bd;
 always @(posedge clk) conv2_bd<=conv2_bias[conv2_ba];
 svhn_conv2_controller_sync conv2(.clk(clk),.rst(rst),.start(conv2_start),.source_addr(pool1_read_addr),.source_data(pool1_read_data),.weight_addr(conv2_wa),.weight_data(conv2_wd),.bias_addr(conv2_ba),.bias_data(conv2_bd),.multiplier_q24(32'd67417),.out_valid(conv2_write_en),.out_addr(conv2_write_addr),.out_data(conv2_write_data),.finished(conv2_finished),.overflow_seen(c2_ov));
 (* ram_style="block" *) reg [7:0] pool2_ram [0:2047];
 reg [7:0] pool2_q; assign pool2_read_data=pool2_q;
 always @(posedge clk) begin if(pool2_write_en) pool2_ram[pool2_write_addr]<=pool2_write_data; pool2_q<=pool2_ram[pool2_read_addr]; end
 svhn_maxpool2_controller pool2(.clk(clk),.rst(rst),.start(pool2_start),.src_addr(conv2_read_addr),.src_data(conv2_read_data),.write_en(pool2_write_en),.write_addr(pool2_write_addr),.write_data(pool2_write_data),.finished(pool2_finished));
 (* ram_style="block" *) reg [7:0] conv3_ram [0:4095];
 reg [7:0] conv3_q; assign conv3_read_data=conv3_q;
 always @(posedge clk) begin if(conv3_write_en) conv3_ram[conv3_write_addr]<=conv3_write_data; conv3_q<=conv3_ram[conv3_read_addr]; end
 (* rom_style="block" *) reg [7:0] conv3_weights [0:18431];
 (* rom_style="block" *) reg [31:0] conv3_bias [0:63];
 initial begin $readmemh("svhn_conv3_weights.mem",conv3_weights); $readmemh("svhn_conv3_bias.mem",conv3_bias); end
 wire [14:0] conv3_wa; reg [7:0] conv3_wd;
 always @(posedge clk) conv3_wd<=conv3_weights[conv3_wa];
 wire [5:0] conv3_ba; reg [31:0] conv3_bd;
 always @(posedge clk) conv3_bd<=conv3_bias[conv3_ba];
 svhn_conv3_controller_sync conv3(.clk(clk),.rst(rst),.start(conv3_start),.source_addr(pool2_read_addr),.source_data(pool2_read_data),.weight_addr(conv3_wa),.weight_data(conv3_wd),.bias_addr(conv3_ba),.bias_data(conv3_bd),.multiplier_q24(32'd93351),.out_valid(conv3_write_en),.out_addr(conv3_write_addr),.out_data(conv3_write_data),.finished(conv3_finished),.overflow_seen(c3_ov));
 (* ram_style="block" *) reg [7:0] spatial_ram [0:255];
 reg [7:0] spatial_q; assign spatial_read_data=spatial_q;
 always @(posedge clk) begin if(spatial_write_en) spatial_ram[spatial_write_addr]<=spatial_write_data; spatial_q<=spatial_ram[spatial_read_addr]; end
 svhn_spatial_pool_controller spatial(.clk(clk),.rst(rst),.start(spatial_start),.source_addr(conv3_read_addr),.source_data(conv3_read_data),.write_en(spatial_write_en),.write_addr(spatial_write_addr),.write_data(spatial_write_data),.finished(spatial_finished));
 (* ram_style="block" *) reg [31:0] fc_ram [0:9];
 always @(posedge clk) begin if(fc_write_en) fc_ram[fc_write_addr]<=fc_write_data; score_read_data<=fc_ram[score_read_addr]; end
 (* rom_style="block" *) reg [7:0] fc_weights [0:2559];
 (* rom_style="block" *) reg [31:0] fc_bias [0:9];
 initial begin $readmemh("svhn_fc_weights.mem",fc_weights); $readmemh("svhn_fc_bias.mem",fc_bias); end
 wire [11:0] fc_wa; reg [7:0] fc_wd;
 always @(posedge clk) fc_wd<=fc_weights[fc_wa];
 wire [31:0] fc_bd=fc_bias[fc_write_addr];
 svhn_fc10_controller fc(.clk(clk),.rst(rst),.start(fc_start),.input_addr(spatial_read_addr),.input_data(spatial_read_data),.weight_addr(fc_wa),.weight_data(fc_wd),.bias_data(fc_bd),.score_write_en(fc_write_en),.score_write_addr(fc_write_addr),.score_write_data(fc_write_data),.finished(fc_finished),.predicted_class(predicted_class),.predicted_score(predicted_score),.overflow_seen(fc_overflow_seen));
endmodule
