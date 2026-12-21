# create_project.tcl — Vivado project generator for Zynq-7020 (XC7Z020)
#
# Usage:
#   vivado -mode batch -source create_project.tcl
#
# Or from the Vivado TCL console:
#   source create_project.tcl
#
# This script creates a minimal block design with the Zynq-7000 PS
# configured for a typical Zynq-7020 board (e.g. Zybo Z7, PYNQ-Z2,
# MicroZed, or custom). Adjust the part number and board presets
# for your specific board.

# ── Configuration ─────────────────────────────────────────────────────────
set project_name    "zynqstral"
set project_dir     "./vivado_project"
set part            "xc7z020clg400-1"   ;# Common Zynq-7020 package — adjust for your board
set board_part      ""                   ;# e.g. "digilentinc.com:zybo-z7-20:part0:1.0" if using board files

# ── Create project ────────────────────────────────────────────────────────
create_project -force ${project_name} ${project_dir}
set_property part ${part} [current_project]

if {${board_part} ne ""} {
    set_property board_part ${board_part} [current_project]
}

# ── Create block design ───────────────────────────────────────────────────
create_bd_design "system"

# Add Zynq-7000 Processing System
create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 processing_system7_0

# Apply board presets if a board is set
if {${board_part} ne ""} {
    apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 \
        -config {make_external "FIXED_IO, DDR" apply_board_preset "1" Master "Disable" Slave "Disable" } \
        [get_bd_cells processing_system7_0]
} else {
    # Manual PS configuration for generic Zynq-7020
    set_property -dict [list \
        CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {100} \
        CONFIG.PCW_USE_FABRIC_INTERRUPT {1} \
        CONFIG.PCW_USE_S_AXI_HP0 {1} \
        CONFIG.PCW_UART0_PERIPHERAL_ENABLE {1} \
        CONFIG.PCW_UART0_UART0_IO {MIO 14 .. 15} \
        CONFIG.PCW_ENET0_PERIPHERAL_ENABLE {1} \
        CONFIG.PCW_ENET0_ENET0_IO {MIO 16 .. 27} \
        CONFIG.PCW_SD0_PERIPHERAL_ENABLE {1} \
        CONFIG.PCW_SD0_SD0_IO {MIO 40 .. 45} \
        CONFIG.PCW_USB0_PERIPHERAL_ENABLE {1} \
        CONFIG.PCW_USB0_USB0_IO {MIO 28 .. 39} \
        CONFIG.PCW_I2C0_PERIPHERAL_ENABLE {1} \
        CONFIG.PCW_I2C0_I2C0_IO {MIO 50 .. 51} \
    ] [get_bd_cells processing_system7_0]

    # Make DDR and FIXED_IO external
    apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 \
        -config {make_external "FIXED_IO, DDR" Master "Disable" Slave "Disable" } \
        [get_bd_cells processing_system7_0]
}

# ── Validate and save ─────────────────────────────────────────────────────
validate_bd_design
save_bd_design

# ── Generate wrapper and output products ──────────────────────────────────
make_wrapper -files [get_files ${project_dir}/${project_name}.srcs/sources_1/bd/system/system.bd] -top
import_files -force -norecurse ${project_dir}/${project_name}.srcs/sources_1/bd/system/hdl/system_wrapper.v

# ── Run synthesis and implementation ──────────────────────────────────────
# Uncomment to run the full flow:
# launch_runs synth_1 -jobs 4
# wait_on_run synth_1
# launch_runs impl_1 -jobs 4
# wait_on_run impl_1
# launch_runs impl_1 -to_step write_bitstream -jobs 4
# wait_on_run impl_1

puts "INFO: Project created at ${project_dir}"
puts "INFO: Block design 'system' created with Zynq-7000 PS"
puts "INFO: Next steps:"
puts "  1. Open the project in Vivado GUI: vivado ${project_dir}/${project_name}.xpr"
puts "  2. Customize the PS configuration for your board"
puts "  3. Add PL peripherals (AXI GPIO, DMA, custom IP)"
puts "  4. Run synthesis and implementation"
puts "  5. Generate bitstream and export hardware (.xsa) for Vitis"
