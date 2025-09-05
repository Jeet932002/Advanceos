# WARP.md

This file provides guidance to WARP (warp.dev) when working with code in this repository.

## Project Overview

AdvancedOS is an experimental operating system project focused on combining advanced security features with exceptional ease of use. This is an early-stage OS development project implementing a microkernel architecture with emphasis on:

- **Security-first design**: Hardware-accelerated encryption, zero-trust architecture, micro-isolation
- **User-friendly interface**: Hybrid macOS + Windows 11 UI design with accessibility-first principles  
- **Modern architecture**: Microkernel design for stability and modularity

The project is currently in early development phase with basic kernel initialization and framework structure in place.

## Build System & Development Commands

### Primary Build System - PowerShell (Windows)

The project uses PowerShell scripts as the primary build system on Windows:

```powershell
# Main installation and build
.\install.ps1                    # Full system setup with prerequisites
.\install.ps1 -QuickSetup        # Quick build without full setup
.\install.ps1 -DeveloperMode     # Developer-focused installation
.\install.ps1 -CreateISO         # Build and create bootable ISO
.\install.ps1 -Clean             # Clean build

# Quick ISO building
.\build-iso.ps1                  # Build bootable ISO
.\build-iso.ps1 -Clean           # Clean build and rebuild ISO
.\build-iso.ps1 -Verbose         # Verbose output

# Generate bootable media
.\generate-iso.ps1               # Alternative ISO generator

# VirtualBox and VM setup
.\vbox-setup.ps1                 # VirtualBox configuration help
.\vbox-helper.ps1                # VirtualBox troubleshooting
.\vm-deploy.ps1                  # Full VM deployment script

# Quick testing
.\test-advancedos.bat            # Simple kernel test (generated)
```

### Legacy Build System - Make (Cross-platform)

```bash
# Core development commands
make all          # Build entire OS (default target)
make kernel       # Build kernel only
make bootloader   # Build bootloader
make ui           # Build user interface components
make security     # Build security framework
make clean        # Clean all build artifacts

# Testing and execution
make test         # Run test suite
make run          # Run OS in QEMU emulator
make debug        # Run OS in QEMU with debugging enabled

# Utilities
make help         # Show all available targets
make install-toolchain  # Get cross-compiler setup instructions
```

**Note**: The Makefile has placeholder TODO sections. PowerShell scripts provide working build functionality.

## Architecture Overview

### Directory Structure and Components

- **`kernel/`**: Core OS kernel
  - `core/`: Main kernel entry point and initialization (`kernel.c`)
  - `mm/`: Memory management subsystem
  - `proc/`: Process management
  
- **`security/`**: Security framework with comprehensive API
  - `crypto/`: Cryptographic functions
  - `access-control/`: Access control systems
  - Key file: `security.h` - Defines security levels, event types, and comprehensive security API
  
- **`ui/`**: User interface framework
  - `desktop/`: Desktop environment implementation
  - `widgets/`: UI controls and components
  - `themes/`: Visual themes and styling
  - Key file: `ui.h` - Defines hybrid macOS + Windows 11 UI framework with 50+ color definitions
  - Implements power-efficient rendering with battery-aware effects
  - Supports both macOS-style (dock, menubar, traffic lights) and Windows 11 elements (taskbar, fluent design)
  - 100+ UI element types including hybrid notification systems and modern controls

- **`drivers/`**: Hardware drivers
  - `display/`: Graphics and display drivers
  - `input/`: Input device drivers (keyboard, mouse, touch)
  - `storage/`: Storage device drivers

- **`userland/`**: User-space applications
  - `shell/`: Command line interface
  - `apps/`: Built-in applications

- **`bootloader/`**: System bootloader implementation
- **`filesystem/`**: File system implementation  
- **`network/`**: Network stack
- **`accessibility/`**: Accessibility features
- **`config/`**: Configuration management
- **`tools/`**: Development and build utilities
- **`tests/`**: Test suites
- **`docs/`**: Documentation

### Key Architecture Principles

1. **Microkernel Design**: Modular architecture with separate kernel, UI, and security subsystems
2. **Security Integration**: Security framework deeply integrated with UI and kernel - see `security.h` for comprehensive API
3. **Accessibility-First UI**: UI framework designed with accessibility as core requirement (`ui.h` includes accessibility labels, high contrast mode, text-to-speech)
4. **Hardware Security**: Emphasis on hardware-accelerated security features (trusted boot, hardware encryption)
5. **Location-Aware Features**: System includes location-based functionality for pricing and regional customization
6. **Multi-Factor Pricing**: Architecture supports complex pricing models based on quantity, requirements, location, and material costs

## Development Environment Requirements

### Prerequisites
- Cross-compiler toolchain (GCC or Clang targeting x86_64-elf)
- QEMU for testing and emulation  
- NASM assembler
- Make build system

### Toolchain Setup
Run `make install-toolchain` for cross-compiler setup instructions, or refer to: https://wiki.osdev.org/GCC_Cross-Compiler

### Target Architecture
- Primary target: x86_64
- Architecture configured via `ARCH` variable in Makefile
- Cross-compilation target: `x86_64-elf`

## Security and Hardening

The project implements extensive security hardening:

**Compiler Flags**: 
- Stack protection, fortification, PIE, RELRO
- Defined in Makefile with `-fstack-protector-strong -D_FORTIFY_SOURCE=2 -fPIE`

**Security Framework**: Comprehensive API in `security/security.h`:
- Multi-level security (MINIMAL to MAXIMUM)
- Threat detection and response
- Hardware security integration (secure enclaves, trusted boot)
- User-friendly security interface with explanatory prompts

## Current Implementation Status

**Implemented**:
- Basic kernel entry point with VGA text output (`kernel/core/kernel.c`)
- Security framework API definition (`security/security.h`)
- UI framework API with accessibility features (`ui/ui.h`)
- Build system structure (Makefile with targets)

**TODO/Placeholder Areas**:
- Actual build rules in Makefile (currently placeholder comments)
- Memory management implementation
- Driver implementations
- Bootloader code
- File system implementation
- Network stack

## Working with This Codebase

### Code Style and Patterns
- Headers include comprehensive documentation comments
- Function naming follows descriptive patterns (e.g., `init_security_framework`, `security_check_permission`)
- Emphasis on user-friendly error messages and clear feedback
- Security-conscious coding with input validation expectations

### Key Integration Points
- **Security-UI Integration**: UI framework includes security notification functions (`ui_show_security_notification`, `ui_prompt_security_decision`)
- **Kernel-Security Integration**: Kernel initializes security framework as first priority
- **Accessibility Integration**: UI framework has built-in accessibility support, not added as afterthought

### Testing Considerations
- OS development requires emulator testing (QEMU)
- Hardware-dependent features need emulation or actual hardware
- Security features may require specific hardware capabilities

When working on this codebase, focus on the integration between security, usability, and accessibility - these are the core differentiating principles of AdvancedOS.

## Deployment and Testing

### Primary Deployment - PowerShell Scripts

The project includes comprehensive deployment automation:

```powershell
# Complete installation with prerequisites
.\install.ps1                    # Full system setup (requires Admin)
.\install.ps1 -QuickSetup        # Fast build without full setup
.\install.ps1 -DeveloperMode     # Developer-focused installation
.\install.ps1 -CreateISO         # Build and create bootable ISO
.\install.ps1 -DeployVM          # Deploy to virtual machine

# Quick ISO generation
.\build-iso.ps1                  # Build bootable ISO (primary method)
.\build-iso.ps1 -Clean           # Clean build and rebuild
.\generate-iso.ps1               # Alternative ISO generator
```

### VM Testing Solutions

**VirtualBox Issues**: The minimal ISO approach has limitations with VirtualBox:

```powershell
# VirtualBox troubleshooting
.\vbox-setup.ps1                 # Detailed VirtualBox setup guide
.\vbox-helper.ps1                # Troubleshooting and alternatives
```

**Recommended VM Solutions**:
1. **VMware Player** (best compatibility) - handles custom OS images better than VirtualBox
2. **Hyper-V** (Windows Pro/Enterprise) - native Windows virtualization
3. **QEMU** (if installed) - lightweight emulation
4. **Linux-in-VirtualBox** approach - test AdvancedOS kernel inside a Linux VM

### Physical Hardware Deployment

1. Create bootable USB with Rufus using `bin/advancedos.iso`
2. Boot target machine from USB
3. Follow AdvancedOS installation wizard
4. Complete setup and configuration

See `DEPLOYMENT_GUIDE.md` for detailed deployment instructions.

### Build Artifacts and Verification

Successful builds produce:
- `bin/kernel.bin` - AdvancedOS kernel binary (~3.6KB when built)
- `bin/advancedos.iso` - Bootable ISO image
- `build/` - Intermediate object files
- `iso/` - ISO staging directory with GRUB configuration

```powershell
# Verify build success
.\test-advancedos.bat            # Shows kernel info and testing options
```

### System Requirements

**Minimum**: x86_64 processor, 4 GB RAM, 25 GB storage, VGA graphics
**Recommended**: Multi-core x86_64, 8 GB RAM, SSD storage, modern graphics

### Common Development Workflows

```powershell
# Quick development cycle
.\build-iso.ps1 -Clean           # Clean build
.\vbox-helper.ps1                # Check deployment options

# Full deployment cycle
.\install.ps1 -DeveloperMode     # Setup development environment
.\vm-deploy.ps1                  # Deploy to VM for testing
```

## Key Files for WARP Understanding

### Critical Architecture Files
- `security/security.h` - Complete security API (77 lines, comprehensive)
- `ui/ui.h` - Hybrid UI framework (200+ lines, macOS + Windows 11 design)
- `kernel/core/` - Kernel entry points and initialization
- `Makefile` - Cross-platform build definitions (132 lines)

### Build and Deployment Scripts
- `install.ps1` - Primary installer (200+ lines with professional error handling)
- `build-iso.ps1` - Working ISO builder (200+ lines)
- `DEPLOYMENT_GUIDE.md` - Comprehensive deployment documentation
- `vbox-setup.ps1`, `vbox-helper.ps1` - VirtualBox troubleshooting

### Documentation
- `README.md` - Project overview and structure
- `INSTALLATION.md` - Installation procedures
- `DEPLOYMENT_GUIDE.md` - VM and hardware deployment
- `docs/` - Additional technical documentation
