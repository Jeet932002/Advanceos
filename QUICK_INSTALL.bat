@echo off
:: AdvancedOS Quick Install Script
:: ===============================
:: This script provides an easy way to install or test AdvancedOS

title AdvancedOS Quick Installer

:: Check if running as administrator
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo.
    echo  ╔══════════════════════════════════════════════════════════════╗
    echo  ║                      ADMINISTRATOR REQUIRED                  ║
    echo  ╚══════════════════════════════════════════════════════════════╝
    echo.
    echo  This installer requires administrator privileges.
    echo  Please right-click this file and select "Run as administrator"
    echo.
    pause
    exit /b 1
)

:main_menu
cls
echo.
echo  ╔══════════════════════════════════════════════════════════════╗
echo  ║                                                              ║
echo  ║                      AdvancedOS Installer                    ║
echo  ║                                                              ║
echo  ║         The Future of Computing - Secure, Advanced,         ║
echo  ║                    and User-Friendly                         ║
echo  ║                                                              ║
echo  ║                    Version: 1.0.0-dev                       ║
echo  ║                                                              ║
echo  ╚══════════════════════════════════════════════════════════════╝
echo.
echo  What would you like to do?
echo.
echo  1. Build AdvancedOS (recommended first step)
echo  2. Open deployment guide
echo  3. Check system requirements
echo  4. View installation summary
echo  5. Exit
echo.
set /p choice="Enter your choice (1-5): "

if "%choice%"=="1" goto build_os
if "%choice%"=="2" goto open_guide
if "%choice%"=="3" goto check_requirements
if "%choice%"=="4" goto view_summary
if "%choice%"=="5" goto exit_installer
goto main_menu

:build_os
cls
echo.
echo ═══════════════════════════════════════════════════════════════
echo                    BUILDING ADVANCEDOS
echo ═══════════════════════════════════════════════════════════════
echo.
echo This will build the AdvancedOS kernel and create a bootable ISO image.
echo The process may take a few minutes...
echo.
pause

:: Run the ISO builder
powershell -ExecutionPolicy Bypass -Command "& '.\build-iso.ps1' -Clean -Verbose"

if %errorlevel% equ 0 (
    echo.
    echo ✅ BUILD SUCCESSFUL!
    echo.
    echo Your AdvancedOS has been built successfully!
    echo.
    echo Generated files:
    echo - bin\advancedos.iso ^(Bootable ISO image^)
    echo - bin\kernel.bin ^(AdvancedOS kernel^)
    echo - bin\advancedos-filesystem\ ^(File system structure^)
    echo.
    echo Next steps:
    echo 1. Test in a virtual machine ^(VirtualBox, VMware, etc.^)
    echo 2. Create bootable USB for hardware installation
    echo 3. Read the deployment guide for detailed instructions
    echo.
) else (
    echo.
    echo ❌ BUILD FAILED!
    echo.
    echo The build process encountered errors.
    echo Please check the cross-compiler installation and try again.
    echo.
    echo Troubleshooting:
    echo - Ensure x86_64-elf-gcc is installed
    echo - Run install.ps1 to set up the build environment
    echo - Check the build logs for detailed error information
    echo.
)

echo.
echo Press any key to return to main menu...
pause >nul
goto main_menu

:open_guide
cls
echo.
echo ═══════════════════════════════════════════════════════════════
echo                    OPENING DEPLOYMENT GUIDE
echo ═══════════════════════════════════════════════════════════════
echo.

if exist "DEPLOYMENT_GUIDE.md" (
    start notepad "DEPLOYMENT_GUIDE.md"
    echo The deployment guide has been opened in Notepad.
    echo It contains detailed instructions for installing AdvancedOS.
) else (
    echo DEPLOYMENT_GUIDE.md not found!
    echo Please ensure all files are present in the project directory.
)

echo.
echo Press any key to return to main menu...
pause >nul
goto main_menu

:check_requirements
cls
echo.
echo ═══════════════════════════════════════════════════════════════
echo                    SYSTEM REQUIREMENTS CHECK
echo ═══════════════════════════════════════════════════════════════
echo.

echo Checking your system...
echo.

:: Check Windows version
for /f "tokens=4-5 delims=. " %%i in ('ver') do set version=%%i.%%j
echo Windows Version: %version%
if "%version%" geq "10.0" (
    echo ✅ Windows version: Compatible
) else (
    echo ❌ Windows version: Needs Windows 10 or later
)
echo.

:: Check available RAM
for /f "skip=1 tokens=4" %%a in ('wmic computersystem get TotalPhysicalMemory') do (
    set /a ram_gb=%%a/1024/1024/1024
    goto :ram_done
)
:ram_done
echo Available RAM: %ram_gb% GB
if %ram_gb% geq 4 (
    echo ✅ RAM: Sufficient ^(%ram_gb% GB available^)
) else (
    echo ❌ RAM: Insufficient ^(4 GB minimum required^)
)
echo.

:: Check available disk space
for /f "tokens=3" %%a in ('dir /-c ^| find "bytes free"') do set space=%%a
set /a space_gb=%space:,=%/1024/1024/1024
echo Available Disk Space: %space_gb% GB
if %space_gb% geq 25 (
    echo ✅ Disk Space: Sufficient ^(%space_gb% GB available^)
) else (
    echo ❌ Disk Space: Insufficient ^(25 GB minimum required^)
)
echo.

:: Check processor architecture
if "%PROCESSOR_ARCHITECTURE%"=="AMD64" (
    echo ✅ Processor: x86_64 compatible
) else (
    echo ❌ Processor: Requires x86_64 ^(64-bit^) processor
)
echo.

echo ═══════════════════════════════════════════════════════════════
echo                    RECOMMENDATION
echo ═══════════════════════════════════════════════════════════════
echo.
echo For the best AdvancedOS experience, we recommend:
echo - 8 GB+ RAM for optimal performance
echo - 50 GB+ free disk space for full installation
echo - SSD storage for faster boot and operation
echo - Virtualization support enabled in BIOS
echo.

echo Press any key to return to main menu...
pause >nul
goto main_menu

:view_summary
cls
if exist "INSTALLATION_SUMMARY.txt" (
    type "INSTALLATION_SUMMARY.txt"
) else (
    echo INSTALLATION_SUMMARY.txt not found!
    echo Please ensure all files are present in the project directory.
)

echo.
echo Press any key to return to main menu...
pause >nul
goto main_menu

:exit_installer
cls
echo.
echo  ╔══════════════════════════════════════════════════════════════╗
echo  ║                                                              ║
echo  ║                    Thank you for using                       ║
echo  ║                      AdvancedOS Installer                    ║
echo  ║                                                              ║
echo  ║          "Where macOS elegance meets Windows 11 power"      ║
echo  ║                                                              ║
echo  ╚══════════════════════════════════════════════════════════════╝
echo.
echo If you've built AdvancedOS, your next steps are:
echo.
echo 1. Download VirtualBox or VMware for testing
echo 2. Create a new VM with the generated ISO file
echo 3. Or create a bootable USB for hardware installation
echo.
echo For detailed instructions, see DEPLOYMENT_GUIDE.md
echo.
pause
exit /b 0
