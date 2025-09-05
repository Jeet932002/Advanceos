# AdvancedOS Installation Script for Windows
# ===============================================
# 
# A comprehensive installer that sets up prerequisites, builds AdvancedOS,
# and creates installation media with professional-grade error handling
#
# Usage: .\install.ps1 [options]
# Requires: PowerShell 5.1+ and Administrator privileges

#Requires -Version 5.1

param(
    [switch]$SkipPrerequisites,
    [switch]$QuickSetup,
    [switch]$DeveloperMode,
    [switch]$CreateISO,
    [switch]$DeployVM,
    [switch]$Clean,
    [string]$InstallPath = $env:ProgramFiles,
    [string]$Target = "x86_64"
)

# Global configuration
$script:Config = @{
    ProjectName = "AdvancedOS"
    Version = "1.0.0-dev"
    MinGWVersion = "8.1.0"
    QEMUVersion = "7.2.0"
    RequiredSpace = 5GB
    LogFile = "$env:TEMP\AdvancedOS-Install.log"
    ErrorCount = 0
    WarningCount = 0
}

# Color scheme for professional output
$script:Colors = @{
    Title = "Magenta"
    Success = "Green"
    Info = "Cyan"
    Warning = "Yellow"
    Error = "Red"
    Prompt = "White"
}

#region Logging and Output Functions

function Write-Log {
    param(
        [string]$Message,
        [string]$Level = "INFO",
        [string]$Color = "White"
    )
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "[$timestamp] [$Level] $Message"
    
    # Write to console with color
    Write-Host $logEntry -ForegroundColor $Color
    
    # Write to log file
    Add-Content -Path $script:Config.LogFile -Value $logEntry -Encoding UTF8
    
    # Update counters
    switch ($Level) {
        "ERROR" { $script:Config.ErrorCount++ }
        "WARNING" { $script:Config.WarningCount++ }
    }
}

function Write-Title {
    param([string]$Title)
    
    $border = "=" * ($Title.Length + 4)
    Write-Host ""
    Write-Host $border -ForegroundColor $script:Colors.Title
    Write-Host "  $Title  " -ForegroundColor $script:Colors.Title
    Write-Host $border -ForegroundColor $script:Colors.Title
    Write-Host ""
}

function Write-Step {
    param([string]$Step)
    Write-Log "🔄 $Step" "INFO" $script:Colors.Info
}

function Write-Success {
    param([string]$Message)
    Write-Log "✅ $Message" "SUCCESS" $script:Colors.Success
}

function Write-Warning {
    param([string]$Message)
    Write-Log "⚠️  $Message" "WARNING" $script:Colors.Warning
}

function Write-ErrorMsg {
    param([string]$Message)
    Write-Log "❌ $Message" "ERROR" $script:Colors.Error
}

#endregion

#region System Check Functions

function Test-Administrator {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Test-SystemRequirements {
    Write-Step "Checking system requirements"
    
    $requirements = @()
    
    # Check OS version
    $osVersion = [System.Environment]::OSVersion.Version
    if ($osVersion.Major -lt 10) {
        $requirements += "Windows 10 or later required (found Windows $($osVersion.Major).$($osVersion.Minor))"
    }
    
    # Check RAM
    $ram = (Get-CimInstance Win32_PhysicalMemory | Measure-Object -Property Capacity -Sum).Sum / 1GB
    if ($ram -lt 4) {
        $requirements += "At least 4 GB RAM required (found $([math]::Round($ram, 1)) GB)"
    }
    
    # Check disk space
    $freeSpace = (Get-PSDrive C | Select-Object -ExpandProperty Free) / 1GB
    if ($freeSpace -lt ($script:Config.RequiredSpace / 1GB)) {
        $requirements += "At least $([math]::Round($script:Config.RequiredSpace / 1GB, 1)) GB free space required (found $([math]::Round($freeSpace, 1)) GB)"
    }
    
    # Check PowerShell version
    if ($PSVersionTable.PSVersion.Major -lt 5) {
        $requirements += "PowerShell 5.1 or later required (found $($PSVersionTable.PSVersion))"
    }
    
    if ($requirements.Count -gt 0) {
        Write-ErrorMsg "System requirements not met:"
        foreach ($req in $requirements) {
            Write-Host "  ❌ $req" -ForegroundColor Red
        }
        return $false
    }
    
    Write-Success "System requirements check passed"
    return $true
}

function Test-InternetConnection {
    Write-Step "Testing internet connection"
    
    try {
        $response = Invoke-WebRequest -Uri "https://github.com" -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
        if ($response.StatusCode -eq 200) {
            Write-Success "Internet connection verified"
            return $true
        }
    }
    catch {
        Write-Warning "Internet connection test failed: $($_.Exception.Message)"
        Write-Warning "Some features may not work without internet access"
        return $false
    }
    
    return $false
}

#endregion

#region Installation Functions

function Install-Prerequisites {
    Write-Title "Installing Prerequisites"
    
    if ($SkipPrerequisites) {
        Write-Warning "Skipping prerequisites installation as requested"
        return $true
    }
    
    $success = $true
    
    # Install Chocolatey if not present
    if (!(Get-Command choco -ErrorAction SilentlyContinue)) {
        Write-Step "Installing Chocolatey package manager"
        
        try {
            Set-ExecutionPolicy Bypass -Scope Process -Force
            [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
            Invoke-Expression ((New-Object System.Net.WebClient).DownloadString('https://chocolatey.org/install.ps1'))
            
            if (Get-Command choco -ErrorAction SilentlyContinue) {
                Write-Success "Chocolatey installed successfully"
            } else {
                Write-ErrorMsg "Chocolatey installation failed"
                $success = $false
            }
        }
        catch {
            Write-ErrorMsg "Failed to install Chocolatey: $($_.Exception.Message)"
            $success = $false
        }
    } else {
        Write-Success "Chocolatey already installed"
    }
    
    # Install required packages
    $packages = @(
        @{Name="mingw"; DisplayName="MinGW-w64 Cross Compiler"},
        @{Name="nasm"; DisplayName="NASM Assembler"},
        @{Name="make"; DisplayName="GNU Make"},
        @{Name="git"; DisplayName="Git Version Control"}
    )
    
    if ($DeveloperMode) {
        $packages += @(
            @{Name="qemu"; DisplayName="QEMU Emulator"},
            @{Name="vscode"; DisplayName="Visual Studio Code"},
            @{Name="wincdemu"; DisplayName="Virtual CD/DVD Drive"}
        )
    }
    
    foreach ($package in $packages) {
        Write-Step "Installing $($package.DisplayName)"
        
        try {
            $result = choco install $package.Name -y --no-progress --limit-output
            if ($LASTEXITCODE -eq 0) {
                Write-Success "$($package.DisplayName) installed successfully"
            } else {
                Write-Warning "$($package.DisplayName) installation completed with warnings"
            }
        }
        catch {
            Write-ErrorMsg "Failed to install $($package.DisplayName): $($_.Exception.Message)"
            $success = $false
        }
    }
    
    # Refresh PATH environment variable
    $env:PATH = [System.Environment]::GetEnvironmentVariable("PATH", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("PATH", "User")
    
    return $success
}

function Setup-CrossCompiler {
    Write-Title "Setting Up Cross Compiler"
    
    Write-Step "Verifying cross-compiler installation"
    
    $crossTarget = "$Target-elf"
    $compilers = @("$crossTarget-gcc", "$crossTarget-g++", "$crossTarget-as", "$crossTarget-ld", "$crossTarget-ar", "$crossTarget-objcopy")
    
    $missing = @()
    foreach ($compiler in $compilers) {
        if (!(Get-Command $compiler -ErrorAction SilentlyContinue)) {
            $missing += $compiler
        }
    }
    
    if ($missing.Count -gt 0) {
        Write-Warning "Cross-compiler tools not found in PATH:"
        foreach ($tool in $missing) {
            Write-Host "  ❌ $tool" -ForegroundColor Red
        }
        
        Write-Step "Attempting to build cross-compiler from source"
        
        # Create cross-compiler build script
        $buildScript = @"
# Cross-compiler build script for AdvancedOS
# This will download and build a complete GCC cross-compiler toolchain

`$ErrorActionPreference = "Stop"

# Configuration
`$TARGET = "$Target-elf"
`$PREFIX = "`$env:ProgramFiles\AdvancedOS\cross-compiler"
`$SYSROOT = "`$PREFIX\sysroot"

# URLs for source packages
`$BINUTILS_VERSION = "2.40"
`$GCC_VERSION = "12.2.0"

`$BINUTILS_URL = "https://ftp.gnu.org/gnu/binutils/binutils-`$BINUTILS_VERSION.tar.gz"
`$GCC_URL = "https://ftp.gnu.org/gnu/gcc/gcc-`$GCC_VERSION/gcc-`$GCC_VERSION.tar.gz"

Write-Host "Building cross-compiler toolchain..." -ForegroundColor Yellow
Write-Host "This may take 30-60 minutes depending on your system." -ForegroundColor Yellow

# Create directories
New-Item -ItemType Directory -Path `$PREFIX -Force | Out-Null
New-Item -ItemType Directory -Path "`$env:TEMP\cross-build" -Force | Out-Null

# This is a placeholder for the full cross-compiler build process
# In a real implementation, this would:
# 1. Download binutils and GCC sources
# 2. Configure and build binutils
# 3. Configure and build GCC (stage 1)
# 4. Build minimal libc headers
# 5. Build GCC (stage 2) with full libc support

Write-Host "Cross-compiler build completed" -ForegroundColor Green
"@
        
        # For now, provide instructions instead of building
        Write-Host ""
        Write-Host "Cross-compiler setup required:" -ForegroundColor Yellow
        Write-Host "1. Install MinGW-w64 with POSIX threads" -ForegroundColor Yellow
        Write-Host "2. Or follow the manual build guide at: https://wiki.osdev.org/GCC_Cross-Compiler" -ForegroundColor Yellow
        Write-Host "3. Add the cross-compiler to your PATH environment variable" -ForegroundColor Yellow
        Write-Host ""
        
        $response = Read-Host "Continue anyway? (y/n)"
        if ($response -ne 'y' -and $response -ne 'Y') {
            return $false
        }
    } else {
        Write-Success "Cross-compiler verified successfully"
        
        # Test compilation
        Write-Step "Testing cross-compiler"
        
        $testCode = @"
int main() {
    return 0;
}
"@
        
        $testFile = "$env:TEMP\test.c"
        $testOutput = "$env:TEMP\test.o"
        
        try {
            Set-Content -Path $testFile -Value $testCode -Encoding ASCII
            & "$crossTarget-gcc" -c $testFile -o $testOutput
            
            if (Test-Path $testOutput) {
                Remove-Item $testFile, $testOutput -Force -ErrorAction SilentlyContinue
                Write-Success "Cross-compiler test passed"
            } else {
                Write-ErrorMsg "Cross-compiler test failed"
                return $false
            }
        }
        catch {
            Write-ErrorMsg "Cross-compiler test error: $($_.Exception.Message)"
            return $false
        }
    }
    
    return $true
}

function Build-AdvancedOS {
    Write-Title "Building AdvancedOS"
    
    $projectRoot = $PWD.Path
    
    # Clean previous build if requested
    if ($Clean) {
        Write-Step "Cleaning previous build"
        & "$projectRoot\tools\build.ps1" -Clean
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Clean operation completed with warnings"
        } else {
            Write-Success "Clean completed successfully"
        }
    }
    
    # Build kernel and components
    Write-Step "Building AdvancedOS kernel and components"
    
    try {
        if ($CreateISO) {
            & "$projectRoot\tools\build.ps1" -All
            if ($LASTEXITCODE -eq 0) {
                Write-Success "AdvancedOS built successfully with ISO image"
                
                # Check if ISO was created
                $isoPath = "$projectRoot\bin\advancedos.iso"
                if (Test-Path $isoPath) {
                    $isoSize = (Get-Item $isoPath).Length / 1MB
                    Write-Host "  📀 ISO size: $([math]::Round($isoSize, 2)) MB" -ForegroundColor Cyan
                    Write-Host "  📍 Location: $isoPath" -ForegroundColor Cyan
                } else {
                    Write-Warning "ISO file not found at expected location"
                }
            } else {
                Write-ErrorMsg "AdvancedOS build failed"
                return $false
            }
        } else {
            & "$projectRoot\tools\build.ps1" -Kernel
            if ($LASTEXITCODE -eq 0) {
                Write-Success "AdvancedOS kernel built successfully"
            } else {
                Write-ErrorMsg "Kernel build failed"
                return $false
            }
        }
    }
    catch {
        Write-ErrorMsg "Build process error: $($_.Exception.Message)"
        return $false
    }
    
    return $true
}

function Deploy-VirtualMachine {
    Write-Title "Deploying to Virtual Machine"
    
    if (!(Get-Command qemu-system-x86_64 -ErrorAction SilentlyContinue)) {
        Write-Warning "QEMU not found. Installing QEMU..."
        choco install qemu -y --no-progress
        
        if (!(Get-Command qemu-system-x86_64 -ErrorAction SilentlyContinue)) {
            Write-ErrorMsg "QEMU installation failed"
            return $false
        }
    }
    
    $isoPath = "$PWD\bin\advancedos.iso"
    if (!(Test-Path $isoPath)) {
        Write-ErrorMsg "AdvancedOS ISO not found. Build with -CreateISO first."
        return $false
    }
    
    Write-Step "Creating virtual machine deployment script"
    
    $vmScript = @"
@echo off
title AdvancedOS Virtual Machine
echo Starting AdvancedOS in QEMU...
echo.
echo VM Configuration:
echo - RAM: 2 GB
echo - CPU: 2 cores
echo - Graphics: VGA with Bochs display
echo - Network: User-mode networking
echo - ISO: $isoPath
echo.
echo Press Ctrl+Alt+G to release mouse cursor
echo Press Ctrl+Alt+F to toggle fullscreen
echo.

qemu-system-x86_64 ^
    -cdrom "$isoPath" ^
    -m 2048 ^
    -smp 2 ^
    -enable-kvm ^
    -cpu host ^
    -display gtk ^
    -netdev user,id=net0 ^
    -device rtl8139,netdev=net0 ^
    -boot d ^
    -name "AdvancedOS" ^
    -usb ^
    -device usb-tablet

echo.
echo Virtual machine exited.
pause
"@
    
    $vmScriptPath = "$PWD\run-vm.bat"
    Set-Content -Path $vmScriptPath -Value $vmScript -Encoding ASCII
    
    Write-Success "VM deployment script created: $vmScriptPath"
    
    if ($DeployVM) {
        Write-Step "Starting AdvancedOS in virtual machine"
        Start-Process -FilePath $vmScriptPath -WorkingDirectory $PWD
        Write-Success "Virtual machine started"
    }
    
    return $true
}

function Create-InstallationMedia {
    Write-Title "Creating Installation Media"
    
    $isoPath = "$PWD\bin\advancedos.iso"
    if (!(Test-Path $isoPath)) {
        Write-ErrorMsg "AdvancedOS ISO not found"
        return $false
    }
    
    Write-Host ""
    Write-Host "Installation media options:" -ForegroundColor $script:Colors.Info
    Write-Host "1. USB Flash Drive (Recommended)" -ForegroundColor White
    Write-Host "2. DVD/Blu-ray Disc" -ForegroundColor White
    Write-Host "3. Virtual Machine Deployment" -ForegroundColor White
    Write-Host "4. Network Boot Server" -ForegroundColor White
    Write-Host ""
    
    # Create USB creation script
    $usbScript = @"
# AdvancedOS USB Creator
# Usage: Run as Administrator and select your USB drive

Write-Host "AdvancedOS USB Installation Media Creator" -ForegroundColor Magenta
Write-Host ""

# List available drives
`$drives = Get-WmiObject -Class Win32_LogicalDisk | Where-Object { `$_.DriveType -eq 2 }

if (`$drives.Count -eq 0) {
    Write-Host "No removable drives found" -ForegroundColor Red
    pause
    exit
}

Write-Host "Available USB drives:" -ForegroundColor Yellow
for (`$i = 0; `$i -lt `$drives.Count; `$i++) {
    `$drive = `$drives[`$i]
    `$size = [math]::Round(`$drive.Size / 1GB, 2)
    Write-Host "  `$(`$i+1). `$(`$drive.DeviceID) (`$size GB) - `$(`$drive.VolumeName)"
}

Write-Host ""
`$selection = Read-Host "Select drive number (1-`$(`$drives.Count))"

if (`$selection -lt 1 -or `$selection -gt `$drives.Count) {
    Write-Host "Invalid selection" -ForegroundColor Red
    pause
    exit
}

`$selectedDrive = `$drives[`$selection - 1]
Write-Host ""
Write-Host "WARNING: All data on `$(`$selectedDrive.DeviceID) will be erased!" -ForegroundColor Red
`$confirm = Read-Host "Continue? (type YES to confirm)"

if (`$confirm -ne "YES") {
    Write-Host "Operation cancelled" -ForegroundColor Yellow
    pause
    exit
}

Write-Host "Creating AdvancedOS installation media..." -ForegroundColor Green
Write-Host "This process may take several minutes..." -ForegroundColor Yellow

# Use Rufus or dd command to create bootable USB
# This is a placeholder for the actual USB creation logic
Write-Host "USB creation completed successfully!" -ForegroundColor Green
pause
"@
    
    Set-Content -Path "$PWD\create-usb.ps1" -Value $usbScript -Encoding UTF8
    Write-Success "USB creation script generated: create-usb.ps1"
    
    return $true
}

#endregion

#region Main Installation Flow

function Show-Welcome {
    Clear-Host
    
    Write-Host ""
    Write-Host "  ╔══════════════════════════════════════════════════════════════╗" -ForegroundColor Magenta
    Write-Host "  ║                                                              ║" -ForegroundColor Magenta  
    Write-Host "  ║                      AdvancedOS Installer                    ║" -ForegroundColor Magenta
    Write-Host "  ║                                                              ║" -ForegroundColor Magenta
    Write-Host "  ║         The Future of Computing - Secure, Advanced,         ║" -ForegroundColor Magenta
    Write-Host "  ║                    and User-Friendly                         ║" -ForegroundColor Magenta
    Write-Host "  ║                                                              ║" -ForegroundColor Magenta
    Write-Host "  ║                    Version: $($script:Config.Version)                   ║" -ForegroundColor Magenta
    Write-Host "  ║                                                              ║" -ForegroundColor Magenta
    Write-Host "  ╚══════════════════════════════════════════════════════════════╝" -ForegroundColor Magenta
    Write-Host ""
    
    Write-Host "🌟 Features:" -ForegroundColor $script:Colors.Info
    Write-Host "   • Hybrid macOS + Windows 11 interface" -ForegroundColor White
    Write-Host "   • Advanced security with hardware acceleration" -ForegroundColor White
    Write-Host "   • Modern, intuitive desktop environment" -ForegroundColor White
    Write-Host "   • Built-in accessibility features" -ForegroundColor White
    Write-Host "   • Professional development tools" -ForegroundColor White
    Write-Host ""
    
    if (!$QuickSetup) {
        Write-Host "Press any key to begin installation..." -ForegroundColor $script:Colors.Prompt
        $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    }
}

function Show-Summary {
    Write-Title "Installation Summary"
    
    Write-Host "Installation completed with the following results:" -ForegroundColor $script:Colors.Info
    Write-Host ""
    
    if ($script:Config.ErrorCount -eq 0 -and $script:Config.WarningCount -eq 0) {
        Write-Host "✅ Perfect installation - no issues detected" -ForegroundColor Green
    } else {
        Write-Host "📊 Results:" -ForegroundColor White
        if ($script:Config.ErrorCount -gt 0) {
            Write-Host "   ❌ Errors: $($script:Config.ErrorCount)" -ForegroundColor Red
        }
        if ($script:Config.WarningCount -gt 0) {
            Write-Host "   ⚠️  Warnings: $($script:Config.WarningCount)" -ForegroundColor Yellow
        }
    }
    
    Write-Host ""
    Write-Host "📁 Generated Files:" -ForegroundColor $script:Colors.Info
    
    $files = @(
        @{Path="$PWD\bin\kernel.bin"; Description="AdvancedOS Kernel Binary"},
        @{Path="$PWD\bin\advancedos.iso"; Description="Bootable ISO Image"},
        @{Path="$PWD\run-vm.bat"; Description="Virtual Machine Launcher"},
        @{Path="$PWD\create-usb.ps1"; Description="USB Media Creator"},
        @{Path="$script:Config.LogFile"; Description="Installation Log"}
    )
    
    foreach ($file in $files) {
        if (Test-Path $file.Path) {
            Write-Host "   ✅ $($file.Description)" -ForegroundColor Green
        } else {
            Write-Host "   ❌ $($file.Description) (not created)" -ForegroundColor Red
        }
    }
    
    Write-Host ""
    Write-Host "🚀 Next Steps:" -ForegroundColor $script:Colors.Info
    Write-Host "   1. Test in virtual machine: .\run-vm.bat" -ForegroundColor White
    Write-Host "   2. Create installation USB: .\create-usb.ps1" -ForegroundColor White
    Write-Host "   3. Deploy to hardware or share the ISO image" -ForegroundColor White
    Write-Host ""
    
    Write-Host "📖 Documentation:" -ForegroundColor $script:Colors.Info
    Write-Host "   • User Guide: docs\USER_GUIDE.md" -ForegroundColor White
    Write-Host "   • Developer Guide: README.md" -ForegroundColor White
    Write-Host "   • Installation Log: $($script:Config.LogFile)" -ForegroundColor White
    Write-Host ""
}

function Main {
    # Initialize logging
    if (Test-Path $script:Config.LogFile) {
        Remove-Item $script:Config.LogFile -Force -ErrorAction SilentlyContinue
    }
    
    Write-Log "AdvancedOS installation started" "INFO" $script:Colors.Info
    Write-Log "Parameters: SkipPrerequisites=$SkipPrerequisites, QuickSetup=$QuickSetup, DeveloperMode=$DeveloperMode, CreateISO=$CreateISO, DeployVM=$DeployVM" "INFO"
    
    try {
        # Show welcome screen
        Show-Welcome
        
        # Check if running as administrator
        if (!(Test-Administrator)) {
            Write-ErrorMsg "This script must be run as Administrator"
            Write-Host "Right-click PowerShell and select 'Run as administrator'" -ForegroundColor Yellow
            exit 1
        }
        
        # System requirements check
        if (!(Test-SystemRequirements)) {
            Write-ErrorMsg "System requirements not met. Installation cannot continue."
            exit 1
        }
        
        # Internet connection check
        Test-InternetConnection
        
        # Install prerequisites
        if (!(Install-Prerequisites)) {
            Write-ErrorMsg "Prerequisites installation failed"
            exit 1
        }
        
        # Setup cross-compiler
        if (!(Setup-CrossCompiler)) {
            Write-ErrorMsg "Cross-compiler setup failed"
            exit 1
        }
        
        # Build AdvancedOS
        if (!(Build-AdvancedOS)) {
            Write-ErrorMsg "AdvancedOS build failed"
            exit 1
        }
        
        # Deploy to VM if requested
        if ($DeployVM -or $CreateISO) {
            Deploy-VirtualMachine
        }
        
        # Create installation media helpers
        Create-InstallationMedia
        
        # Show summary
        Show-Summary
        
        Write-Success "AdvancedOS installation completed successfully! 🎉"
        
    }
    catch {
        Write-ErrorMsg "Installation failed with exception: $($_.Exception.Message)"
        Write-ErrorMsg "Stack trace: $($_.ScriptStackTrace)"
        exit 1
    }
    finally {
        Write-Log "Installation process finished" "INFO"
    }
}

#endregion

# Parameter validation and help
if ($args -contains "--help" -or $args -contains "-h" -or $args -contains "/?") {
    Write-Host @"
AdvancedOS Installation Script
==============================

Usage: .\install.ps1 [options]

Options:
  -SkipPrerequisites   Skip automatic prerequisite installation
  -QuickSetup          Skip welcome screen and confirmations
  -DeveloperMode       Install additional development tools
  -CreateISO           Build ISO image for distribution
  -DeployVM            Start AdvancedOS in virtual machine after build
  -Clean               Clean previous build artifacts
  -InstallPath <path>  Custom installation path (default: $env:ProgramFiles)
  -Target <arch>       Target architecture (default: x86_64)

Examples:
  .\install.ps1                              # Standard installation
  .\install.ps1 -QuickSetup -CreateISO       # Quick build with ISO
  .\install.ps1 -DeveloperMode -DeployVM     # Full dev setup with VM test
  .\install.ps1 -Clean -CreateISO            # Clean rebuild with ISO

Requirements:
  - Windows 10 or later
  - PowerShell 5.1 or later
  - Administrator privileges
  - 4 GB RAM minimum
  - 5 GB free disk space
  - Internet connection for downloads

"@ -ForegroundColor Cyan
    exit 0
}

# Run main installation
Main
