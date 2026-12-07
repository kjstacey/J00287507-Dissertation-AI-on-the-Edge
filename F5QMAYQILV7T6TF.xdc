set_property PACKAGE_PIN Y9 [get_ports clk100]
set_property PACKAGE_PIN Y21 [get_ports {vga_blue[0]}]
set_property PACKAGE_PIN Y20 [get_ports {vga_blue[1]}]
set_property PACKAGE_PIN AB20 [get_ports {vga_blue[2]}]
set_property PACKAGE_PIN AB19 [get_ports {vga_blue[3]}]
set_property PACKAGE_PIN AB22 [get_ports {vga_green[0]}]
set_property PACKAGE_PIN AA22 [get_ports {vga_green[1]}]
set_property PACKAGE_PIN AB21 [get_ports {vga_green[2]}]
set_property PACKAGE_PIN AA21 [get_ports {vga_green[3]}]
set_property PACKAGE_PIN V20 [get_ports {vga_red[0]}]
set_property PACKAGE_PIN U20 [get_ports {vga_red[1]}]
set_property PACKAGE_PIN V19 [get_ports {vga_red[2]}]
set_property PACKAGE_PIN V18 [get_ports {vga_red[3]}]
set_property PACKAGE_PIN AA19 [get_ports vga_hsync]
set_property PACKAGE_PIN Y19 [get_ports vga_vsync]


set_property PACKAGE_PIN Y11 [get_ports OV7670_PWDN]
set_property PACKAGE_PIN AB11 [get_ports OV7670_RESET]
set_property PACKAGE_PIN AA11 [get_ports {OV7670_D[0]}]
set_property PACKAGE_PIN AB10 [get_ports {OV7670_D[1]}]
set_property PACKAGE_PIN Y10 [get_ports {OV7670_D[2]}]
set_property PACKAGE_PIN AB9 [get_ports {OV7670_D[3]}]
set_property PACKAGE_PIN AA9 [get_ports {OV7670_D[4]}]
set_property PACKAGE_PIN AA8 [get_ports {OV7670_D[5]}]

set_property PACKAGE_PIN W12 [get_ports {OV7670_D[6]}]
set_property PACKAGE_PIN V12 [get_ports {OV7670_D[7]}]
set_property PACKAGE_PIN W11 [get_ports OV7670_XCLK]
set_property PACKAGE_PIN W10 [get_ports OV7670_PCLK]
set_property PACKAGE_PIN V10 [get_ports OV7670_HREF]
set_property PACKAGE_PIN V9 [get_ports OV7670_VSYNC]
set_property PACKAGE_PIN W8 [get_ports OV7670_SIOD]
set_property PACKAGE_PIN V8 [get_ports OV7670_SIOC]
#set_property PACKAGE_PIN	V12	[get_ports {	OV7670_PCLK	}	]

set_property PACKAGE_PIN T22 [get_ports {LED[0]}]
set_property PACKAGE_PIN T21 [get_ports {LED[1]}]
set_property PACKAGE_PIN U22 [get_ports {LED[2]}]
set_property PACKAGE_PIN U21 [get_ports {LED[3]}]
set_property PACKAGE_PIN V22 [get_ports {LED[4]}]
set_property PACKAGE_PIN W22 [get_ports {LED[5]}]
set_property PACKAGE_PIN U19 [get_ports {LED[6]}]
set_property PACKAGE_PIN U14 [get_ports {LED[7]}]

set_property PACKAGE_PIN T18 [get_ports btn]
# Camera configuration button
set_property IOSTANDARD LVCMOS25 [get_ports btn]

# Capture button - BTNC
set_property PACKAGE_PIN P16 [get_ports btn_capture]
set_property IOSTANDARD LVCMOS25 [get_ports btn_capture]

# Stored image display switch - SW0
set_property PACKAGE_PIN F22 [get_ports sw_view_stored]
set_property IOSTANDARD LVCMOS25 [get_ports sw_view_stored]
set_property IOSTANDARD LVTTL [get_ports {LED[*]}]

set_property IOSTANDARD LVTTL [get_ports OV7670_PCLK]
set_property IOSTANDARD LVTTL [get_ports OV7670_SIOC]
set_property IOSTANDARD LVTTL [get_ports OV7670_VSYNC]
set_property IOSTANDARD LVTTL [get_ports OV7670_RESET]
set_property IOSTANDARD LVTTL [get_ports OV7670_PWDN]
set_property IOSTANDARD LVTTL [get_ports OV7670_HREF]
set_property IOSTANDARD LVTTL [get_ports OV7670_XCLK]
set_property IOSTANDARD LVTTL [get_ports OV7670_SIOD]
set_property IOSTANDARD LVTTL [get_ports {OV7670_D[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports {vga_blue[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports {vga_green[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports {vga_red[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports vga_hsync]
set_property IOSTANDARD LVCMOS33 [get_ports vga_vsync]
set_property IOSTANDARD LVCMOS33 [get_ports clk100]

# ZedBoard 100 MHz system clock
create_clock -period 10.000 -name sys_clk [get_ports clk100]

# OV7670 pixel clock
# Preliminary constraint assuming a maximum PCLK of 25 MHz
create_clock -period 40.000 -name camera_pclk [get_ports OV7670_PCLK]

# OV7670 pixel clock routing override
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets buffered_pclk]

create_debug_core u_ila_0 ila
set_property ALL_PROBE_SAME_MU true [get_debug_cores u_ila_0]
set_property ALL_PROBE_SAME_MU_CNT 1 [get_debug_cores u_ila_0]
set_property C_ADV_TRIGGER false [get_debug_cores u_ila_0]
set_property C_DATA_DEPTH 1024 [get_debug_cores u_ila_0]
set_property C_EN_STRG_QUAL false [get_debug_cores u_ila_0]
set_property C_INPUT_PIPE_STAGES 0 [get_debug_cores u_ila_0]
set_property C_TRIGIN_EN false [get_debug_cores u_ila_0]
set_property C_TRIGOUT_EN false [get_debug_cores u_ila_0]
set_property port_width 1 [get_debug_ports u_ila_0/clk]
connect_debug_port u_ila_0/clk [get_nets [list Inst_clocking/CLK_25]]
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe0]
set_property port_width 7 [get_debug_ports u_ila_0/probe0]
connect_debug_port u_ila_0/probe0 [get_nets [list {dbg_agreement_count[0]} {dbg_agreement_count[1]} {dbg_agreement_count[2]} {dbg_agreement_count[3]} {dbg_agreement_count[4]} {dbg_agreement_count[5]} {dbg_agreement_count[6]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe1]
set_property port_width 7 [get_debug_ports u_ila_0/probe1]
connect_debug_port u_ila_0/probe1 [get_nets [list {dbg_processed_count[0]} {dbg_processed_count[1]} {dbg_processed_count[2]} {dbg_processed_count[3]} {dbg_processed_count[4]} {dbg_processed_count[5]} {dbg_processed_count[6]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe2]
set_property port_width 32 [get_debug_ports u_ila_0/probe2]
connect_debug_port u_ila_0/probe2 [get_nets [list {last_cnn_cycles[0]} {last_cnn_cycles[1]} {last_cnn_cycles[2]} {last_cnn_cycles[3]} {last_cnn_cycles[4]} {last_cnn_cycles[5]} {last_cnn_cycles[6]} {last_cnn_cycles[7]} {last_cnn_cycles[8]} {last_cnn_cycles[9]} {last_cnn_cycles[10]} {last_cnn_cycles[11]} {last_cnn_cycles[12]} {last_cnn_cycles[13]} {last_cnn_cycles[14]} {last_cnn_cycles[15]} {last_cnn_cycles[16]} {last_cnn_cycles[17]} {last_cnn_cycles[18]} {last_cnn_cycles[19]} {last_cnn_cycles[20]} {last_cnn_cycles[21]} {last_cnn_cycles[22]} {last_cnn_cycles[23]} {last_cnn_cycles[24]} {last_cnn_cycles[25]} {last_cnn_cycles[26]} {last_cnn_cycles[27]} {last_cnn_cycles[28]} {last_cnn_cycles[29]} {last_cnn_cycles[30]} {last_cnn_cycles[31]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe3]
set_property port_width 7 [get_debug_ports u_ila_0/probe3]
connect_debug_port u_ila_0/probe3 [get_nets [list {dbg_correct_count[0]} {dbg_correct_count[1]} {dbg_correct_count[2]} {dbg_correct_count[3]} {dbg_correct_count[4]} {dbg_correct_count[5]} {dbg_correct_count[6]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe4]
set_property port_width 7 [get_debug_ports u_ila_0/probe4]
connect_debug_port u_ila_0/probe4 [get_nets [list {dbg_test_index[0]} {dbg_test_index[1]} {dbg_test_index[2]} {dbg_test_index[3]} {dbg_test_index[4]} {dbg_test_index[5]} {dbg_test_index[6]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe5]
set_property port_width 32 [get_debug_ports u_ila_0/probe5]
connect_debug_port u_ila_0/probe5 [get_nets [list {last_image_cycles[0]} {last_image_cycles[1]} {last_image_cycles[2]} {last_image_cycles[3]} {last_image_cycles[4]} {last_image_cycles[5]} {last_image_cycles[6]} {last_image_cycles[7]} {last_image_cycles[8]} {last_image_cycles[9]} {last_image_cycles[10]} {last_image_cycles[11]} {last_image_cycles[12]} {last_image_cycles[13]} {last_image_cycles[14]} {last_image_cycles[15]} {last_image_cycles[16]} {last_image_cycles[17]} {last_image_cycles[18]} {last_image_cycles[19]} {last_image_cycles[20]} {last_image_cycles[21]} {last_image_cycles[22]} {last_image_cycles[23]} {last_image_cycles[24]} {last_image_cycles[25]} {last_image_cycles[26]} {last_image_cycles[27]} {last_image_cycles[28]} {last_image_cycles[29]} {last_image_cycles[30]} {last_image_cycles[31]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe6]
set_property port_width 32 [get_debug_ports u_ila_0/probe6]
connect_debug_port u_ila_0/probe6 [get_nets [list {total_batch_cycles[0]} {total_batch_cycles[1]} {total_batch_cycles[2]} {total_batch_cycles[3]} {total_batch_cycles[4]} {total_batch_cycles[5]} {total_batch_cycles[6]} {total_batch_cycles[7]} {total_batch_cycles[8]} {total_batch_cycles[9]} {total_batch_cycles[10]} {total_batch_cycles[11]} {total_batch_cycles[12]} {total_batch_cycles[13]} {total_batch_cycles[14]} {total_batch_cycles[15]} {total_batch_cycles[16]} {total_batch_cycles[17]} {total_batch_cycles[18]} {total_batch_cycles[19]} {total_batch_cycles[20]} {total_batch_cycles[21]} {total_batch_cycles[22]} {total_batch_cycles[23]} {total_batch_cycles[24]} {total_batch_cycles[25]} {total_batch_cycles[26]} {total_batch_cycles[27]} {total_batch_cycles[28]} {total_batch_cycles[29]} {total_batch_cycles[30]} {total_batch_cycles[31]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe7]
set_property port_width 1 [get_debug_ports u_ila_0/probe7]
connect_debug_port u_ila_0/probe7 [get_nets [list batch_done_pulse]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe8]
set_property port_width 1 [get_debug_ports u_ila_0/probe8]
connect_debug_port u_ila_0/probe8 [get_nets [list cnn_done]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe9]
set_property port_width 1 [get_debug_ports u_ila_0/probe9]
connect_debug_port u_ila_0/probe9 [get_nets [list dbg_fault]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe10]
set_property port_width 1 [get_debug_ports u_ila_0/probe10]
connect_debug_port u_ila_0/probe10 [get_nets [list dbg_running]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe11]
set_property port_width 1 [get_debug_ports u_ila_0/probe11]
connect_debug_port u_ila_0/probe11 [get_nets [list test_complete_flag]]
set_property C_CLK_INPUT_FREQ_HZ 300000000 [get_debug_cores dbg_hub]
set_property C_ENABLE_CLK_DIVIDER false [get_debug_cores dbg_hub]
set_property C_USER_SCAN_CHAIN 1 [get_debug_cores dbg_hub]
connect_debug_port dbg_hub/clk [get_nets clk25]
