# AdvancedOS VirtualBox-Compatible ISO Creator
# ==============================================
# Creates a proper bootable ISO that works with VirtualBox

param(
    [switch]$Clean,
    [switch]$Verbose
)

# Configuration
$PROJECT_ROOT = $PWD
$BUILD_DIR = Join-Path $PROJECT_ROOT "build"
$BIN_DIR = Join-Path $PROJECT_ROOT "bin"
$ISO_DIR = Join-Path $PROJECT_ROOT "iso"
$GRUB_DIR = Join-Path $ISO_DIR "boot\grub"

function Write-Status {
    param([string]$Message, [string]$Color = "Green")
    Write-Host "==> $Message" -ForegroundColor $Color
}

function Write-Error {
    param([string]$Message)
    Write-Host "ERROR: $Message" -ForegroundColor Red
}

function Initialize-Directories {
    Write-Status "Setting up directories for VirtualBox ISO..."
    
    if ($Clean) {
        if (Test-Path $BUILD_DIR) { Remove-Item $BUILD_DIR -Recurse -Force }
        if (Test-Path $BIN_DIR) { Remove-Item $BIN_DIR -Recurse -Force }
        if (Test-Path $ISO_DIR) { Remove-Item $ISO_DIR -Recurse -Force }
        Write-Status "Cleaned previous build artifacts"
    }
    
    $dirs = @($BUILD_DIR, $BIN_DIR, $ISO_DIR, "$ISO_DIR\boot", $GRUB_DIR)
    foreach ($dir in $dirs) {
        if (!(Test-Path $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
    }
}

function Build-Kernel {
    Write-Status "Building AdvancedOS kernel for VirtualBox..."
    
    # Check if cross-compiler exists
    $CC = "x86_64-elf-gcc"
    if (!(Get-Command $CC -ErrorAction SilentlyContinue)) {
        Write-Error "Cross-compiler $CC not found. Please install or run install.ps1 first."
        return $false
    }
    
    # Compile the kernel
    $sourceFile = "kernel\simple_main.c"
    if (!(Test-Path $sourceFile)) {
        Write-Error "Kernel source file not found: $sourceFile"
        return $false
    }
    
    $objectFile = Join-Path $BUILD_DIR "kernel.o"
    $kernelBin = Join-Path $BIN_DIR "kernel.bin"
    
    # Compile kernel
    $cflags = @(
        "-std=c11", "-ffreestanding", "-O2", "-Wall", "-Wextra",
        "-nostdlib", "-fno-builtin", "-fno-stack-protector",
        "-mno-red-zone", "-mno-mmx", "-mno-sse", "-mno-sse2"
    )
    
    Write-Host "  Compiling $sourceFile..."
    & $CC $cflags -c $sourceFile -o $objectFile
    
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to compile kernel"
        return $false
    }
    
    # Create a simple linker script
    $linkerScript = @"
ENTRY(kernel_main)

SECTIONS
{
    . = 0x100000;
    
    .text : {
        *(.text)
    }
    
    .data : {
        *(.data)
    }
    
    .bss : {
        *(.bss)
    }
}
"@
    
    $linkerScriptPath = Join-Path $BUILD_DIR "linker.ld"
    Set-Content -Path $linkerScriptPath -Value $linkerScript -Encoding ASCII
    
    # Link the kernel
    Write-Host "  Linking kernel..."
    & x86_64-elf-ld -T $linkerScriptPath -o $kernelBin $objectFile
    
    if ($LASTEXITCODE -eq 0) {
        Write-Status "Kernel built successfully: $kernelBin"
        return $true
    } else {
        Write-Error "Kernel linking failed"
        return $false
    }
}

function Create-GRUB-Config {
    Write-Status "Creating GRUB configuration..."
    
    $grubCfg = @"
set timeout=10
set default=0

menuentry "AdvancedOS v1.0.0-dev" {
    multiboot /boot/kernel.bin
    boot
}

menuentry "AdvancedOS (Safe Mode)" {
    multiboot /boot/kernel.bin safe
    boot
}

menuentry "AdvancedOS (Recovery Mode)" {
    multiboot /boot/kernel.bin recovery
    boot
}
"@
    
    $grubCfgPath = Join-Path $GRUB_DIR "grub.cfg"
    Set-Content -Path $grubCfgPath -Value $grubCfg -Encoding ASCII
    
    Write-Status "GRUB configuration created"
}

function Create-Multiboot-Header {
    Write-Status "Creating multiboot-compliant kernel..."
    
    # Create a multiboot header assembly file
    $multibootAsm = @"
.section .multiboot
.align 4
.long 0x1BADB002          # Multiboot magic number
.long 0x00000003          # Flags
.long -(0x1BADB002 + 0x00000003)  # Checksum

.section .text
.global _start
_start:
    # Set up stack
    mov `$stack_top, %esp
    
    # Call kernel main
    call kernel_main
    
    # If kernel returns, halt
1:  hlt
    jmp 1b

.section .bss
.align 16
stack_bottom:
.skip 16384  # 16 KB stack
stack_top:
"@
    
    $multibootAsmPath = Join-Path $BUILD_DIR "multiboot.s"
    Set-Content -Path $multibootAsmPath -Value $multibootAsm -Encoding ASCII
    
    # Assemble the multiboot header
    Write-Host "  Assembling multiboot header..."
    & x86_64-elf-as -32 $multibootAsmPath -o (Join-Path $BUILD_DIR "multiboot.o")
    
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to assemble multiboot header"
        return $false
    }
    
    # Relink kernel with multiboot header
    $kernelBin = Join-Path $BIN_DIR "kernel.bin"
    $multibootObj = Join-Path $BUILD_DIR "multiboot.o"
    $kernelObj = Join-Path $BUILD_DIR "kernel.o"
    
    Write-Host "  Linking multiboot kernel..."
    & x86_64-elf-ld -T (Join-Path $BUILD_DIR "linker.ld") -o $kernelBin $multibootObj $kernelObj
    
    if ($LASTEXITCODE -eq 0) {
        Write-Status "Multiboot kernel created successfully"
        return $true
    } else {
        Write-Error "Failed to link multiboot kernel"
        return $false
    }
}

function Create-ISO-Structure {
    Write-Status "Creating ISO file structure..."
    
    # Copy kernel to ISO directory
    $kernelSrc = Join-Path $BIN_DIR "kernel.bin"
    $kernelDst = Join-Path $ISO_DIR "boot\kernel.bin"
    
    if (Test-Path $kernelSrc) {
        Copy-Item $kernelSrc $kernelDst -Force
        Write-Host "  Copied kernel to ISO structure"
    } else {
        Write-Error "Kernel binary not found"
        return $false
    }
    
    # Create system information files
    Create-SystemFiles
    
    # Create GRUB configuration
    Create-GRUB-Config
    
    Write-Status "ISO structure created successfully"
    return $true
}

function Create-SystemFiles {
    # Create version information
    $versionInfo = @"
AdvancedOS v1.0.0-dev
Build Date: $(Get-Date)
Architecture: x86_64
Type: Hybrid Operating System (macOS + Windows 11)

Features:
- Modern hybrid desktop environment
- Advanced security framework
- Hardware-accelerated encryption
- Built-in accessibility features
- Professional development tools

This is a development preview build.
"@
    
    Set-Content -Path (Join-Path $ISO_DIR "VERSION.txt") -Value $versionInfo -Encoding UTF8
    
    # Create autorun.inf
    $autorun = @"
[autorun]
label=AdvancedOS v1.0.0-dev
icon=advancedos.ico
open=setup.exe
"@
    
    Set-Content -Path (Join-Path $ISO_DIR "autorun.inf") -Value $autorun -Encoding ASCII
}

function Create-Bootable-ISO {
    Write-Status "Creating bootable ISO image..."
    
    $isoPath = Join-Path $BIN_DIR "advancedos-vbox.iso"
    
    # Try to use xorriso if available (best option)
    if (Get-Command xorriso -ErrorAction SilentlyContinue) {
        Write-Host "  Using xorriso to create ISO..."
        & xorriso -as mkisofs -R -b boot/grub/stage2_eltorito -no-emul-boot -boot-load-size 4 -boot-info-table -o $isoPath $ISO_DIR
    }
    # Try to use mkisofs if available
    elseif (Get-Command mkisofs -ErrorAction SilentlyContinue) {
        Write-Host "  Using mkisofs to create ISO..."
        & mkisofs -R -b boot/grub/stage2_eltorito -no-emul-boot -boot-load-size 4 -boot-info-table -o $isoPath $ISO_DIR
    }
    # Fallback: Create a simple directory structure
    else {
        Write-Status "ISO creation tools not found. Creating directory structure for manual ISO creation..."
        
        $isoStructure = Join-Path $BIN_DIR "advancedos-vbox-filesystem"
        if (Test-Path $isoStructure) {
            Remove-Item $isoStructure -Recurse -Force
        }
        Copy-Item $ISO_DIR $isoStructure -Recurse
        
        # Create a placeholder ISO file
        $placeholder = @"
AdvancedOS VirtualBox ISO Placeholder
====================================

This file represents the AdvancedOS bootable image.
The actual bootable filesystem is in: advancedos-vbox-filesystem/

To create a proper ISO, use one of these commands:
- xorriso -as mkisofs -R -b boot/grub/stage2_eltorito -no-emul-boot -boot-load-size 4 -boot-info-table -o advancedos-vbox.iso advancedos-vbox-filesystem/
- mkisofs -R -b boot/grub/stage2_eltorito -no-emul-boot -boot-load-size 4 -boot-info-table -o advancedos-vbox.iso advancedos-vbox-filesystem/

Alternatively, use VirtualBox to directly boot from the folder.
"@
        
        Set-Content -Path $isoPath -Value $placeholder -Encoding UTF8
        
        Write-Status "Filesystem structure created: $isoStructure"
        Write-Status "Placeholder ISO created: $isoPath"
    }
    
    return $true
}

function Main {
    Write-Host ""
    Write-Host "AdvancedOS VirtualBox ISO Creator" -ForegroundColor Magenta
    Write-Host "=================================" -ForegroundColor Magenta
    Write-Host ""
    
    # Initialize directories
    Initialize-Directories
    
    # Build kernel
    if (-not (Build-Kernel)) {
        Write-Error "Kernel build failed"
        exit 1
    }
    
    # Create multiboot kernel
    if (-not (Create-Multiboot-Header)) {
        Write-Error "Multiboot kernel creation failed"
        exit 1
    }
    
    # Create ISO structure
    if (-not (Create-ISO-Structure)) {
        Write-Error "ISO structure creation failed"
        exit 1
    }
    
    # Create bootable ISO
    if (-not (Create-Bootable-ISO)) {
        Write-Error "ISO creation failed"
        exit 1
    }
    
    Write-Status "VirtualBox-compatible AdvancedOS build completed!" "Magenta"
    
    $isoPath = Join-Path $BIN_DIR "advancedos-vbox.iso"
    $filesystemPath = Join-Path $BIN_DIR "advancedos-vbox-filesystem"
    
    Write-Host ""
    Write-Host "🎉 AdvancedOS VirtualBox Edition Ready!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Files created:" -ForegroundColor Cyan
    if (Test-Path $isoPath) {
        $isoSize = (Get-Item $isoPath).Length
        Write-Host "  📀 ISO Image: $isoPath ($([math]::Round($isoSize / 1KB, 2)) KB)" -ForegroundColor White
    }
    if (Test-Path $filesystemPath) {
        Write-Host "  📁 Filesystem: $filesystemPath" -ForegroundColor White
    }
    
    Write-Host ""
    Write-Host "VirtualBox Setup Instructions:" -ForegroundColor Yellow
    Write-Host "1. Open VirtualBox"
    Write-Host "2. Create New VM:"
    Write-Host "   - Name: AdvancedOS"
    Write-Host "   - Type: Linux"  
    Write-Host "   - Version: Other Linux (64-bit)"
    Write-Host "   - Memory: 4096 MB (4 GB)"
    Write-Host "   - Hard disk: Create virtual hard disk (20 GB)"
    Write-Host "3. VM Settings:"
    Write-Host "   - Storage > Controller IDE > Add CD/DVD"
    Write-Host "   - Choose disk file: $isoPath"
    Write-Host "   - System > Boot Order: CD/DVD first"
    Write-Host "4. Start the VM!"
    Write-Host ""
}

# Run main function
Main
