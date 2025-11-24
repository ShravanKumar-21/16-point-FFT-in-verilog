set_property IOSTANDARD LVCMOS33 [get_ports clk]
set_property PACKAGE_PIN W5 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports reset_n]
set_property PACKAGE_PIN V17 [get_ports reset_n]

create_clock -period 40.000 -name sys_clk_pin [get_ports clk]