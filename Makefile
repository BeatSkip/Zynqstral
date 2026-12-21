# Top-level Makefile — zynqstral Zynq-7020 firmware
#
#   make            — build everything (baremetal + device tree)
#   make baremetal  — build baremetal firmware only
#   make dtb        — compile device tree blob
#   make clean      — clean all build outputs
#   make check      — verify toolchain is present

.PHONY: all baremetal dtb clean check

all: baremetal dtb

baremetal:
	$(MAKE) -C baremetal

dtb:
	@mkdir -p build
	dtc -I dts -O dtb -o build/zynq-7020.dtb linux/device-trees/zynq-7020.dts
	@echo "DTB written to build/zynq-7020.dtb"

clean:
	$(MAKE) -C baremetal clean
	rm -f build/zynq-7020.dtb

check:
	@echo "=== Toolchain check ==="
	@for t in arm-none-eabi-gcc arm-linux-gnueabihf-gcc dtc mkimage openocd; do \
	    if command -v $$t >/dev/null 2>&1; then \
	        echo "  OK      $$t"; \
	    else \
	        echo "  MISSING $$t"; \
	    fi; \
	done
	@echo ""
	@echo "=== Xilinx tools ==="
	@bash -c 'source scripts/xilinx_env.sh 2>/dev/null; \
	for t in vivado bootgen vitis; do \
	    if command -v $$t >/dev/null 2>&1; then \
	        echo "  OK      $$t"; \
	    else \
	        echo "  MISSING $$t  (run: source scripts/xilinx_env.sh)"; \
	    fi; \
	done'
