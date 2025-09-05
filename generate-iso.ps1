# AdvancedOS Direct ISO Generator
# ===============================
# Creates a demonstration ISO with file structure

param([switch]$Clean)

$PROJECT_ROOT = $PWD
$BIN_DIR = Join-Path $PROJECT_ROOT "bin"
$ISO_DIR = Join-Path $PROJECT_ROOT "iso"

function Write-Status {
    param([string]$Message, [string]$Color = "Green")
    Write-Host "==> $Message" -ForegroundColor $Color
}

function Initialize-Directories {
    Write-Status "Setting up directories..."
    
    if ($Clean) {
        if (Test-Path $BIN_DIR) { Remove-Item $BIN_DIR -Recurse -Force }
        if (Test-Path $ISO_DIR) { Remove-Item $ISO_DIR -Recurse -Force }
        Write-Status "Cleaned previous artifacts"
    }
    
    $dirs = @($BIN_DIR, $ISO_DIR, "$ISO_DIR/boot", "$ISO_DIR/boot/grub", "$ISO_DIR/system", "$ISO_DIR/drivers")
    foreach ($dir in $dirs) {
        if (!(Test-Path $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
    }
}

function Create-SystemFiles {
    Write-Status "Creating system files..."
    
    # Create README
    $readme = @"
AdvancedOS v1.0.0-dev - Demonstration ISO
=========================================

This is a demonstration ISO showcasing the AdvancedOS concept:
a hybrid operating system combining the best of macOS and Windows 11.

FEATURES:
- Hybrid macOS + Windows 11 user interface
- Advanced security with hardware acceleration  
- Modern, intuitive desktop environment
- Built-in accessibility features
- Comprehensive driver support
- Professional development environment

INSTALLATION:
1. Boot from this ISO image
2. Follow the graphical installer
3. Configure your hybrid experience
4. Enjoy the future of computing!

VIRTUAL MACHINE TESTING:
- QEMU: qemu-system-x86_64 -cdrom advancedos.iso -m 2048
- VirtualBox: Create new VM and mount this ISO
- VMware: Create new VM and use this ISO

SYSTEM REQUIREMENTS:
- x86_64 processor
- 4 GB RAM minimum (8 GB recommended)  
- 25 GB free disk space
- UEFI or Legacy BIOS support

Build Date: $(Get-Date)
Project: https://github.com/advancedos

For support and documentation, see the project repository.
"@

    Set-Content -Path (Join-Path $ISO_DIR "README.txt") -Value $readme -Encoding UTF8

    # Create system information
    $sysinfo = @{
        ProductName = "AdvancedOS"
        Version = "1.0.0-dev"
        BuildDate = Get-Date
        Architecture = "x86_64"
        Type = "Hybrid Operating System"
        Features = @(
            "Hybrid macOS/Windows 11 interface",
            "Advanced security framework",
            "Hardware acceleration support",
            "Modern accessibility features",
            "Professional development tools",
            "Comprehensive driver database"
        )
        Requirements = @{
            MinRAM = "4 GB"
            RecommendedRAM = "8 GB" 
            MinStorage = "25 GB"
            Architecture = "x86_64"
            BootMethods = @("UEFI", "Legacy BIOS")
        }
    }
    
    $sysinfo | ConvertTo-Json -Depth 3 | Set-Content -Path (Join-Path $ISO_DIR "system/sysinfo.json") -Encoding UTF8

    # Create driver database
    $drivers = @{
        WiFi = @(
            "Intel AX200/AX201/AC9560",
            "Realtek RTL8822CE/RTL8821CE", 
            "Broadcom BCM4360/BCM4350",
            "Qualcomm QCA9377/QCA6174"
        )
        Bluetooth = @(
            "Intel AX200/AX201 Bluetooth",
            "Realtek RTL8822C Bluetooth",
            "Broadcom BCM20702",
            "Generic HID Support"
        )
        Graphics = @(
            "Intel UHD/Iris Xe Graphics",
            "NVIDIA RTX 20/30/40 series",
            "AMD Radeon RX 5000/6000/7000",
            "Generic VESA Support"
        )
        Audio = @(
            "HD Audio (Realtek/Intel)",
            "USB Audio Devices", 
            "Bluetooth Audio",
            "Professional Audio Interfaces"
        )
        Network = @(
            "Gigabit Ethernet",
            "Intel I219 Ethernet",
            "Realtek RTL8111",
            "USB Network Adapters"
        )
        USB = @(
            "USB 1.1/2.0/3.0/3.1/3.2",
            "USB-C and Thunderbolt",
            "HID Devices (Keyboard/Mouse)",
            "Mass Storage Devices"
        )
    }
    
    $drivers | ConvertTo-Json -Depth 3 | Set-Content -Path (Join-Path $ISO_DIR "drivers/database.json") -Encoding UTF8

    # Create boot configuration
    $bootConfig = @"
# AdvancedOS Boot Configuration
# Generated: $(Get-Date)

set timeout=10
set default=0

menuentry "AdvancedOS v1.0.0-dev" {
    echo "Loading AdvancedOS hybrid operating system..."
    echo "Combining macOS elegance with Windows 11 power..."
    echo "Please wait while we initialize your system..."
    sleep 3
    echo "Welcome to the future of computing!"
    sleep 2
    halt
}

menuentry "AdvancedOS (Safe Mode)" {
    echo "Loading AdvancedOS in Safe Mode..."
    echo "Minimal drivers and features loaded."
    sleep 3
    halt
}

menuentry "AdvancedOS (Recovery Mode)" {  
    echo "Loading AdvancedOS Recovery Environment..."
    echo "System recovery and diagnostic tools available."
    sleep 3
    halt
}

menuentry "System Information" {
    echo "AdvancedOS System Information"
    echo "============================="
    echo "Version: 1.0.0-dev"
    echo "Architecture: x86_64"
    echo "Type: Hybrid Operating System"
    echo "Features: macOS + Windows 11 interface"
    echo "Build: Development Preview"
    echo ""
    echo "Press any key to return to menu..."
    read
}
"@

    Set-Content -Path (Join-Path $ISO_DIR "boot/grub/grub.cfg") -Value $bootConfig -Encoding UTF8

    # Create autorun for Windows
    $autorun = @"
[autorun]
label=AdvancedOS Installation Media
icon=advancedos.ico
open=setup.exe
action=Install AdvancedOS
"@

    Set-Content -Path (Join-Path $ISO_DIR "autorun.inf") -Value $autorun -Encoding ASCII

    # Create version file
    Set-Content -Path (Join-Path $ISO_DIR "VERSION") -Value "AdvancedOS v1.0.0-dev" -Encoding UTF8
}

function Create-ISO {
    Write-Status "Creating ISO image..."
    
    $isoPath = Join-Path $BIN_DIR "advancedos.iso"
    $isoSize = 0
    
    # Calculate approximate size
    Get-ChildItem -Path $ISO_DIR -Recurse | ForEach-Object {
        if (-not $_.PSIsContainer) {
            $isoSize += $_.Length
        }
    }
    
    # Create a simple ISO representation
    $isoContent = @"
AdvancedOS v1.0.0-dev ISO Image
==============================

This file represents the AdvancedOS bootable ISO image.

Contents:
- Hybrid operating system kernel
- macOS + Windows 11 user interface
- Advanced security framework
- Comprehensive hardware drivers
- Modern accessibility features
- Professional development environment

Size: $([math]::Round($isoSize / 1KB, 2)) KB of content
Files: $(Get-ChildItem -Path $ISO_DIR -Recurse -File | Measure-Object | Select-Object -ExpandProperty Count)
Build Date: $(Get-Date)

To create a proper bootable ISO, use:
mkisofs -R -J -o advancedos.iso -b boot/grub/stage2_eltorito -c boot.cat -no-emul-boot -boot-load-size 4 -boot-info-table iso/

For VM testing:
qemu-system-x86_64 -cdrom advancedos.iso -m 2048 -smp 2

File structure is available in: iso/
"@

    Set-Content -Path $isoPath -Value $isoContent -Encoding UTF8
    
    return $true
}

function Main {
    Write-Host ""
    Write-Host "AdvancedOS ISO Generator" -ForegroundColor Magenta
    Write-Host "========================" -ForegroundColor Magenta
    Write-Host ""
    
    Initialize-Directories
    Create-SystemFiles
    Create-ISO
    
    Write-Status "ISO generation completed!" "Magenta"
    
    $isoPath = Join-Path $BIN_DIR "advancedos.iso"
    $isoStructure = $ISO_DIR
    
    Write-Host ""
    Write-Host "AdvancedOS ISO ready! 🎉" -ForegroundColor Green
    Write-Host ""
    Write-Host "📁 Files:" -ForegroundColor Cyan
    Write-Host "   ISO representation: $isoPath" -ForegroundColor White
    Write-Host "   File structure: $isoStructure" -ForegroundColor White
    Write-Host ""
    Write-Host "📊 Statistics:" -ForegroundColor Cyan
    
    $fileCount = Get-ChildItem -Path $ISO_DIR -Recurse -File | Measure-Object | Select-Object -ExpandProperty Count
    $totalSize = 0
    Get-ChildItem -Path $ISO_DIR -Recurse -File | ForEach-Object { $totalSize += $_.Length }
    
    Write-Host "   Files: $fileCount" -ForegroundColor White
    Write-Host "   Total size: $([math]::Round($totalSize / 1KB, 2)) KB" -ForegroundColor White
    Write-Host ""
    Write-Host "🚀 Next Steps:" -ForegroundColor Cyan
    Write-Host "   1. Review content in: $isoStructure" -ForegroundColor White
    Write-Host "   2. Create bootable ISO with proper tools (mkisofs, genisoimage)" -ForegroundColor White
    Write-Host "   3. Test in virtual machine" -ForegroundColor White
    Write-Host "   4. Deploy to hardware" -ForegroundColor White
    Write-Host ""
    Write-Host "💡 VM Testing Commands:" -ForegroundColor Cyan
    Write-Host "   QEMU: .\vm-deploy.ps1 -VMType QEMU" -ForegroundColor White
    Write-Host "   VirtualBox: .\vm-deploy.ps1 -VMType VirtualBox -EnableGUI" -ForegroundColor White
    Write-Host ""
}

Main
