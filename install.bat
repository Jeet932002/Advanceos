@echo off
REM AdvancedOS Installation Script for Windows (Batch)
REM ================================================
REM 
REM Simple installation script for users who prefer batch files
REM or have PowerShell execution policy restrictions
REM
REM Usage: install.bat [options]
REM Requires: Administrator privileges

title AdvancedOS Installation

echo.
echo   ╔══════════════════════════════════════════════════════════════╗
echo   ║                                                              ║
echo   ║                      AdvancedOS Installer                    ║
echo   ║                                                              ║
echo   ║         The Future of Computing - Secure, Advanced,         ║
echo   ║                    and User-Friendly                         ║
echo   ║                                                              ║
echo   ║                    Version: 1.0.0-dev                       ║
echo   ║                                                              ║
echo   ╚══════════════════════════════════════════════════════════════╝
echo.

REM Check command line arguments
set SKIP_PREREQ=0
set QUICK_SETUP=0
set DEVELOPER_MODE=0
set CREATE_ISO=0
set DEPLOY_VM=0
set CLEAN_BUILD=0

:ParseArgs
if "%1"=="" goto :StartInstall
if /i "%1"=="--skip-prerequisites" set SKIP_PREREQ=1
if /i "%1"=="--quick" set QUICK_SETUP=1
if /i "%1"=="--developer" set DEVELOPER_MODE=1
if /i "%1"=="--iso" set CREATE_ISO=1
if /i "%1"=="--vm" set DEPLOY_VM=1
if /i "%1"=="--clean" set CLEAN_BUILD=1
if /i "%1"=="--help" goto :ShowHelp
if /i "%1"=="-h" goto :ShowHelp
if /i "%1"=="/?" goto :ShowHelp
shift
goto :ParseArgs

:ShowHelp
echo AdvancedOS Installation Script (Batch Version)
echo ==============================================
echo.
echo Usage: install.bat [options]
echo.
echo Options:
echo   --skip-prerequisites   Skip automatic prerequisite installation
echo   --quick                Skip welcome screen and confirmations
echo   --developer            Install additional development tools
echo   --iso                  Build ISO image for distribution
echo   --vm                   Start AdvancedOS in virtual machine after build
echo   --clean                Clean previous build artifacts
echo   --help, -h, /?         Show this help message
echo.
echo Examples:
echo   install.bat                        # Standard installation
echo   install.bat --quick --iso          # Quick build with ISO
echo   install.bat --developer --vm       # Full dev setup with VM test
echo   install.bat --clean --iso          # Clean rebuild with ISO
echo.
echo Requirements:
echo   - Windows 10 or later
echo   - Administrator privileges
echo   - 4 GB RAM minimum
echo   - 5 GB free disk space
echo   - Internet connection for downloads
echo.
pause
exit /b 0

:StartInstall
REM Check for administrator privileges
echo Checking administrator privileges...
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo ERROR: This script must be run as Administrator
    echo Right-click this batch file and select "Run as administrator"
    echo.
    pause
    exit /b 1
)

echo SUCCESS: Administrator privileges confirmed
echo.

REM Display features if not in quick mode
if %QUICK_SETUP%==0 (
    echo Features:
    echo   • Hybrid macOS + Windows 11 interface
    echo   • Advanced security with hardware acceleration
    echo   • Modern, intuitive desktop environment
    echo   • Built-in accessibility features
    echo   • Professional development tools
    echo.
    echo Press any key to begin installation...
    pause >nul
    echo.
)

REM Check system requirements
echo Checking system requirements...

REM Check Windows version
for /f "tokens=4-5 delims=. " %%i in ('ver') do set VERSION=%%i.%%j
if "%VERSION%" lss "10.0" (
    echo ERROR: Windows 10 or later required
    echo Found Windows version: %VERSION%
    pause
    exit /b 1
)

echo SUCCESS: Windows version check passed
echo.

REM Check for PowerShell availability
echo Checking for PowerShell...
powershell -Command "Write-Host 'PowerShell is available'" >nul 2>&1
if %errorLevel% neq 0 (
    echo WARNING: PowerShell not available or restricted
    echo Continuing with basic batch installation...
) else (
    echo SUCCESS: PowerShell is available
    
    REM If PowerShell is available, delegate to the PowerShell installer
    echo Delegating to PowerShell installer for advanced features...
    echo.
    
    set PS_ARGS=
    if %SKIP_PREREQ%==1 set PS_ARGS=%PS_ARGS% -SkipPrerequisites
    if %QUICK_SETUP%==1 set PS_ARGS=%PS_ARGS% -QuickSetup
    if %DEVELOPER_MODE%==1 set PS_ARGS=%PS_ARGS% -DeveloperMode
    if %CREATE_ISO%==1 set PS_ARGS=%PS_ARGS% -CreateISO
    if %DEPLOY_VM%==1 set PS_ARGS=%PS_ARGS% -DeployVM
    if %CLEAN_BUILD%==1 set PS_ARGS=%PS_ARGS% -Clean
    
    echo Executing: powershell -ExecutionPolicy Bypass -File "install.ps1" %PS_ARGS%
    powershell -ExecutionPolicy Bypass -File "install.ps1" %PS_ARGS%
    
    if %errorLevel% equ 0 (
        echo.
        echo SUCCESS: AdvancedOS installation completed successfully!
    ) else (
        echo.
        echo ERROR: Installation failed with PowerShell installer
        echo Falling back to basic batch installation...
        goto :BasicInstall
    )
    
    echo.
    pause
    exit /b %errorLevel%
)

:BasicInstall
echo.
echo ===============================================
echo Starting Basic Installation (Batch Mode Only)
echo ===============================================
echo.

REM Check for required tools
echo Checking for required development tools...

REM Check for make
where make >nul 2>&1
if %errorLevel% neq 0 (
    echo WARNING: GNU Make not found in PATH
    echo You may need to install MinGW-w64 or MSYS2
) else (
    echo SUCCESS: GNU Make found
)

REM Check for cross-compiler
where x86_64-elf-gcc >nul 2>&1
if %errorLevel% neq 0 (
    echo WARNING: Cross-compiler not found in PATH
    echo You need to install a cross-compiler toolchain
) else (
    echo SUCCESS: Cross-compiler found
)

REM Check for NASM
where nasm >nul 2>&1
if %errorLevel% neq 0 (
    echo WARNING: NASM assembler not found in PATH
) else (
    echo SUCCESS: NASM assembler found
)

echo.

REM Clean build if requested
if %CLEAN_BUILD%==1 (
    echo Cleaning previous build...
    if exist "build" rmdir /s /q "build"
    if exist "bin" rmdir /s /q "bin"
    echo SUCCESS: Clean completed
    echo.
)

REM Try to build using existing build script
if exist "tools\build.ps1" (
    echo Found PowerShell build script, attempting to use it...
    
    if %CREATE_ISO%==1 (
        powershell -ExecutionPolicy Bypass -Command "& '.\tools\build.ps1' -All"
    ) else (
        powershell -ExecutionPolicy Bypass -Command "& '.\tools\build.ps1' -Kernel"
    )
    
    if %errorLevel% equ 0 (
        echo SUCCESS: Build completed using PowerShell script
        goto :BuildComplete
    ) else (
        echo WARNING: PowerShell build failed, trying alternative...
    )
)

REM Alternative build using make
if exist "Makefile" (
    echo Using Makefile for build...
    
    if %CREATE_ISO%==1 (
        make all
    ) else (
        make kernel
    )
    
    if %errorLevel% equ 0 (
        echo SUCCESS: Build completed using Makefile
        goto :BuildComplete
    ) else (
        echo ERROR: Makefile build failed
        goto :InstallError
    )
) else (
    echo ERROR: No build system found (no Makefile or build.ps1)
    goto :InstallError
)

:BuildComplete
echo.
echo ===============================================
echo             Build Completed Successfully
echo ===============================================
echo.

REM Check what was built
if exist "bin\kernel.bin" (
    echo SUCCESS: Kernel binary created
    for %%A in ("bin\kernel.bin") do echo   Size: %%~zA bytes
) else (
    echo WARNING: Kernel binary not found
)

if exist "bin\advancedos.iso" (
    echo SUCCESS: ISO image created
    for %%A in ("bin\advancedos.iso") do (
        set /a SIZE_MB=%%~zA/1048576
        echo   Size: !SIZE_MB! MB
    )
) else if %CREATE_ISO%==1 (
    echo WARNING: ISO image not created
)

echo.

REM Create helper scripts
echo Creating helper scripts...

REM Create VM launcher script
if exist "bin\advancedos.iso" (
    (
        echo @echo off
        echo title AdvancedOS Virtual Machine
        echo echo Starting AdvancedOS in QEMU...
        echo echo.
        echo echo VM Configuration:
        echo echo - RAM: 2 GB
        echo echo - CPU: 2 cores
        echo echo - Graphics: VGA
        echo echo - ISO: bin\advancedos.iso
        echo echo.
        echo qemu-system-x86_64 -cdrom "bin\advancedos.iso" -m 2048 -smp 2 -boot d -name "AdvancedOS"
        echo echo.
        echo echo Virtual machine exited.
        echo pause
    ) > "run-vm.bat"
    echo SUCCESS: VM launcher created (run-vm.bat)
    
    REM Launch VM if requested
    if %DEPLOY_VM%==1 (
        echo Starting AdvancedOS in virtual machine...
        start "AdvancedOS VM" "run-vm.bat"
        echo SUCCESS: Virtual machine started
    )
)

REM Create installation summary
(
    echo AdvancedOS Installation Summary
    echo ==============================
    echo.
    echo Installation Date: %DATE% %TIME%
    echo Installation Method: Batch Script
    echo.
    echo Generated Files:
    if exist "bin\kernel.bin" echo   ✓ Kernel Binary: bin\kernel.bin
    if exist "bin\advancedos.iso" echo   ✓ ISO Image: bin\advancedos.iso
    if exist "run-vm.bat" echo   ✓ VM Launcher: run-vm.bat
    echo.
    echo Next Steps:
    echo   1. Test in virtual machine: run-vm.bat
    echo   2. Create installation media from ISO
    echo   3. Install on target hardware
    echo.
    echo For advanced features, use the PowerShell installer:
    echo   powershell -ExecutionPolicy Bypass -File "install.ps1"
    echo.
) > "installation-summary.txt"

echo SUCCESS: Installation summary created (installation-summary.txt)
echo.

goto :InstallSuccess

:InstallError
echo.
echo ===============================================
echo               Installation Failed
echo ===============================================
echo.
echo The installation encountered errors. Common solutions:
echo.
echo 1. Install MinGW-w64 or MSYS2 for build tools
echo 2. Install a cross-compiler toolchain (x86_64-elf-gcc)
echo 3. Install NASM assembler
echo 4. Use the PowerShell installer for automatic setup:
echo    powershell -ExecutionPolicy Bypass -File "install.ps1"
echo.
echo For more help, see README.md or docs\USER_GUIDE.md
echo.
pause
exit /b 1

:InstallSuccess
echo ===============================================
echo        AdvancedOS Installation Completed!
echo ===============================================
echo.
echo Your hybrid operating system is ready! 🎉
echo.
echo What you can do now:
echo   • Test in VM:     run-vm.bat
echo   • View summary:   installation-summary.txt
echo   • Read guide:     docs\USER_GUIDE.md
echo.
echo Thank you for trying AdvancedOS!
echo The future of computing starts here.
echo.
pause
exit /b 0
