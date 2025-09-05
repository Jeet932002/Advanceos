#!/bin/bash

# AdvancedOS Installation Script for Linux/macOS
# ===============================================
# 
# Cross-platform installer that sets up prerequisites, builds AdvancedOS,
# and creates installation media on Unix-like systems
#
# Usage: ./install.sh [options]
# Requires: sudo privileges for system package installation

set -e  # Exit on any error

# Configuration
readonly PROJECT_NAME="AdvancedOS"
readonly VERSION="1.0.0-dev"
readonly TARGET="x86_64-elf"
readonly REQUIRED_SPACE_GB=5
readonly LOG_FILE="/tmp/advancedos-install.log"

# Color definitions
readonly COLOR_TITLE='\033[1;35m'    # Magenta
readonly COLOR_SUCCESS='\033[1;32m'  # Green
readonly COLOR_INFO='\033[1;36m'     # Cyan
readonly COLOR_WARNING='\033[1;33m'  # Yellow
readonly COLOR_ERROR='\033[1;31m'    # Red
readonly COLOR_RESET='\033[0m'       # Reset

# Global counters
ERROR_COUNT=0
WARNING_COUNT=0

# Command line options
SKIP_PREREQUISITES=false
QUICK_SETUP=false
DEVELOPER_MODE=false
CREATE_ISO=false
DEPLOY_VM=false
CLEAN_BUILD=false
INSTALL_PATH="/opt/advancedos"

#=============================================================================
# Logging and Output Functions
#=============================================================================

log_message() {
    local level="$1"
    local message="$2"
    local color="$3"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    echo -e "${color}[$timestamp] [$level] $message${COLOR_RESET}"
    echo "[$timestamp] [$level] $message" >> "$LOG_FILE"
    
    case "$level" in
        "ERROR") ((ERROR_COUNT++)) ;;
        "WARNING") ((WARNING_COUNT++)) ;;
    esac
}

print_title() {
    local title="$1"
    local border=$(printf '=%.0s' $(seq 1 $((${#title} + 4))))
    
    echo ""
    echo -e "${COLOR_TITLE}$border${COLOR_RESET}"
    echo -e "${COLOR_TITLE}  $title  ${COLOR_RESET}"
    echo -e "${COLOR_TITLE}$border${COLOR_RESET}"
    echo ""
}

print_step() {
    log_message "INFO" "🔄 $1" "$COLOR_INFO"
}

print_success() {
    log_message "SUCCESS" "✅ $1" "$COLOR_SUCCESS"
}

print_warning() {
    log_message "WARNING" "⚠️  $1" "$COLOR_WARNING"
}

print_error() {
    log_message "ERROR" "❌ $1" "$COLOR_ERROR"
}

#=============================================================================
# System Detection Functions
#=============================================================================

detect_os() {
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        echo "linux"
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        echo "macos"
    elif [[ "$OSTYPE" == "freebsd"* ]]; then
        echo "freebsd"
    else
        echo "unknown"
    fi
}

detect_linux_distro() {
    if [[ -f /etc/os-release ]]; then
        source /etc/os-release
        echo "$ID"
    elif command -v lsb_release >/dev/null 2>&1; then
        lsb_release -si | tr '[:upper:]' '[:lower:]'
    else
        echo "unknown"
    fi
}

get_package_manager() {
    local os="$1"
    local distro="$2"
    
    case "$os" in
        "linux")
            case "$distro" in
                "ubuntu"|"debian") echo "apt" ;;
                "centos"|"rhel"|"fedora") echo "yum" ;;
                "arch"|"manjaro") echo "pacman" ;;
                "opensuse"|"sles") echo "zypper" ;;
                *) echo "unknown" ;;
            esac
            ;;
        "macos")
            if command -v brew >/dev/null 2>&1; then
                echo "brew"
            else
                echo "none"
            fi
            ;;
        *)
            echo "unknown"
            ;;
    esac
}

#=============================================================================
# System Check Functions
#=============================================================================

check_root() {
    if [[ $EUID -eq 0 ]]; then
        print_error "This script should not be run as root"
        print_error "Run without sudo - the script will ask for sudo when needed"
        exit 1
    fi
    print_success "User privileges check passed"
}

check_sudo() {
    if ! sudo -v >/dev/null 2>&1; then
        print_error "sudo privileges required for system package installation"
        print_error "Please ensure you can run sudo commands"
        exit 1
    fi
    print_success "sudo access verified"
}

check_system_requirements() {
    print_step "Checking system requirements"
    
    local requirements=()
    local os=$(detect_os)
    
    # Check available disk space
    local available_space=$(df . | awk 'NR==2 {print int($4/1024/1024)}')  # Convert KB to GB
    if [[ $available_space -lt $REQUIRED_SPACE_GB ]]; then
        requirements+=("At least ${REQUIRED_SPACE_GB} GB free space required (found ${available_space} GB)")
    fi
    
    # Check RAM
    local ram_gb
    case "$os" in
        "linux")
            ram_gb=$(awk '/MemTotal/ {printf "%.1f", $2/1024/1024}' /proc/meminfo)
            ;;
        "macos")
            ram_gb=$(echo "scale=1; $(sysctl -n hw.memsize) / 1024 / 1024 / 1024" | bc)
            ;;
        *)
            ram_gb="unknown"
            ;;
    esac
    
    if [[ "$ram_gb" != "unknown" ]] && (( $(echo "$ram_gb < 4" | bc -l) )); then
        requirements+=("At least 4 GB RAM required (found ${ram_gb} GB)")
    fi
    
    # Check for required commands
    local required_commands=("gcc" "make" "git" "curl")
    for cmd in "${required_commands[@]}"; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            requirements+=("Required command not found: $cmd")
        fi
    done
    
    if [[ ${#requirements[@]} -gt 0 ]]; then
        print_error "System requirements not met:"
        for req in "${requirements[@]}"; do
            echo -e "  ${COLOR_ERROR}❌ $req${COLOR_RESET}"
        done
        return 1
    fi
    
    print_success "System requirements check passed"
    return 0
}

check_internet_connection() {
    print_step "Testing internet connection"
    
    if curl -s --max-time 10 https://github.com >/dev/null 2>&1; then
        print_success "Internet connection verified"
        return 0
    else
        print_warning "Internet connection test failed"
        print_warning "Some features may not work without internet access"
        return 1
    fi
}

#=============================================================================
# Installation Functions
#=============================================================================

install_homebrew() {
    print_step "Installing Homebrew package manager"
    
    if command -v brew >/dev/null 2>&1; then
        print_success "Homebrew already installed"
        return 0
    fi
    
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    
    if command -v brew >/dev/null 2>&1; then
        print_success "Homebrew installed successfully"
        return 0
    else
        print_error "Homebrew installation failed"
        return 1
    fi
}

install_prerequisites() {
    print_title "Installing Prerequisites"
    
    if $SKIP_PREREQUISITES; then
        print_warning "Skipping prerequisites installation as requested"
        return 0
    fi
    
    local os=$(detect_os)
    local distro=$(detect_linux_distro)
    local pkg_manager=$(get_package_manager "$os" "$distro")
    
    print_step "Detected OS: $os"
    if [[ "$os" == "linux" ]]; then
        print_step "Detected distribution: $distro"
    fi
    print_step "Package manager: $pkg_manager"
    
    local packages=()
    local dev_packages=()
    
    case "$pkg_manager" in
        "apt")
            packages=("build-essential" "nasm" "git" "curl" "wget" "qemu-system-x86")
            if $DEVELOPER_MODE; then
                dev_packages=("gdb" "valgrind" "doxygen" "clang" "llvm")
            fi
            
            print_step "Updating package lists"
            sudo apt update
            
            print_step "Installing required packages"
            sudo apt install -y "${packages[@]}"
            
            if $DEVELOPER_MODE && [[ ${#dev_packages[@]} -gt 0 ]]; then
                print_step "Installing development packages"
                sudo apt install -y "${dev_packages[@]}"
            fi
            ;;
            
        "yum")
            packages=("gcc" "gcc-c++" "make" "nasm" "git" "curl" "wget" "qemu-kvm")
            if $DEVELOPER_MODE; then
                dev_packages=("gdb" "valgrind" "doxygen" "clang" "llvm")
            fi
            
            print_step "Installing required packages"
            sudo yum install -y "${packages[@]}"
            
            if $DEVELOPER_MODE && [[ ${#dev_packages[@]} -gt 0 ]]; then
                print_step "Installing development packages"
                sudo yum install -y "${dev_packages[@]}"
            fi
            ;;
            
        "pacman")
            packages=("base-devel" "nasm" "git" "curl" "wget" "qemu")
            if $DEVELOPER_MODE; then
                dev_packages=("gdb" "valgrind" "doxygen" "clang" "llvm")
            fi
            
            print_step "Updating package database"
            sudo pacman -Sy
            
            print_step "Installing required packages"
            sudo pacman -S --noconfirm "${packages[@]}"
            
            if $DEVELOPER_MODE && [[ ${#dev_packages[@]} -gt 0 ]]; then
                print_step "Installing development packages"
                sudo pacman -S --noconfirm "${dev_packages[@]}"
            fi
            ;;
            
        "brew")
            packages=("nasm" "git" "wget" "qemu")
            if $DEVELOPER_MODE; then
                dev_packages=("gdb" "doxygen" "llvm")
            fi
            
            print_step "Updating Homebrew"
            brew update
            
            print_step "Installing required packages"
            for pkg in "${packages[@]}"; do
                brew install "$pkg" || true  # Continue even if already installed
            done
            
            if $DEVELOPER_MODE && [[ ${#dev_packages[@]} -gt 0 ]]; then
                print_step "Installing development packages"
                for pkg in "${dev_packages[@]}"; do
                    brew install "$pkg" || true
                done
            fi
            ;;
            
        "none")
            if [[ "$os" == "macos" ]]; then
                install_homebrew
                return $?
            else
                print_error "No package manager found"
                return 1
            fi
            ;;
            
        *)
            print_error "Unsupported package manager: $pkg_manager"
            print_error "Please install the following packages manually:"
            echo "  - GCC compiler"
            echo "  - GNU Make"
            echo "  - NASM assembler"
            echo "  - Git"
            echo "  - QEMU emulator"
            return 1
            ;;
    esac
    
    print_success "Prerequisites installation completed"
    return 0
}

setup_cross_compiler() {
    print_title "Setting Up Cross Compiler"
    
    print_step "Checking for existing cross-compiler"
    
    if command -v "${TARGET}-gcc" >/dev/null 2>&1; then
        print_success "Cross-compiler already available: ${TARGET}-gcc"
        
        # Test the cross-compiler
        print_step "Testing cross-compiler"
        local test_file="/tmp/test_cross.c"
        echo "int main() { return 0; }" > "$test_file"
        
        if "${TARGET}-gcc" -c "$test_file" -o "/tmp/test_cross.o" 2>/dev/null; then
            rm -f "$test_file" "/tmp/test_cross.o"
            print_success "Cross-compiler test passed"
            return 0
        else
            print_warning "Cross-compiler test failed"
        fi
    fi
    
    print_step "Cross-compiler not found, attempting to build from source"
    
    # Create build directory
    local build_dir="/tmp/cross-compiler-build"
    mkdir -p "$build_dir"
    cd "$build_dir"
    
    # Configuration for cross-compiler build
    local PREFIX="${INSTALL_PATH}/cross-compiler"
    local BINUTILS_VERSION="2.40"
    local GCC_VERSION="12.2.0"
    
    print_step "This will take 30-60 minutes depending on your system"
    print_step "Building cross-compiler with prefix: $PREFIX"
    
    # Download sources
    print_step "Downloading binutils $BINUTILS_VERSION"
    curl -LO "https://ftp.gnu.org/gnu/binutils/binutils-${BINUTILS_VERSION}.tar.gz"
    tar -xf "binutils-${BINUTILS_VERSION}.tar.gz"
    
    print_step "Downloading GCC $GCC_VERSION"
    curl -LO "https://ftp.gnu.org/gnu/gcc/gcc-${GCC_VERSION}/gcc-${GCC_VERSION}.tar.gz"
    tar -xf "gcc-${GCC_VERSION}.tar.gz"
    
    # Build binutils
    print_step "Building binutils"
    mkdir -p build-binutils
    cd build-binutils
    "../binutils-${BINUTILS_VERSION}/configure" --target="$TARGET" --prefix="$PREFIX" --disable-nls --disable-werror
    make -j$(nproc 2>/dev/null || echo 4)
    sudo make install
    cd ..
    
    # Update PATH for GCC build
    export PATH="$PREFIX/bin:$PATH"
    
    # Build GCC
    print_step "Building GCC (this will take a while)"
    mkdir -p build-gcc
    cd build-gcc
    "../gcc-${GCC_VERSION}/configure" --target="$TARGET" --prefix="$PREFIX" --disable-nls --enable-languages=c,c++ --without-headers
    make -j$(nproc 2>/dev/null || echo 4) all-gcc
    make -j$(nproc 2>/dev/null || echo 4) all-target-libgcc
    sudo make install-gcc
    sudo make install-target-libgcc
    
    # Clean up
    cd /
    rm -rf "$build_dir"
    
    if command -v "${TARGET}-gcc" >/dev/null 2>&1; then
        print_success "Cross-compiler built and installed successfully"
        return 0
    else
        print_error "Cross-compiler build failed"
        return 1
    fi
}

build_advancedos() {
    print_title "Building AdvancedOS"
    
    local project_root="$(pwd)"
    
    # Clean previous build if requested
    if $CLEAN_BUILD; then
        print_step "Cleaning previous build"
        rm -rf build bin
        print_success "Clean completed"
    fi
    
    # Build AdvancedOS
    print_step "Building AdvancedOS kernel and components"
    
    if $CREATE_ISO; then
        make all
        if [[ $? -eq 0 ]]; then
            print_success "AdvancedOS built successfully with ISO image"
            
            # Check if ISO was created
            if [[ -f "bin/advancedos.iso" ]]; then
                local iso_size=$(du -m "bin/advancedos.iso" | cut -f1)
                echo -e "  ${COLOR_INFO}📀 ISO size: ${iso_size} MB${COLOR_RESET}"
                echo -e "  ${COLOR_INFO}📍 Location: $(pwd)/bin/advancedos.iso${COLOR_RESET}"
            else
                print_warning "ISO file not found at expected location"
            fi
        else
            print_error "AdvancedOS build failed"
            return 1
        fi
    else
        make kernel
        if [[ $? -eq 0 ]]; then
            print_success "AdvancedOS kernel built successfully"
        else
            print_error "Kernel build failed"
            return 1
        fi
    fi
    
    return 0
}

deploy_virtual_machine() {
    print_title "Deploying to Virtual Machine"
    
    if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
        print_error "QEMU not found. Please install qemu-system-x86"
        return 1
    fi
    
    local iso_path="$(pwd)/bin/advancedos.iso"
    if [[ ! -f "$iso_path" ]]; then
        print_error "AdvancedOS ISO not found. Build with --iso first."
        return 1
    fi
    
    print_step "Creating virtual machine deployment script"
    
    cat > "run-vm.sh" << 'EOF'
#!/bin/bash

echo "Starting AdvancedOS in QEMU..."
echo ""
echo "VM Configuration:"
echo "- RAM: 2 GB"
echo "- CPU: 2 cores"
echo "- Graphics: VGA"
echo "- Network: User-mode networking"
echo "- ISO: $(pwd)/bin/advancedos.iso"
echo ""
echo "Press Ctrl+Alt+G to release mouse cursor"
echo "Press Ctrl+Alt+F to toggle fullscreen"
echo ""

qemu-system-x86_64 \
    -cdrom "$(pwd)/bin/advancedos.iso" \
    -m 2048 \
    -smp 2 \
    -enable-kvm \
    -cpu host \
    -display gtk \
    -netdev user,id=net0 \
    -device rtl8139,netdev=net0 \
    -boot d \
    -name "AdvancedOS" \
    -usb \
    -device usb-tablet

echo ""
echo "Virtual machine exited."
read -p "Press Enter to continue..."
EOF
    
    chmod +x "run-vm.sh"
    print_success "VM deployment script created: run-vm.sh"
    
    if $DEPLOY_VM; then
        print_step "Starting AdvancedOS in virtual machine"
        ./run-vm.sh &
        print_success "Virtual machine started"
    fi
    
    return 0
}

create_installation_media() {
    print_title "Creating Installation Media"
    
    local iso_path="$(pwd)/bin/advancedos.iso"
    if [[ ! -f "$iso_path" ]]; then
        print_error "AdvancedOS ISO not found"
        return 1
    fi
    
    echo ""
    echo -e "${COLOR_INFO}Installation media options:${COLOR_RESET}"
    echo "1. USB Flash Drive (Recommended)"
    echo "2. DVD/Blu-ray Disc"
    echo "3. Virtual Machine Deployment"
    echo "4. Network Boot Server"
    echo ""
    
    # Create USB creation script
    cat > "create-usb.sh" << 'EOF'
#!/bin/bash

echo "AdvancedOS USB Installation Media Creator"
echo ""

# Check for root privileges
if [[ $EUID -ne 0 ]]; then
    echo "This script must be run as root (use sudo)"
    exit 1
fi

# List available removable devices
echo "Scanning for removable devices..."
devices=()
while IFS= read -r line; do
    if [[ $line =~ ^/dev/sd[b-z]$ ]] || [[ $line =~ ^/dev/disk[0-9]+$ ]]; then
        devices+=("$line")
    fi
done < <(lsblk -rno NAME,TYPE | grep disk | awk '{print "/dev/"$1}')

if [[ ${#devices[@]} -eq 0 ]]; then
    echo "No removable devices found"
    exit 1
fi

echo "Available devices:"
for i in "${!devices[@]}"; do
    device="${devices[$i]}"
    size=$(lsblk -rno SIZE "$device" 2>/dev/null || echo "Unknown")
    echo "  $((i+1)). $device ($size)"
done

echo ""
read -p "Select device number (1-${#devices[@]}): " selection

if [[ $selection -lt 1 ]] || [[ $selection -gt ${#devices[@]} ]]; then
    echo "Invalid selection"
    exit 1
fi

selected_device="${devices[$((selection-1))]}"
echo ""
echo "WARNING: All data on $selected_device will be erased!"
read -p "Continue? (type YES to confirm): " confirm

if [[ "$confirm" != "YES" ]]; then
    echo "Operation cancelled"
    exit 1
fi

echo "Creating AdvancedOS installation media..."
echo "This process may take several minutes..."

# Use dd to write ISO to USB device
if dd if="$(pwd)/bin/advancedos.iso" of="$selected_device" bs=4M status=progress; then
    sync
    echo "USB creation completed successfully!"
else
    echo "USB creation failed"
    exit 1
fi
EOF
    
    chmod +x "create-usb.sh"
    print_success "USB creation script generated: create-usb.sh"
    
    return 0
}

#=============================================================================
# Main Installation Flow
#=============================================================================

show_welcome() {
    clear
    
    echo ""
    echo -e "${COLOR_TITLE}  ╔══════════════════════════════════════════════════════════════╗${COLOR_RESET}"
    echo -e "${COLOR_TITLE}  ║                                                              ║${COLOR_RESET}"
    echo -e "${COLOR_TITLE}  ║                      AdvancedOS Installer                    ║${COLOR_RESET}"
    echo -e "${COLOR_TITLE}  ║                                                              ║${COLOR_RESET}"
    echo -e "${COLOR_TITLE}  ║         The Future of Computing - Secure, Advanced,         ║${COLOR_RESET}"
    echo -e "${COLOR_TITLE}  ║                    and User-Friendly                         ║${COLOR_RESET}"
    echo -e "${COLOR_TITLE}  ║                                                              ║${COLOR_RESET}"
    echo -e "${COLOR_TITLE}  ║                    Version: $VERSION                   ║${COLOR_RESET}"
    echo -e "${COLOR_TITLE}  ║                                                              ║${COLOR_RESET}"
    echo -e "${COLOR_TITLE}  ╚══════════════════════════════════════════════════════════════╝${COLOR_RESET}"
    echo ""
    
    echo -e "${COLOR_INFO}🌟 Features:${COLOR_RESET}"
    echo "   • Hybrid macOS + Windows 11 interface"
    echo "   • Advanced security with hardware acceleration"
    echo "   • Modern, intuitive desktop environment"
    echo "   • Built-in accessibility features"
    echo "   • Professional development tools"
    echo ""
    
    if ! $QUICK_SETUP; then
        read -p "Press Enter to begin installation..."
        echo ""
    fi
}

show_summary() {
    print_title "Installation Summary"
    
    echo -e "${COLOR_INFO}Installation completed with the following results:${COLOR_RESET}"
    echo ""
    
    if [[ $ERROR_COUNT -eq 0 && $WARNING_COUNT -eq 0 ]]; then
        echo -e "${COLOR_SUCCESS}✅ Perfect installation - no issues detected${COLOR_RESET}"
    else
        echo -e "${COLOR_INFO}📊 Results:${COLOR_RESET}"
        if [[ $ERROR_COUNT -gt 0 ]]; then
            echo -e "   ${COLOR_ERROR}❌ Errors: $ERROR_COUNT${COLOR_RESET}"
        fi
        if [[ $WARNING_COUNT -gt 0 ]]; then
            echo -e "   ${COLOR_WARNING}⚠️  Warnings: $WARNING_COUNT${COLOR_RESET}"
        fi
    fi
    
    echo ""
    echo -e "${COLOR_INFO}📁 Generated Files:${COLOR_RESET}"
    
    local files=(
        "bin/kernel.bin:AdvancedOS Kernel Binary"
        "bin/advancedos.iso:Bootable ISO Image"
        "run-vm.sh:Virtual Machine Launcher"
        "create-usb.sh:USB Media Creator"
        "$LOG_FILE:Installation Log"
    )
    
    for file_desc in "${files[@]}"; do
        local file_path="${file_desc%%:*}"
        local description="${file_desc##*:}"
        
        if [[ -f "$file_path" ]]; then
            echo -e "   ${COLOR_SUCCESS}✅ $description${COLOR_RESET}"
        else
            echo -e "   ${COLOR_ERROR}❌ $description (not created)${COLOR_RESET}"
        fi
    done
    
    echo ""
    echo -e "${COLOR_INFO}🚀 Next Steps:${COLOR_RESET}"
    echo "   1. Test in virtual machine: ./run-vm.sh"
    echo "   2. Create installation USB: sudo ./create-usb.sh"
    echo "   3. Deploy to hardware or share the ISO image"
    echo ""
    
    echo -e "${COLOR_INFO}📖 Documentation:${COLOR_RESET}"
    echo "   • User Guide: docs/USER_GUIDE.md"
    echo "   • Developer Guide: README.md"
    echo "   • Installation Log: $LOG_FILE"
    echo ""
}

show_help() {
    echo -e "${COLOR_INFO}AdvancedOS Installation Script${COLOR_RESET}"
    echo "=============================="
    echo ""
    echo "Usage: ./install.sh [options]"
    echo ""
    echo "Options:"
    echo "  --skip-prerequisites   Skip automatic prerequisite installation"
    echo "  --quick                Skip welcome screen and confirmations"
    echo "  --developer            Install additional development tools"
    echo "  --iso                  Build ISO image for distribution"
    echo "  --vm                   Start AdvancedOS in virtual machine after build"
    echo "  --clean                Clean previous build artifacts"
    echo "  --install-path <path>  Custom installation path (default: /opt/advancedos)"
    echo "  --help, -h             Show this help message"
    echo ""
    echo "Examples:"
    echo "  ./install.sh                           # Standard installation"
    echo "  ./install.sh --quick --iso             # Quick build with ISO"
    echo "  ./install.sh --developer --vm          # Full dev setup with VM test"
    echo "  ./install.sh --clean --iso             # Clean rebuild with ISO"
    echo ""
    echo "Requirements:"
    echo "  - Linux or macOS"
    echo "  - sudo privileges"
    echo "  - 4 GB RAM minimum"
    echo "  - 5 GB free disk space"
    echo "  - Internet connection for downloads"
    echo ""
}

parse_arguments() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --skip-prerequisites)
                SKIP_PREREQUISITES=true
                shift
                ;;
            --quick)
                QUICK_SETUP=true
                shift
                ;;
            --developer)
                DEVELOPER_MODE=true
                shift
                ;;
            --iso)
                CREATE_ISO=true
                shift
                ;;
            --vm)
                DEPLOY_VM=true
                shift
                ;;
            --clean)
                CLEAN_BUILD=true
                shift
                ;;
            --install-path)
                INSTALL_PATH="$2"
                shift 2
                ;;
            --help|-h)
                show_help
                exit 0
                ;;
            *)
                echo "Unknown option: $1"
                show_help
                exit 1
                ;;
        esac
    done
}

main() {
    # Initialize logging
    rm -f "$LOG_FILE"
    touch "$LOG_FILE"
    
    log_message "INFO" "AdvancedOS installation started" "$COLOR_INFO"
    log_message "INFO" "Parameters: SKIP_PREREQUISITES=$SKIP_PREREQUISITES, QUICK_SETUP=$QUICK_SETUP, DEVELOPER_MODE=$DEVELOPER_MODE, CREATE_ISO=$CREATE_ISO, DEPLOY_VM=$DEPLOY_VM, CLEAN_BUILD=$CLEAN_BUILD" "$COLOR_INFO"
    
    # Show welcome screen
    show_welcome
    
    # Check user privileges
    check_root
    check_sudo
    
    # System requirements check
    if ! check_system_requirements; then
        print_error "System requirements not met. Installation cannot continue."
        exit 1
    fi
    
    # Internet connection check
    check_internet_connection
    
    # Install prerequisites
    if ! install_prerequisites; then
        print_error "Prerequisites installation failed"
        exit 1
    fi
    
    # Setup cross-compiler
    if ! setup_cross_compiler; then
        print_error "Cross-compiler setup failed"
        exit 1
    fi
    
    # Build AdvancedOS
    if ! build_advancedos; then
        print_error "AdvancedOS build failed"
        exit 1
    fi
    
    # Deploy to VM if requested
    if $DEPLOY_VM || $CREATE_ISO; then
        deploy_virtual_machine
    fi
    
    # Create installation media helpers
    create_installation_media
    
    # Show summary
    show_summary
    
    print_success "AdvancedOS installation completed successfully! 🎉"
}

#=============================================================================
# Script Entry Point
#=============================================================================

# Parse command line arguments
parse_arguments "$@"

# Run main installation
main
