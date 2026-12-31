
## 50 MHz Clock
set_property -dict { PACKAGE_PIN N11 IOSTANDARD LVCMOS33 } [get_ports {clk}]
create_clock -period 20.000 [get_ports {clk}]

## Reset - Top Push Button (PB0)
set_property -dict { PACKAGE_PIN K13 IOSTANDARD LVCMOS33 PULLDOWN true } [get_ports {rst}]

## Frequency and Duty Cycle Selection Switches

## SW0 - Frequency Select Bit 0
set_property -dict { PACKAGE_PIN L5 IOSTANDARD LVCMOS33 } [get_ports {sw[0]}]

## SW1 - Frequency Select Bit 1
set_property -dict { PACKAGE_PIN L4 IOSTANDARD LVCMOS33 } [get_ports {sw[1]}]

## SW2 - Duty Cycle Select Bit 0
set_property -dict { PACKAGE_PIN M4 IOSTANDARD LVCMOS33 } [get_ports {sw[2]}]

## SW3 - Duty Cycle Select Bit 1
set_property -dict { PACKAGE_PIN M2 IOSTANDARD LVCMOS33 } [get_ports {sw[3]}]

## PWM Output - Expansion Connector Pin 5 (M16)
set_property -dict { PACKAGE_PIN M16 IOSTANDARD LVCMOS33 } [get_ports {pwm_out}]
