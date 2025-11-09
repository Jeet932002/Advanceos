# AdvancedOS Makefile
# Build system for a secure, user-friendly operating system

# Architecture and toolchain configuration
ARCH ?= x86_64
TARGET = $(ARCH)-elf

# Cross-compiler setup
CC = $(TARGET)-gcc
CXX = $(TARGET)-g++
AS = nasm
LD = $(TARGET)-gcc
AR = $(TARGET)-ar
OBJCOPY = $(TARGET)-objcopy

# Compiler flags for security and optimization
CFLAGS = -std=c11 -ffreestanding -fno-pic -m64 -mno-red-zone
CFLAGS += -Wall -Wextra -Werror -nostdlib -nostdinc -fno-builtin
CFLAGS += -DSECURITY_HARDENED -DUSER_FRIENDLY_MODE
CFLAGS += -O2 -g

# Assembler flags
ASFLAGS = -felf64

# Linker flags
LDFLAGS = -T bootloader/linker.ld -nostdlib -ffreestanding -lgcc -Wl,-melf_x86_64

# Directories
KERNEL_DIR = kernel
UI_DIR = ui
SECURITY_DIR = security
DRIVERS_DIR = drivers
USERLAND_DIR = userland
BUILD_DIR = build
BIN_DIR = bin
ISO_DIR = $(BUILD_DIR)/iso

# Source files
KERNEL_C_SOURCES = kernel/core/main.c kernel/core/serial.c
BOOTLOADER_ASM_SOURCES = bootloader/boot.s

# Object files
KERNEL_OBJECTS = $(patsubst %.c, $(BUILD_DIR)/%.o, $(KERNEL_C_SOURCES))
BOOTLOADER_OBJECTS = $(patsubst %.s, $(BUILD_DIR)/%.o, $(BOOTLOADER_ASM_SOURCES))
ALL_OBJECTS = $(KERNEL_OBJECTS) $(BOOTLOADER_OBJECTS)

# Targets
.PHONY: all clean kernel bootloader test run debug help iso

all: iso

help:
	@echo "AdvancedOS Build System"
	@echo "======================="
	@echo "Available targets:"
	@echo "  all        - Build entire OS (default)"
	@echo "  iso        - Build bootable ISO image"
	@echo "  kernel     - Build kernel only"
	@echo "  bootloader - Build bootloader"
	@echo "  ui         - Build user interface"
	@echo "  security   - Build security components"
	@echo "  test       - Run test suite"
	@echo "  run        - Run OS in QEMU"
	@echo "  debug      - Run OS in QEMU with debugging"
	@echo "  clean      - Clean build artifacts"
	@echo "  help       - Show this help message"

# Create build directories
$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)
	mkdir -p $(BIN_DIR)
	mkdir -p $(ISO_DIR)/boot/grub

# ISO build
iso: $(BIN_DIR)/advancedos.iso

$(BIN_DIR)/advancedos.iso: $(BIN_DIR)/kernel.bin bootloader/grub.cfg
	mkdir -p $(ISO_DIR)/boot/grub
	cp $< $(ISO_DIR)/boot/kernel.bin
	cp bootloader/grub.cfg $(ISO_DIR)/boot/grub/grub.cfg
	grub-mkrescue -o $@ $(ISO_DIR)

# Kernel build
kernel: $(BIN_DIR)/kernel.bin

$(BIN_DIR)/kernel.bin: $(ALL_OBJECTS)
	@mkdir -p $(BIN_DIR)
	@echo "Linking kernel..."
	$(LD) $(LDFLAGS) -o $@ $^

# Compile C source files
$(BUILD_DIR)/%.o: %.c
	@mkdir -p $(dir $@)
	@echo "Compiling $<..."
	$(CC) $(CFLAGS) -c $< -o $@

# Compile assembly source files
$(BUILD_DIR)/%.o: %.s
	@mkdir -p $(dir $@)
	@echo "Assembling $<..."
	$(AS) $(ASFLAGS) -o $@ $<

# Bootloader build
bootloader: $(BUILD_DIR)
	@echo "Building secure bootloader..."
	# TODO: Add bootloader compilation rules

# User interface build
ui: $(BUILD_DIR)
	@echo "Building user-friendly interface..."
	# TODO: Add UI compilation rules

# Security components
security: $(BUILD_DIR)
	@echo "Building advanced security framework..."
	# TODO: Add security component compilation rules

# Testing
test:
	@echo "Running AdvancedOS test suite..."
	# TODO: Add test execution rules

# Run in emulator
run: iso
	@echo "Starting AdvancedOS in QEMU..."
	qemu-system-x86_64 -cdrom $(BIN_DIR)/advancedos.iso

# Debug mode
debug: iso
	@echo "Starting AdvancedOS in debug mode..."
	qemu-system-x86_64 -cdrom $(BIN_DIR)/advancedos.iso -s -S -nographic

# Serial output
serial: iso
	qemu-system-x86_64 -cdrom $(BIN_DIR)/advancedos.iso -serial file:serial.log -nographic

# Clean build
clean:
	@echo "Cleaning build artifacts..."
	rm -rf $(BUILD_DIR) $(BIN_DIR)

# Install cross-compiler (if needed)
install-toolchain:
	@echo "Installing cross-compiler toolchain..."
	@echo "Please follow instructions at: https://wiki.osdev.org/GCC_Cross-Compiler"
