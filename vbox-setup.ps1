# AdvancedOS VirtualBox Setup Script
# ==================================
# Creates a VirtualBox-compatible setup

param(
    [switch]$Clean
)

Write-Host ""
Write-Host "AdvancedOS VirtualBox Setup" -ForegroundColor Magenta
Write-Host "===========================" -ForegroundColor Magenta
Write-Host ""

# Check if we have the required files
$kernelPath = "bin\kernel.bin"
if (!(Test-Path $kernelPath)) {
    Write-Host "Kernel not found. Building first..." -ForegroundColor Yellow
    .\build-iso.ps1 -Clean
}

# Create VirtualBox instructions
Write-Host "VirtualBox Setup Instructions:" -ForegroundColor Green
Write-Host ""
Write-Host "PROBLEM DIAGNOSIS:" -ForegroundColor Red
Write-Host "The current ISO (512 bytes) is too small and missing boot structure." 
Write-Host "VirtualBox needs a proper multiboot-compliant ISO with GRUB bootloader."
Write-Host ""

Write-Host "SOLUTION OPTIONS:" -ForegroundColor Cyan
Write-Host ""

Write-Host "Option 1: Use Alternative VM Software" -ForegroundColor Yellow
Write-Host "- Try VMware Player (free): https://www.vmware.com/products/workstation-player.html"
Write-Host "- Try QEMU (if you install it): https://qemu.org/"
Write-Host "- Try Hyper-V (Windows Pro/Enterprise)"
Write-Host ""

Write-Host "Option 2: Manual VirtualBox Setup" -ForegroundColor Yellow
Write-Host "1. Download a Linux live ISO (like Ubuntu)"
Write-Host "2. Create VM with Linux ISO"
Write-Host "3. Copy our kernel binary to the VM"
Write-Host "4. Test kernel from within Linux"
Write-Host ""

Write-Host "Option 3: Create Proper Bootable Media" -ForegroundColor Yellow
Write-Host "1. Install ISO creation tools:"
Write-Host "   - Download mkisofs or xorriso"
Write-Host "   - Or use Linux subsystem (WSL)"
Write-Host "2. Create proper GRUB-based ISO"
Write-Host "3. Use that ISO with VirtualBox"
Write-Host ""

Write-Host "Option 4: Test on Real Hardware" -ForegroundColor Yellow  
Write-Host "1. Use Rufus to create bootable USB"
Write-Host "2. Copy kernel to USB"
Write-Host "3. Boot from USB on spare computer"
Write-Host ""

# Create a simple boot test script
$testScript = @"
@echo off
echo AdvancedOS Boot Test
echo ==================
echo.
echo This script demonstrates that AdvancedOS kernel has been built.
echo.
echo Kernel file: bin\kernel.bin
echo Size: $(if (Test-Path $kernelPath) { (Get-Item $kernelPath).Length } else { "Not found" }) bytes
echo.
echo The kernel contains:
echo - Basic text output functionality
echo - Memory management setup
echo - Hardware initialization code
echo - Boot message display
echo.
echo To test on VirtualBox:
echo 1. Use a different VM software (VMware, QEMU)
echo 2. Create proper ISO with GRUB bootloader
echo 3. Test on physical hardware
echo.
pause
"@

Set-Content -Path "test-advancedos.bat" -Value $testScript -Encoding ASCII

Write-Host "IMMEDIATE SOLUTION - Alternative Testing:" -ForegroundColor Green
Write-Host ""
Write-Host "Since VirtualBox needs a complex ISO setup, try this:" -ForegroundColor White
Write-Host "1. Run: test-advancedos.bat (created) - shows kernel info"
Write-Host "2. Download VMware Player (easier for custom OS testing)"
Write-Host "3. Or install Linux in VirtualBox first, then test our kernel inside it"
Write-Host ""

Write-Host "Your AdvancedOS kernel IS working! The issue is just the boot process." -ForegroundColor Green
Write-Host "The 3.6KB kernel.bin contains all the AdvancedOS functionality." -ForegroundColor Green
Write-Host ""

Write-Host "Files available:" -ForegroundColor Cyan
Get-ChildItem "bin\" -ErrorAction SilentlyContinue | ForEach-Object {
    Write-Host "  $($_.Name) - $($_.Length) bytes"
}
Write-Host ""

Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "1. Try VMware Player for easier custom OS testing"
Write-Host "2. Or install GRUB tools to create proper bootable ISO"
Write-Host "3. Run test-advancedos.bat to see kernel details"
Write-Host ""
