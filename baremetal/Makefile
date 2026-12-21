# Makefile — Zynq-7020 baremetal firmware
#
# Targets:
#   make          — build build/baremetal.elf + build/baremetal.bin
#   make clean    — remove build outputs
#   make dump     — disassemble the ELF
#   make flash    — load via OpenOCD JTAG (requires board connected)

CROSS   ?= arm-none-eabi-
CC      := $(CROSS)gcc
OBJCOPY := $(CROSS)objcopy
OBJDUMP := $(CROSS)objdump
SIZE    := $(CROSS)size

BUILD   := ../build
TARGET  := $(BUILD)/baremetal

# Zynq-7020: Cortex-A9, ARMv7-A, hardfloat, no OS
CFLAGS  := -mcpu=cortex-a9 -mfpu=neon -mfloat-abi=hard \
           -marm -O2 -g -Wall -Wextra \
           -ffreestanding -nostdlib -nostartfiles \
           -Iinclude

LDFLAGS := -T linker.ld -nostdlib -Wl,--build-id=none \
           -Wl,-Map=$(TARGET).map
LDLIBS  := -lgcc

SRCS_S  := startup.S
SRCS_C  := $(wildcard src/*.c)

OBJS    := $(patsubst %.S,$(BUILD)/%.o,$(SRCS_S)) \
           $(patsubst src/%.c,$(BUILD)/%.o,$(SRCS_C))

all: $(TARGET).elf $(TARGET).bin
	@$(SIZE) $(TARGET).elf

$(BUILD):
	@mkdir -p $(BUILD)

$(BUILD)/%.o: %.S | $(BUILD)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD)/%.o: src/%.c | $(BUILD)
	$(CC) $(CFLAGS) -c $< -o $@

$(TARGET).elf: $(OBJS) linker.ld
	$(CC) $(CFLAGS) $(LDFLAGS) $(OBJS) $(LDLIBS) -o $@

$(TARGET).bin: $(TARGET).elf
	$(OBJCOPY) -O binary $< $@

dump: $(TARGET).elf
	$(OBJDUMP) -d $< > $(TARGET).dis
	@echo "Disassembly written to $(TARGET).dis"

flash: $(TARGET).elf
	@echo "Flashing via OpenOCD — ensure board is connected via JTAG"
	openocd -f interface/ftdi/digilent-hs1.cfg \
	        -f target/zynq_7000.cfg \
	        -c "init; targets; load_image $(TARGET).elf; resume 0x00100000; shutdown"

clean:
	rm -rf $(BUILD)

.PHONY: all clean dump flash
