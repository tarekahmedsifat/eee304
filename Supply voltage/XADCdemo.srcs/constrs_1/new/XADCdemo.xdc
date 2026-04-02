## ============================================================================
## XADCdemo_v4.xdc - Nexys A7-100T
## Pin assignments verified against Digilent Nexys A7 schematic
## ============================================================================

## Clock - 100MHz
set_property PACKAGE_PIN E3      [get_ports CLK100MHZ]
set_property IOSTANDARD LVCMOS33 [get_ports CLK100MHZ]
create_clock -add -name sys_clk_pin -period 10.00 [get_ports CLK100MHZ]

## ----------------------------------------------------------------------------
## LEDs - LD0 to LD15
## ----------------------------------------------------------------------------
set_property PACKAGE_PIN H17 [get_ports {LED[0]}]
set_property PACKAGE_PIN K15 [get_ports {LED[1]}]
set_property PACKAGE_PIN J13 [get_ports {LED[2]}]
set_property PACKAGE_PIN N14 [get_ports {LED[3]}]
set_property PACKAGE_PIN R18 [get_ports {LED[4]}]
set_property PACKAGE_PIN V17 [get_ports {LED[5]}]
set_property PACKAGE_PIN U17 [get_ports {LED[6]}]
set_property PACKAGE_PIN U16 [get_ports {LED[7]}]
set_property PACKAGE_PIN V16 [get_ports {LED[8]}]
set_property PACKAGE_PIN T15 [get_ports {LED[9]}]
set_property PACKAGE_PIN U14 [get_ports {LED[10]}]
set_property PACKAGE_PIN T16 [get_ports {LED[11]}]
set_property PACKAGE_PIN V15 [get_ports {LED[12]}]
set_property PACKAGE_PIN V14 [get_ports {LED[13]}]
set_property PACKAGE_PIN V12 [get_ports {LED[14]}]
set_property PACKAGE_PIN V11 [get_ports {LED[15]}]
set_property IOSTANDARD LVCMOS33 [get_ports {LED[*]}]

## ----------------------------------------------------------------------------
## 7-Segment Anodes - AN0 to AN7 (active LOW)
## AN0 = rightmost digit, AN7 = leftmost digit
## ----------------------------------------------------------------------------
set_property PACKAGE_PIN J17 [get_ports {an[0]}]
set_property PACKAGE_PIN J18 [get_ports {an[1]}]
set_property PACKAGE_PIN T9  [get_ports {an[2]}]
set_property PACKAGE_PIN J14 [get_ports {an[3]}]
set_property PACKAGE_PIN P14 [get_ports {an[4]}]
set_property PACKAGE_PIN T14 [get_ports {an[5]}]
set_property PACKAGE_PIN K2  [get_ports {an[6]}]
set_property PACKAGE_PIN U13 [get_ports {an[7]}]
set_property IOSTANDARD LVCMOS33 [get_ports {an[*]}]

## ----------------------------------------------------------------------------
## 7-Segment Cathodes - CA to CG (active LOW)
## From Nexys A7 schematic:
##   CA=L18  CB=T11  CC=P15  CD=K13  CE=K16  CF=R10  CG=T10
## seg[0]=CA, seg[1]=CB, seg[2]=CC, seg[3]=CD
## seg[4]=CE, seg[5]=CF, seg[6]=CG
## ----------------------------------------------------------------------------
set_property PACKAGE_PIN L18 [get_ports {seg[0]}]
set_property PACKAGE_PIN T11 [get_ports {seg[1]}]
set_property PACKAGE_PIN P15 [get_ports {seg[2]}]
set_property PACKAGE_PIN K13 [get_ports {seg[3]}]
set_property PACKAGE_PIN K16 [get_ports {seg[4]}]
set_property PACKAGE_PIN R10 [get_ports {seg[5]}]
set_property PACKAGE_PIN T10 [get_ports {seg[6]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg[*]}]

## Decimal point
set_property PACKAGE_PIN H15 [get_ports dp]
set_property IOSTANDARD LVCMOS33 [get_ports dp]

## ----------------------------------------------------------------------------
## XADC - Auxiliary Channel 3 on JXADC header
## vauxp3 = JXADC Pin 1 (+input)
## vauxn3 = JXADC Pin 7 (-input / GND ref)
## ----------------------------------------------------------------------------
set_property PACKAGE_PIN A13 [get_ports vauxp3]
set_property PACKAGE_PIN A14 [get_ports vauxn3]
set_property IOSTANDARD LVCMOS33 [get_ports vauxp3]
set_property IOSTANDARD LVCMOS33 [get_ports vauxn3]

## XADC dedicated VP/VN
set_property PACKAGE_PIN A11 [get_ports vp_in]
set_property PACKAGE_PIN C11 [get_ports vn_in]
