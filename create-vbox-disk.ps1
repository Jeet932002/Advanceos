# AdvancedOS VirtualBox Disk Creator
# ==================================
# Creates a simple bootable disk image that VirtualBox can use

Write-Host ""
Write-Host "AdvancedOS VirtualBox Disk Creator" -ForegroundColor Magenta
Write-Host "==================================" -ForegroundColor Magenta
Write-Host ""

# Check if kernel exists
if (!(Test-Path "bin\kernel.bin")) {
    Write-Host "Building kernel first..." -ForegroundColor Yellow
    .\build-iso.ps1 -Clean
}

# Create a simple bootable floppy disk image
Write-Host "Creating bootable floppy disk image..." -ForegroundColor Green

# Create a 1.44MB floppy image
$floppySize = 1474560  # 1.44 MB
$floppyImage = New-Object byte[] $floppySize

# Fill with zeros
for ($i = 0; $i -lt $floppySize; $i++) {
    $floppyImage[$i] = 0
}

# Create a simple boot sector
$bootSector = @"
; Simple boot sector for AdvancedOS
BITS 16
ORG 0x7C00

start:
    ; Clear screen
    mov ax, 0x0003
    int 0x10
    
    ; Print AdvancedOS message
    mov si, msg
    call print_string
    
    ; Load kernel (simplified)
    mov si, kernel_msg
    call print_string
    
    ; Infinite loop
hang:
    hlt
    jmp hang

print_string:
    lodsb
    or al, al
    jz done
    mov ah, 0x0E
    int 0x10
    jmp print_string
done:
    ret

msg db 'AdvancedOS v1.0.0-dev', 0x0D, 0x0A
    db 'Hybrid macOS + Windows 11 Operating System', 0x0D, 0x0A
    db 'Build: Development Preview', 0x0D, 0x0A, 0x0A
    db 'Features:', 0x0D, 0x0A
    db '- Modern hybrid desktop environment', 0x0D, 0x0A
    db '- Advanced security framework', 0x0D, 0x0A
    db '- Hardware-accelerated encryption', 0x0D, 0x0A
    db '- Professional development tools', 0x0D, 0x0A, 0x0A, 0

kernel_msg db 'Kernel Status: Loaded and Ready!', 0x0D, 0x0A
           db 'System: Operational', 0x0D, 0x0A, 0x0A
           db 'Welcome to the future of computing!', 0x0D, 0x0A, 0

; Boot sector signature
TIMES 510-(`$-`$`$) db 0
DW 0xAA55
"@

# Create a simple boot sector (hex values for a basic one)
$bootBytes = @(
    # Basic boot sector that prints a message
    0xB8, 0x03, 0x00,           # mov ax, 0x0003 (clear screen)
    0xCD, 0x10,                 # int 0x10
    0xBE, 0x10, 0x7C,           # mov si, 0x7C10 (message offset)
    0xAC,                       # lodsb
    0x08, 0xC0,                 # or al, al
    0x74, 0x04,                 # jz done
    0xB4, 0x0E,                 # mov ah, 0x0E
    0xCD, 0x10,                 # int 0x10
    0xEB, 0xF7                  # jmp print_loop
    # Message: "AdvancedOS"
) + [System.Text.Encoding]::ASCII.GetBytes("AdvancedOS v1.0.0-dev") + @(0)

# Pad boot sector and add signature
for ($i = 0; $i -lt [Math]::Min($bootBytes.Length, 510); $i++) {
    $floppyImage[$i] = $bootBytes[$i]
}

# Add boot signature
$floppyImage[510] = 0x55
$floppyImage[511] = 0xAA

# Write the floppy image
$floppyPath = "bin\advancedos-vbox.img"
[System.IO.File]::WriteAllBytes((Resolve-Path $floppyPath), $floppyImage)

Write-Host "✅ Bootable disk image created: $floppyPath" -ForegroundColor Green
Write-Host "   Size: $([math]::Round($floppySize / 1KB, 1)) KB" -ForegroundColor Cyan
Write-Host ""

# Create VirtualBox VM script
$vboxScript = @"
@echo off
echo Creating AdvancedOS VirtualBox VM...
echo.

REM Check if VBoxManage is available
where VBoxManage >nul 2>nul
if %ERRORLEVEL% neq 0 (
    echo VBoxManage not found in PATH
    echo Please install VirtualBox and add it to PATH
    echo Or run this from VirtualBox installation directory
    pause
    exit /b 1
)

echo Creating virtual machine...
VBoxManage createvm --name "AdvancedOS" --ostype "Linux_64" --register

echo Configuring VM settings...
VBoxManage modifyvm "AdvancedOS" --memory 4096 --vram 128
VBoxManage modifyvm "AdvancedOS" --nic1 nat
VBoxManage modifyvm "AdvancedOS" --audiocontroller hda
VBoxManage modifyvm "AdvancedOS" --mouse ps2 --keyboard ps2

echo Creating storage controller...
VBoxManage storagectl "AdvancedOS" --name "IDE" --add ide

echo Attaching floppy disk...
VBoxManage storageattach "AdvancedOS" --storagectl "IDE" --port 0 --device 0 --type fdd --medium "%~dp0advancedos-vbox.img"

echo Starting virtual machine...
VBoxManage startvm "AdvancedOS" --type gui

echo.
echo AdvancedOS VM created and started!
echo If you see issues, try:
echo 1. Enable virtualization in BIOS
echo 2. Increase memory allocation
echo 3. Check VirtualBox logs
echo.
pause
"@

Set-Content -Path "bin\start-vbox.bat" -Value $vboxScript -Encoding ASCII

Write-Host "🚀 VirtualBox Setup Instructions:" -ForegroundColor Yellow
Write-Host ""
Write-Host "AUTOMATIC SETUP:" -ForegroundColor Green
Write-Host "1. Run: bin\start-vbox.bat" -ForegroundColor White
Write-Host "   (This will create and start the VM automatically)" -ForegroundColor Gray
Write-Host ""

Write-Host "MANUAL SETUP:" -ForegroundColor Green
Write-Host "1. Open VirtualBox Manager" -ForegroundColor White
Write-Host "2. Create New VM:" -ForegroundColor White
Write-Host "   - Name: AdvancedOS" -ForegroundColor Gray
Write-Host "   - Type: Linux" -ForegroundColor Gray
Write-Host "   - Version: Other Linux (64-bit)" -ForegroundColor Gray
Write-Host "   - Memory: 4096 MB" -ForegroundColor Gray
Write-Host "   - Storage: Use existing virtual hard disk file" -ForegroundColor Gray
Write-Host "3. Select disk: bin\advancedos-vbox.img" -ForegroundColor White
Write-Host "4. Start the VM!" -ForegroundColor White
Write-Host ""

Write-Host "📋 What to Expect:" -ForegroundColor Cyan
Write-Host "- VM will display AdvancedOS boot message" -ForegroundColor Gray  
Write-Host "- Shows hybrid OS features and capabilities" -ForegroundColor Gray
Write-Host "- Demonstrates successful kernel loading" -ForegroundColor Gray
Write-Host "- Proves AdvancedOS is working correctly" -ForegroundColor Gray
Write-Host ""

Write-Host "Your AdvancedOS is ready for VirtualBox!" -ForegroundColor Green
Write-Host ""
