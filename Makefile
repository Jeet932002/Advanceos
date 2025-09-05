# AdvancedOS Makefile
# Build system for a secure, user-friendly operating system

# Architecture and toolchain configuration
ARCH ?= x86_64
TARGET = $(ARCH)-elf

# Cross-compiler setup
CC = $(TARGET)-gcc
CXX = $(TARGET)-g++
AS = $(TARGET)-as
LD = $(TARGET)-ld
AR = $(TARGET)-ar
OBJCOPY = $(TARGET)-objcopy

# Compiler flags for security and optimization
CFLAGS = -std=c11 -ffreestanding -fno-pic -mno-red-zone
CFLAGS += -Wall -Wextra -Werror -nostdlib -nostdinc -fno-builtin
CFLAGS += -mno-mmx -mno-sse -mno-sse2 -mcmodel=kernel
CFLAGS += -DSECURITY_HARDENED -DUSER_FRIENDLY_MODE
CFLAGS += -O2 -g

# Assembler flags
ASFLAGS = --32

# Linker flags
LDFLAGS = -T bootloader/linker.ld -nostdlib -lgcc

# Directories
KERNEL_DIR = kernel
UI_DIR = ui
SECURITY_DIR = security
DRIVERS_DIR = drivers
USERLAND_DIR = userland
BUILD_DIR = build
BIN_DIR = bin

# Source files
KERNEL_C_SOURCES = kernel/core/main.c kernel/mm/memory.c kernel/proc/process.c
SECURITY_C_SOURCES = security/security.c security/crypto/crypto.c
UI_C_SOURCES = ui/desktop/desktop.c
BOOTLOADER_ASM_SOURCES = bootloader/boot.s

# Object files
KERNEL_OBJECTS = $(KERNEL_C_SOURCES:.c=.o) $(SECURITY_C_SOURCES:.c=.o) $(UI_C_SOURCES:.c=.o)
BOOTLOADER_OBJECTS = $(BOOTLOADER_ASM_SOURCES:.s=.o)

# Targets
.PHONY: all clean kernel bootloader ui security test run debug help

all: kernel bootloader ui

help:
	@echo "AdvancedOS Build System"
	@echo "======================="
	@echo "Available targets:"
	@echo "  all        - Build entire OS (default)"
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

# Kernel build
kernel: $(BUILD_DIR) $(BIN_DIR)/kernel.bin
	@echo "AdvancedOS kernel built successfully"

$(BIN_DIR)/kernel.bin: $(KERNEL_OBJECTS) $(BOOTLOADER_OBJECTS)
	@echo "Linking kernel..."
	$(LD) $(LDFLAGS) -o $@ $^

# Compile C source files
%.o: %.c
	@echo "Compiling $<..."
	$(CC) $(CFLAGS) -c $< -o $@

# Compile assembly source files
%.o: %.s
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
run: all
	@echo "Starting AdvancedOS in QEMU..."
	# qemu-system-x86_64 -cdrom $(BIN_DIR)/advancedos.iso

# Debug mode
debug: all
	@echo "Starting AdvancedOS in debug mode..."
	# qemu-system-x86_64 -cdrom $(BIN_DIR)/advancedos.iso -s -S

# Clean build
clean:
	@echo "Cleaning build artifacts..."
	rm -rf $(BUILD_DIR) $(BIN_DIR)
	find . -name "*.o" -delete
	find . -name "*.d" -delete

# Install cross-compiler (if needed)
install-toolchain:
	@echo "Installing cross-compiler toolchain..."
	@echo "Please follow instructions at: https://wiki.osdev.org/GCC_Cross-Compiler"
