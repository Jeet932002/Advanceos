# AdvancedOS Installation Guide

This guide covers all installation methods and files for AdvancedOS, a hybrid operating system combining the best of macOS and Windows 11.

## 📁 Installation Files Overview

Your AdvancedOS project now includes a comprehensive suite of installation tools:

### Core Installation Scripts
- **`install.ps1`** - Advanced PowerShell installer for Windows
- **`install.bat`** - Simple batch file installer for Windows  
- **`install.sh`** - Cross-platform installer for Linux/macOS
- **`installer.inf`** - Configuration file for the graphical installer
- **`vm-deploy.ps1`** - Virtual machine deployment and testing script

### Build System
- **`tools/build.ps1`** - PowerShell build script
- **`tools/installer.c`** - Graphical installer source code
- **`Makefile`** - GNU Make build system

## 🚀 Quick Start

### Windows Users (Recommended)
```powershell
# Run as Administrator
.\install.ps1 -CreateISO -AutoStart
```

### Linux/macOS Users
```bash
# Make executable and run
chmod +x install.sh
./install.sh --iso --vm
```

### Simple Windows Installation
```cmd
# Run as Administrator  
install.bat --iso --vm
```

## 📋 Installation Methods

### Method 1: Advanced PowerShell Installer (Windows)

**Features:**
- ✅ Automatic prerequisite installation (Chocolatey, MinGW, QEMU)
- ✅ Cross-compiler setup and validation
- ✅ ISO creation with professional boot menu
- ✅ Virtual machine deployment
- ✅ Comprehensive error handling and logging
- ✅ Multiple installation modes

**Usage:**
```powershell
# Full installation with development tools
.\install.ps1 -DeveloperMode -CreateISO -DeployVM

# Quick installation without prerequisites
.\install.ps1 -SkipPrerequisites -QuickSetup -CreateISO

# Clean rebuild
.\install.ps1 -Clean -CreateISO
```

**Options:**
- `-SkipPrerequisites` - Skip automatic prerequisite installation
- `-QuickSetup` - Skip welcome screen and confirmations
- `-DeveloperMode` - Install additional development tools (VS Code, debugging tools)
- `-CreateISO` - Build bootable ISO image
- `-DeployVM` - Start AdvancedOS in virtual machine after build
- `-Clean` - Clean previous build artifacts

### Method 2: Cross-Platform Shell Script (Linux/macOS)

**Features:**
- ✅ Multi-distro Linux support (Ubuntu, CentOS, Arch, etc.)
- ✅ macOS support with Homebrew integration
- ✅ Automatic cross-compiler building from source
- ✅ Package manager detection (apt, yum, pacman, brew)
- ✅ Virtual machine integration

**Usage:**
```bash
# Standard installation
./install.sh

# Development setup with VM testing
./install.sh --developer --vm

# Quick build with ISO creation
./install.sh --quick --iso

# Custom installation path
./install.sh --install-path /opt/advancedos --iso
```

**Options:**
- `--skip-prerequisites` - Skip package installation
- `--quick` - Skip interactive prompts
- `--developer` - Install development packages
- `--iso` - Build ISO image
- `--vm` - Start VM after build
- `--clean` - Clean previous build

### Method 3: Simple Batch Installer (Windows)

**Features:**
- ✅ No PowerShell execution policy restrictions
- ✅ Automatic fallback to PowerShell when available
- ✅ Basic system validation
- ✅ Compatible with older Windows versions

**Usage:**
```cmd
# Basic installation
install.bat

# With ISO creation
install.bat --iso

# Developer mode with VM
install.bat --developer --vm
```

### Method 4: Virtual Machine Deployment

**Features:**
- ✅ Support for QEMU, VirtualBox, VMware, Hyper-V
- ✅ Hardware acceleration detection
- ✅ Automated VM configuration
- ✅ Snapshot creation
- ✅ Multiple display modes

**Usage:**
```powershell
# Create QEMU VM with default settings
.\vm-deploy.ps1

# Create VirtualBox VM with GUI
.\vm-deploy.ps1 -VMType VirtualBox -EnableGUI -AutoStart

# High-performance setup
.\vm-deploy.ps1 -RAM 8192 -CPUs 4 -EnableAcceleration

# List existing VMs
.\vm-deploy.ps1 -ListVMs

# Delete a VM
.\vm-deploy.ps1 -DeleteVM -VMName "AdvancedOS-Test"
```

## 🔧 System Requirements

### Minimum Requirements
- **OS**: Windows 10+, Linux (any modern distro), macOS 10.14+
- **RAM**: 4 GB (8 GB recommended)
- **Storage**: 5 GB free space for build, 25 GB for installation
- **CPU**: x86_64 with virtualization support (recommended)

### Required Software (Auto-installed)
- **Compiler**: GCC cross-compiler toolchain
- **Assembler**: NASM
- **Build Tools**: GNU Make or MSBuild
- **Version Control**: Git
- **Virtualization**: QEMU (recommended) or VirtualBox/VMware

## 📦 Build Products

After successful installation, you'll have:

### Generated Files
```
AdvancedOS/
├── bin/
│   ├── kernel.bin              # AdvancedOS kernel binary
│   ├── advancedos.iso          # Bootable ISO image
│   └── advancedos-filesystem/  # ISO file structure
├── build/                      # Build artifacts
├── run-vm.{bat,sh}            # VM launcher scripts
├── create-usb.{ps1,sh}        # USB creation tools
└── installation-summary.txt   # Installation report
```

### ISO Features
- **Hybrid Boot**: Support for both UEFI and Legacy BIOS
- **Driver Package**: Comprehensive hardware support
- **Multiple Boot Options**: Normal, Safe Mode, Debug Mode
- **Recovery Environment**: Built-in system recovery tools
- **Accessibility**: Screen reader and high contrast support

## 🖥️ Installation Process

### 1. Build Phase
- Cross-compiler validation
- Source code compilation  
- Kernel and driver building
- ISO image creation
- File system generation

### 2. Virtual Machine Testing
- VM creation and configuration
- Hardware detection simulation
- Boot process validation
- Driver loading verification

### 3. Physical Installation
- Boot from ISO or USB
- Hardware detection and driver installation
- Disk partitioning and formatting
- System file installation
- User account creation
- Boot loader configuration

## 🎨 Graphical Installer Features

The graphical installer (`tools/installer.c`) provides:

### UI Elements
- **Hybrid Design**: Combines macOS elegance with Windows 11 functionality
- **Accessibility**: Full keyboard navigation and screen reader support
- **Theming**: Light/dark modes with system integration
- **Animations**: Smooth transitions and progress indicators

### Installation Steps
1. **Welcome Screen** - Feature overview and system requirements
2. **License Agreement** - MIT license acceptance
3. **Language/Keyboard** - Localization setup
4. **Hardware Detection** - Automatic driver identification
5. **Disk Selection** - Storage device configuration
6. **Partitioning** - Custom or automatic partitioning
7. **User Account** - Administrative account creation
8. **Network Setup** - WiFi and ethernet configuration
9. **System Settings** - UI style and preferences
10. **Driver Installation** - Hardware support setup
11. **File Installation** - System file deployment
12. **Boot Loader** - GRUB configuration
13. **Final Configuration** - System optimization
14. **Installation Complete** - Success confirmation

## 🌍 Multi-Language Support

Supported languages in the installer:
- **English** (United States)
- **Spanish** (España) 
- **French** (France)
- **German** (Deutschland)
- **Japanese** (日本語)
- **Korean** (한국어)
- **Chinese Simplified** (简体中文)
- **Chinese Traditional** (繁體中文)

## 🔒 Security Features

### Build Security
- **Code Signing**: Kernel and driver signature validation
- **Secure Build**: Hardened compilation flags
- **Dependency Verification**: Package integrity checking

### Installation Security  
- **Secure Boot**: UEFI Secure Boot compatibility
- **TPM Support**: Trusted Platform Module integration
- **Disk Encryption**: BitLocker/LUKS full disk encryption
- **User Isolation**: Principle of least privilege

## 🐛 Troubleshooting

### Common Issues

**Build Failures:**
```powershell
# Clean and rebuild
.\install.ps1 -Clean -CreateISO

# Check cross-compiler
x86_64-elf-gcc --version

# View detailed logs
Get-Content $env:TEMP\AdvancedOS-Install.log
```

**VM Issues:**
```powershell
# Check virtualization support
.\vm-deploy.ps1 -ShowStatus

# Try different VM type
.\vm-deploy.ps1 -VMType VirtualBox -EnableGUI
```

**Hardware Issues:**
- Enable virtualization in BIOS
- Disable Hyper-V if using VirtualBox/VMware
- Ensure sufficient RAM and disk space

### Getting Help

- **Documentation**: `docs/USER_GUIDE.md`
- **Build Logs**: Check generated log files
- **VM Logs**: Review VM deployment logs
- **Issue Tracking**: GitHub repository issues

## 🔄 Update and Maintenance

### Updating AdvancedOS
```powershell
# Pull latest changes
git pull origin main

# Clean rebuild
.\install.ps1 -Clean -CreateISO

# Update VM
.\vm-deploy.ps1 -DeleteVM -VMName "AdvancedOS-Test"
.\vm-deploy.ps1 -AutoStart
```

### Maintenance Scripts
- **Log Cleanup**: Automatic log rotation
- **VM Management**: Snapshot creation and restoration  
- **Build Cache**: Incremental compilation support

## 📊 Performance Optimization

### Build Performance
- **Parallel Compilation**: Uses all CPU cores
- **Incremental Builds**: Only rebuilds changed components
- **Caching**: Dependency and tool caching

### Runtime Performance  
- **Hardware Acceleration**: KVM/WHPX virtualization
- **Memory Optimization**: Dynamic memory allocation
- **SSD Optimization**: TRIM support and optimization

## 🏗️ Development Workflow

### For Contributors
```bash
# Fork and clone repository
git clone https://github.com/your-fork/AdvancedOS.git
cd AdvancedOS

# Install development environment
./install.sh --developer

# Make changes and test
./install.sh --clean --iso
./vm-deploy.ps1 -AutoStart

# Submit pull request
git commit -am "Your changes"
git push origin your-branch
```

### Build System Integration
- **CI/CD**: GitHub Actions integration
- **Testing**: Automated VM testing
- **Packaging**: Release artifact generation

## 📈 Future Roadmap

### Planned Features
- **Network Installation**: PXE boot support
- **Cloud Deployment**: AWS/Azure VM images
- **Container Support**: Docker and Podman integration
- **Mobile Support**: ARM64 architecture
- **IoT Integration**: Embedded device support

### Installation Improvements
- **GUI Installer**: Native Windows/Linux setup applications
- **Unattended Install**: Fully automated deployment
- **Rollback Support**: System restore capabilities
- **Multi-boot**: Enhanced dual-boot configuration

---

## 🎉 Conclusion

AdvancedOS provides multiple installation paths to suit different users and use cases. Whether you're a developer wanting the full toolchain or a user looking for a simple installation, we've got you covered.

The hybrid design philosophy extends to our installation system - combining the robustness of enterprise deployment tools with the simplicity of consumer installers.

**Ready to experience the future of computing? Choose your installation method above and get started!**

---

*AdvancedOS - Where macOS elegance meets Windows 11 power* 🚀
