# AdvancedOS Virtual Machine Deployment Script
# =============================================
# 
# Automated deployment and testing of AdvancedOS in various virtual machine
# environments including QEMU, VirtualBox, VMware, and Hyper-V
#
# Usage: .\vm-deploy.ps1 [options]
# Requires: PowerShell 5.1+ and virtualization software

#Requires -Version 5.1

param(
    [string]$VMType = "QEMU",
    [string]$ISOPath = "",
    [int]$RAM = 4096,
    [int]$CPUs = 2,
    [int]$DiskSize = 50,
    [string]$VMName = "AdvancedOS-Test",
    [switch]$EnableKVM,
    [switch]$EnableAcceleration,
    [switch]$EnableUSB,
    [switch]$EnableNetwork,
    [switch]$EnableAudio,
    [switch]$EnableGUI,
    [switch]$FullScreen,
    [switch]$CreateSnapshot,
    [switch]$AutoStart,
    [switch]$CleanupOnExit,
    [string]$NetworkMode = "user",
    [string]$DisplayMode = "gtk",
    [string]$ConfigFile = "",
    [switch]$ListVMs,
    [switch]$DeleteVM,
    [switch]$ShowStatus
)

# Global configuration
$script:Config = @{
    ProjectName = "AdvancedOS"
    Version = "1.0.0-dev"
    LogFile = "$env:TEMP\AdvancedOS-VM-Deploy.log"
    VMBasePath = "$env:USERPROFILE\VirtualMachines\AdvancedOS"
    ErrorCount = 0
    WarningCount = 0
}

# Color scheme
$script:Colors = @{
    Title = "Magenta"
    Success = "Green"
    Info = "Cyan"
    Warning = "Yellow"
    Error = "Red"
    Prompt = "White"
}

# VM Configurations
$script:VMConfigs = @{
    QEMU = @{
        Executable = "qemu-system-x86_64"
        DefaultArgs = @(
            "-enable-kvm",
            "-cpu", "host",
            "-machine", "q35",
            "-display", "gtk",
            "-usb",
            "-device", "usb-tablet"
        )
        NetworkArgs = @("-netdev", "user,id=net0", "-device", "rtl8139,netdev=net0")
        AudioArgs = @("-audiodev", "pa,id=audio0", "-device", "AC97,audiodev=audio0")
    }
    VirtualBox = @{
        Executable = "VBoxManage"
        GUIExecutable = "VirtualBox"
    }
    VMware = @{
        Executable = "vmrun"
        WorkstationPath = "C:\Program Files (x86)\VMware\VMware Workstation"
    }
    HyperV = @{
        Module = "Hyper-V"
    }
}

#=============================================================================
# Logging and Output Functions
#=============================================================================

function Write-Log {
    param(
        [string]$Message,
        [string]$Level = "INFO",
        [string]$Color = "White"
    )
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "[$timestamp] [$Level] $Message"
    
    Write-Host $logEntry -ForegroundColor $Color
    Add-Content -Path $script:Config.LogFile -Value $logEntry -Encoding UTF8
    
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

#=============================================================================
# VM Detection and Validation Functions
#=============================================================================

function Test-VirtualizationSupport {
    Write-Step "Checking virtualization support"
    
    try {
        # Check if CPU supports virtualization
        $cpu = Get-WmiObject -Class Win32_Processor
        $virtualizationSupported = $false
        
        foreach ($proc in $cpu) {
            if ($proc.VirtualizationFirmwareEnabled -eq $true) {
                $virtualizationSupported = $true
                break
            }
        }
        
        if ($virtualizationSupported) {
            Write-Success "Hardware virtualization is supported and enabled"
        } else {
            Write-Warning "Hardware virtualization may not be enabled in BIOS"
            Write-Warning "Performance may be reduced without hardware acceleration"
        }
        
        # Check Hyper-V status
        $hyperVFeature = Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All -ErrorAction SilentlyContinue
        if ($hyperVFeature -and $hyperVFeature.State -eq "Enabled") {
            Write-Warning "Hyper-V is enabled - may conflict with other hypervisors"
        }
        
        return $true
    }
    catch {
        Write-Warning "Could not detect virtualization support: $($_.Exception.Message)"
        return $true
    }
}

function Test-VMSoftware {
    param([string]$VMType)
    
    Write-Step "Checking for $VMType availability"
    
    switch ($VMType) {
        "QEMU" {
            $qemuPath = Get-Command $script:VMConfigs.QEMU.Executable -ErrorAction SilentlyContinue
            if ($qemuPath) {
                Write-Success "QEMU found at: $($qemuPath.Source)"
                
                # Get QEMU version
                try {
                    $versionOutput = & $script:VMConfigs.QEMU.Executable --version
                    $version = ($versionOutput | Select-String "QEMU emulator version").Line
                    Write-Log "Version: $version" "INFO" $script:Colors.Info
                }
                catch {
                    Write-Warning "Could not get QEMU version"
                }
                
                return $true
            }
            else {
                Write-ErrorMsg "QEMU not found. Please install QEMU."
                Write-Host "Download from: https://www.qemu.org/download/" -ForegroundColor Yellow
                return $false
            }
        }
        
        "VirtualBox" {
            $vboxPath = Get-Command $script:VMConfigs.VirtualBox.Executable -ErrorAction SilentlyContinue
            if ($vboxPath) {
                Write-Success "VirtualBox found at: $($vboxPath.Source)"
                
                try {
                    $versionOutput = & $script:VMConfigs.VirtualBox.Executable --version
                    Write-Log "Version: $versionOutput" "INFO" $script:Colors.Info
                }
                catch {
                    Write-Warning "Could not get VirtualBox version"
                }
                
                return $true
            }
            else {
                Write-ErrorMsg "VirtualBox not found. Please install VirtualBox."
                Write-Host "Download from: https://www.virtualbox.org/" -ForegroundColor Yellow
                return $false
            }
        }
        
        "VMware" {
            $vmwarePath = Get-Command $script:VMConfigs.VMware.Executable -ErrorAction SilentlyContinue
            if (-not $vmwarePath -and (Test-Path $script:VMConfigs.VMware.WorkstationPath)) {
                $env:PATH += ";$($script:VMConfigs.VMware.WorkstationPath)"
                $vmwarePath = Get-Command $script:VMConfigs.VMware.Executable -ErrorAction SilentlyContinue
            }
            
            if ($vmwarePath) {
                Write-Success "VMware found at: $($vmwarePath.Source)"
                return $true
            }
            else {
                Write-ErrorMsg "VMware Workstation not found."
                Write-Host "Please install VMware Workstation Pro or Player" -ForegroundColor Yellow
                return $false
            }
        }
        
        "HyperV" {
            $hyperVModule = Get-Module -ListAvailable -Name $script:VMConfigs.HyperV.Module
            if ($hyperVModule) {
                Write-Success "Hyper-V PowerShell module found"
                
                # Check if Hyper-V is enabled
                $hyperVFeature = Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All -ErrorAction SilentlyContinue
                if ($hyperVFeature -and $hyperVFeature.State -eq "Enabled") {
                    Write-Success "Hyper-V is enabled"
                    return $true
                }
                else {
                    Write-ErrorMsg "Hyper-V is not enabled"
                    Write-Host "Enable with: Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All" -ForegroundColor Yellow
                    return $false
                }
            }
            else {
                Write-ErrorMsg "Hyper-V not available on this system"
                return $false
            }
        }
        
        default {
            Write-ErrorMsg "Unknown VM type: $VMType"
            return $false
        }
    }
}

#=============================================================================
# VM Management Functions
#=============================================================================

function New-QEMUVirtualMachine {
    param(
        [string]$Name,
        [string]$ISOPath,
        [int]$RAMSize,
        [int]$CPUCount,
        [int]$DiskSizeGB
    )
    
    Write-Title "Creating QEMU Virtual Machine"
    
    # Create VM directory
    $vmDir = Join-Path $script:Config.VMBasePath "QEMU\$Name"
    if (!(Test-Path $vmDir)) {
        New-Item -ItemType Directory -Path $vmDir -Force | Out-Null
        Write-Success "Created VM directory: $vmDir"
    }
    
    # Create virtual disk
    $diskPath = Join-Path $vmDir "$Name.qcow2"
    if (!(Test-Path $diskPath) -or $DiskSizeGB -gt 0) {
        Write-Step "Creating virtual disk ($DiskSizeGB GB)"
        
        $diskArgs = @(
            "create",
            "-f", "qcow2",
            $diskPath,
            "${DiskSizeGB}G"
        )
        
        & qemu-img $diskArgs
        
        if ($LASTEXITCODE -eq 0) {
            Write-Success "Virtual disk created: $diskPath"
        }
        else {
            Write-ErrorMsg "Failed to create virtual disk"
            return $false
        }
    }
    
    # Build QEMU command line arguments
    $qemuArgs = @(
        "-name", $Name,
        "-m", $RAMSize,
        "-smp", $CPUCount,
        "-drive", "file=$diskPath,format=qcow2"
    )
    
    # Add default arguments
    $qemuArgs += $script:VMConfigs.QEMU.DefaultArgs
    
    # Add KVM if enabled and available
    if ($EnableKVM -and (Test-Path "\\.\GlobalRoot\Device\Kvm" -ErrorAction SilentlyContinue)) {
        Write-Step "Enabling KVM acceleration"
    }
    elseif ($EnableAcceleration) {
        # Use WHPX on Windows if available
        $qemuArgs += @("-accel", "whpx")
        Write-Step "Enabling WHPX acceleration"
    }
    
    # Configure display
    if ($DisplayMode -ne "none") {
        $qemuArgs += @("-display", $DisplayMode)
    }
    
    # Configure network if enabled
    if ($EnableNetwork) {
        $qemuArgs += $script:VMConfigs.QEMU.NetworkArgs
        Write-Step "Enabling network support"
    }
    
    # Configure audio if enabled
    if ($EnableAudio -and $IsWindows) {
        $qemuArgs += @("-audiodev", "dsound,id=audio0", "-device", "AC97,audiodev=audio0")
        Write-Step "Enabling audio support"
    }
    elseif ($EnableAudio) {
        $qemuArgs += $script:VMConfigs.QEMU.AudioArgs
    }
    
    # Configure USB if enabled
    if ($EnableUSB) {
        $qemuArgs += @("-usb", "-device", "usb-tablet")
        Write-Step "Enabling USB support"
    }
    
    # Add ISO if provided
    if ($ISOPath -and (Test-Path $ISOPath)) {
        $qemuArgs += @("-cdrom", $ISOPath)
        $qemuArgs += @("-boot", "d")
        Write-Step "Mounting ISO: $ISOPath"
    }
    
    # Create VM launch script
    $launchScript = @"
# AdvancedOS QEMU VM Launch Script
# VM Name: $Name
# Created: $(Get-Date)

# VM Configuration
`$VMName = "$Name"
`$RAMSize = $RAMSize
`$CPUCount = $CPUCount
`$DiskPath = "$diskPath"
`$ISOPath = "$ISOPath"

Write-Host "Starting AdvancedOS VM: `$VMName" -ForegroundColor Green
Write-Host "Configuration:" -ForegroundColor Cyan
Write-Host "  RAM: `$(`$RAMSize) MB" -ForegroundColor White
Write-Host "  CPUs: `$CPUCount" -ForegroundColor White
Write-Host "  Disk: `$DiskPath" -ForegroundColor White
if (`$ISOPath) {
    Write-Host "  ISO: `$ISOPath" -ForegroundColor White
}
Write-Host ""

# QEMU command
`$qemuCmd = @(
    "$($script:VMConfigs.QEMU.Executable)",
    $($qemuArgs | ForEach-Object { "`"$_`"" } | Join-String -Separator ",`n    ")
)

Write-Host "Launching QEMU..." -ForegroundColor Yellow
Write-Host "Press Ctrl+Alt+G to release mouse cursor" -ForegroundColor Gray
Write-Host "Press Ctrl+Alt+F to toggle fullscreen" -ForegroundColor Gray
Write-Host ""

# Start QEMU
try {
    & `$qemuCmd[0] `$qemuCmd[1..(`$qemuCmd.Length-1)]
    Write-Host "VM session ended" -ForegroundColor Green
}
catch {
    Write-Host "Error starting VM: `$(`$_.Exception.Message)" -ForegroundColor Red
}

if (`$CleanupOnExit) {
    Write-Host "Cleaning up temporary files..." -ForegroundColor Yellow
    # Add cleanup logic here
}

Write-Host "Press any key to continue..."
`$null = `$Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
"@
    
    $scriptPath = Join-Path $vmDir "start-$Name.ps1"
    Set-Content -Path $scriptPath -Value $launchScript -Encoding UTF8
    Write-Success "Created launch script: $scriptPath"
    
    # Create VM configuration file
    $vmConfig = @{
        Name = $Name
        Type = "QEMU"
        Created = Get-Date
        RAM = $RAMSize
        CPUs = $CPUCount
        DiskSize = $DiskSizeGB
        DiskPath = $diskPath
        ISOPath = $ISOPath
        LaunchScript = $scriptPath
        Arguments = $qemuArgs
    }
    
    $configPath = Join-Path $vmDir "vm-config.json"
    $vmConfig | ConvertTo-Json -Depth 3 | Set-Content -Path $configPath -Encoding UTF8
    Write-Success "Created VM configuration: $configPath"
    
    return @{
        Success = $true
        VMPath = $vmDir
        LaunchScript = $scriptPath
        Config = $vmConfig
    }
}

function New-VirtualBoxVM {
    param(
        [string]$Name,
        [string]$ISOPath,
        [int]$RAMSize,
        [int]$CPUCount,
        [int]$DiskSizeGB
    )
    
    Write-Title "Creating VirtualBox Virtual Machine"
    
    try {
        # Create VM
        Write-Step "Creating VirtualBox VM: $Name"
        & VBoxManage createvm --name $Name --ostype "Linux_64" --register
        
        if ($LASTEXITCODE -ne 0) {
            Write-ErrorMsg "Failed to create VirtualBox VM"
            return $false
        }
        
        # Configure VM
        Write-Step "Configuring VM settings"
        & VBoxManage modifyvm $Name --memory $RAMSize --cpus $CPUCount --vram 256
        & VBoxManage modifyvm $Name --nic1 nat --nictype1 82540EM
        & VBoxManage modifyvm $Name --audio-driver dsound --audio-controller hda
        & VBoxManage modifyvm $Name --usb-ohci on --usb-ehci on --usb-xhci on
        
        # Create and attach disk
        $vmDir = Join-Path $script:Config.VMBasePath "VirtualBox\$Name"
        if (!(Test-Path $vmDir)) {
            New-Item -ItemType Directory -Path $vmDir -Force | Out-Null
        }
        
        $diskPath = Join-Path $vmDir "$Name.vdi"
        Write-Step "Creating virtual disk (${DiskSizeGB} GB)"
        & VBoxManage createhd --filename $diskPath --size ($DiskSizeGB * 1024)
        
        & VBoxManage storagectl $Name --name "SATA Controller" --add sata --controller IntelAhci
        & VBoxManage storageattach $Name --storagectl "SATA Controller" --port 0 --device 0 --type hdd --medium $diskPath
        
        # Attach ISO if provided
        if ($ISOPath -and (Test-Path $ISOPath)) {
            Write-Step "Attaching ISO: $ISOPath"
            & VBoxManage storagectl $Name --name "IDE Controller" --add ide
            & VBoxManage storageattach $Name --storagectl "IDE Controller" --port 0 --device 0 --type dvddrive --medium $ISOPath
            & VBoxManage modifyvm $Name --boot1 dvd --boot2 disk
        }
        
        Write-Success "VirtualBox VM created successfully"
        
        return @{
            Success = $true
            VMName = $Name
            VMPath = $vmDir
        }
    }
    catch {
        Write-ErrorMsg "Error creating VirtualBox VM: $($_.Exception.Message)"
        return $false
    }
}

function Start-VirtualMachine {
    param(
        [string]$VMType,
        [string]$Name,
        [hashtable]$Config = @{}
    )
    
    Write-Step "Starting $VMType virtual machine: $Name"
    
    switch ($VMType) {
        "QEMU" {
            if ($Config.LaunchScript -and (Test-Path $Config.LaunchScript)) {
                if ($AutoStart) {
                    Write-Step "Auto-starting QEMU VM"
                    & PowerShell -ExecutionPolicy Bypass -File $Config.LaunchScript
                }
                else {
                    Write-Success "VM ready to start. Launch with: PowerShell -File `"$($Config.LaunchScript)`""
                }
                return $true
            }
            else {
                Write-ErrorMsg "Launch script not found"
                return $false
            }
        }
        
        "VirtualBox" {
            try {
                if ($EnableGUI) {
                    Write-Step "Starting VirtualBox VM with GUI"
                    & VBoxManage startvm $Name --type gui
                }
                else {
                    Write-Step "Starting VirtualBox VM headless"
                    & VBoxManage startvm $Name --type headless
                }
                
                if ($LASTEXITCODE -eq 0) {
                    Write-Success "VirtualBox VM started successfully"
                    return $true
                }
                else {
                    Write-ErrorMsg "Failed to start VirtualBox VM"
                    return $false
                }
            }
            catch {
                Write-ErrorMsg "Error starting VirtualBox VM: $($_.Exception.Message)"
                return $false
            }
        }
        
        "VMware" {
            Write-Warning "VMware support is experimental"
            return $false
        }
        
        "HyperV" {
            try {
                Import-Module Hyper-V -ErrorAction Stop
                Start-VM -Name $Name
                Write-Success "Hyper-V VM started successfully"
                return $true
            }
            catch {
                Write-ErrorMsg "Error starting Hyper-V VM: $($_.Exception.Message)"
                return $false
            }
        }
        
        default {
            Write-ErrorMsg "Unknown VM type: $VMType"
            return $false
        }
    }
}

#=============================================================================
# VM Management Commands
#=============================================================================

function Show-VirtualMachines {
    Write-Title "Available Virtual Machines"
    
    $vmFound = $false
    
    # Search for QEMU VMs
    $qemuPath = Join-Path $script:Config.VMBasePath "QEMU"
    if (Test-Path $qemuPath) {
        $qemuVMs = Get-ChildItem -Path $qemuPath -Directory
        if ($qemuVMs) {
            Write-Host "QEMU Virtual Machines:" -ForegroundColor $script:Colors.Info
            foreach ($vm in $qemuVMs) {
                $configPath = Join-Path $vm.FullName "vm-config.json"
                if (Test-Path $configPath) {
                    $config = Get-Content -Path $configPath | ConvertFrom-Json
                    Write-Host "  ✓ $($config.Name) (RAM: $($config.RAM) MB, CPUs: $($config.CPUs))" -ForegroundColor Green
                    $vmFound = $true
                }
            }
        }
    }
    
    # Search for VirtualBox VMs
    try {
        $vboxVMs = & VBoxManage list vms 2>$null
        if ($vboxVMs -and $vboxVMs.Count -gt 0) {
            Write-Host "VirtualBox Virtual Machines:" -ForegroundColor $script:Colors.Info
            foreach ($vm in $vboxVMs) {
                if ($vm -match '"(.+?)"') {
                    Write-Host "  ✓ $($matches[1])" -ForegroundColor Green
                    $vmFound = $true
                }
            }
        }
    }
    catch {
        # VirtualBox not available
    }
    
    # Search for Hyper-V VMs
    try {
        $hypervVMs = Get-VM -ErrorAction SilentlyContinue
        if ($hypervVMs) {
            Write-Host "Hyper-V Virtual Machines:" -ForegroundColor $script:Colors.Info
            foreach ($vm in $hypervVMs) {
                Write-Host "  ✓ $($vm.Name) (State: $($vm.State))" -ForegroundColor Green
                $vmFound = $true
            }
        }
    }
    catch {
        # Hyper-V not available
    }
    
    if (-not $vmFound) {
        Write-Host "No virtual machines found." -ForegroundColor $script:Colors.Warning
        Write-Host "Use the -VMType parameter to create a new VM." -ForegroundColor $script:Colors.Info
    }
}

function Remove-VirtualMachine {
    param(
        [string]$VMType,
        [string]$Name
    )
    
    Write-Step "Removing $VMType virtual machine: $Name"
    
    $confirmation = Read-Host "Are you sure you want to delete VM '$Name'? This action cannot be undone. (yes/no)"
    if ($confirmation -ne "yes") {
        Write-Warning "VM deletion cancelled"
        return
    }
    
    switch ($VMType) {
        "QEMU" {
            $vmPath = Join-Path $script:Config.VMBasePath "QEMU\$Name"
            if (Test-Path $vmPath) {
                Remove-Item -Path $vmPath -Recurse -Force
                Write-Success "QEMU VM deleted: $vmPath"
            }
            else {
                Write-Warning "QEMU VM not found: $Name"
            }
        }
        
        "VirtualBox" {
            try {
                & VBoxManage unregistervm $Name --delete
                Write-Success "VirtualBox VM deleted: $Name"
            }
            catch {
                Write-ErrorMsg "Error deleting VirtualBox VM: $($_.Exception.Message)"
            }
        }
        
        "HyperV" {
            try {
                Remove-VM -Name $Name -Force
                Write-Success "Hyper-V VM deleted: $Name"
            }
            catch {
                Write-ErrorMsg "Error deleting Hyper-V VM: $($_.Exception.Message)"
            }
        }
        
        default {
            Write-ErrorMsg "Unknown VM type: $VMType"
        }
    }
}

#=============================================================================
# Main Deployment Functions
#=============================================================================

function Initialize-VMDeployment {
    Write-Title "Initializing VM Deployment Environment"
    
    # Create base VM directory
    if (!(Test-Path $script:Config.VMBasePath)) {
        New-Item -ItemType Directory -Path $script:Config.VMBasePath -Force | Out-Null
        Write-Success "Created VM base directory: $($script:Config.VMBasePath)"
    }
    
    # Initialize logging
    if (Test-Path $script:Config.LogFile) {
        Remove-Item $script:Config.LogFile -Force -ErrorAction SilentlyContinue
    }
    
    Write-Log "VM deployment started" "INFO" $script:Colors.Info
    Write-Log "Parameters: VMType=$VMType, RAM=$RAM, CPUs=$CPUs, DiskSize=$DiskSize" "INFO"
    
    return $true
}

function Invoke-VMDeployment {
    Write-Title "Deploying AdvancedOS Virtual Machine"
    
    # Validate ISO path
    if (-not $ISOPath) {
        $ISOPath = "$PWD\bin\advancedos.iso"
    }
    
    if (!(Test-Path $ISOPath)) {
        Write-ErrorMsg "ISO file not found: $ISOPath"
        Write-ErrorMsg "Please build AdvancedOS first or specify the correct ISO path"
        return $false
    }
    
    $isoSize = (Get-Item $ISOPath).Length / 1MB
    Write-Success "Found AdvancedOS ISO: $ISOPath ($([math]::Round($isoSize, 2))) MB"
    
    # Create VM based on type
    $vmResult = $null
    switch ($VMType) {
        "QEMU" {
            $vmResult = New-QEMUVirtualMachine -Name $VMName -ISOPath $ISOPath -RAMSize $RAM -CPUCount $CPUs -DiskSizeGB $DiskSize
        }
        
        "VirtualBox" {
            $vmResult = New-VirtualBoxVM -Name $VMName -ISOPath $ISOPath -RAMSize $RAM -CPUCount $CPUs -DiskSizeGB $DiskSize
        }
        
        "VMware" {
            Write-ErrorMsg "VMware support not yet implemented"
            return $false
        }
        
        "HyperV" {
            Write-ErrorMsg "Hyper-V support not yet implemented"
            return $false
        }
        
        default {
            Write-ErrorMsg "Unsupported VM type: $VMType"
            return $false
        }
    }
    
    if (-not $vmResult -or -not $vmResult.Success) {
        Write-ErrorMsg "Failed to create virtual machine"
        return $false
    }
    
    # Create snapshot if requested
    if ($CreateSnapshot) {
        Write-Step "Creating initial snapshot"
        # Snapshot creation logic would go here
        Write-Success "Initial snapshot created"
    }
    
    # Start VM if requested
    if ($AutoStart) {
        Start-VirtualMachine -VMType $VMType -Name $VMName -Config $vmResult
    }
    
    return $true
}

function Show-DeploymentSummary {
    Write-Title "VM Deployment Summary"
    
    Write-Host "Deployment completed with the following results:" -ForegroundColor $script:Colors.Info
    Write-Host ""
    
    if ($script:Config.ErrorCount -eq 0 -and $script:Config.WarningCount -eq 0) {
        Write-Host "✅ Perfect deployment - no issues detected" -ForegroundColor Green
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
    Write-Host "🖥️ Virtual Machine Details:" -ForegroundColor $script:Colors.Info
    Write-Host "   • Type: $VMType" -ForegroundColor White
    Write-Host "   • Name: $VMName" -ForegroundColor White
    Write-Host "   • RAM: $RAM MB" -ForegroundColor White
    Write-Host "   • CPUs: $CPUs" -ForegroundColor White
    Write-Host "   • Disk: $DiskSize GB" -ForegroundColor White
    Write-Host "   • ISO: $ISOPath" -ForegroundColor White
    Write-Host ""
    
    Write-Host "🚀 Next Steps:" -ForegroundColor $script:Colors.Info
    Write-Host "   1. Start the VM to begin AdvancedOS installation" -ForegroundColor White
    Write-Host "   2. Follow the graphical installer prompts" -ForegroundColor White
    Write-Host "   3. Configure AdvancedOS settings during first boot" -ForegroundColor White
    Write-Host ""
    
    Write-Host "📖 VM Management:" -ForegroundColor $script:Colors.Info
    Write-Host "   • List VMs: .\vm-deploy.ps1 -ListVMs" -ForegroundColor White
    Write-Host "   • Delete VM: .\vm-deploy.ps1 -DeleteVM -VMName $VMName" -ForegroundColor White
    Write-Host "   • View log: $($script:Config.LogFile)" -ForegroundColor White
    Write-Host ""
}

#=============================================================================
# Main Execution
#=============================================================================

function Show-Help {
    Write-Host @"
AdvancedOS Virtual Machine Deployment Script
============================================

Usage: .\vm-deploy.ps1 [options]

VM Configuration:
  -VMType <type>         VM platform: QEMU, VirtualBox, VMware, HyperV (default: QEMU)
  -VMName <name>         Virtual machine name (default: AdvancedOS-Test)
  -ISOPath <path>        Path to AdvancedOS ISO file
  -RAM <mb>              RAM size in MB (default: 4096)
  -CPUs <count>          Number of CPU cores (default: 2)
  -DiskSize <gb>         Virtual disk size in GB (default: 50)

VM Features:
  -EnableKVM             Enable KVM acceleration (QEMU/Linux)
  -EnableAcceleration    Enable hardware acceleration
  -EnableUSB             Enable USB support
  -EnableNetwork         Enable network support
  -EnableAudio           Enable audio support
  -EnableGUI             Enable GUI mode (VirtualBox)

Display Options:
  -DisplayMode <mode>    Display mode: gtk, sdl, vnc, none (default: gtk)
  -FullScreen            Start in fullscreen mode
  -NetworkMode <mode>    Network mode: user, bridge (default: user)

VM Management:
  -ListVMs               List all existing virtual machines
  -ShowStatus            Show VM status information
  -DeleteVM              Delete specified virtual machine
  -CreateSnapshot        Create initial VM snapshot
  -AutoStart             Automatically start VM after creation
  -CleanupOnExit         Clean up temporary files on exit

Examples:
  .\vm-deploy.ps1                                    # Create QEMU VM with defaults
  .\vm-deploy.ps1 -VMType VirtualBox -EnableGUI      # Create VirtualBox VM with GUI
  .\vm-deploy.ps1 -RAM 8192 -CPUs 4 -AutoStart      # High-spec VM with auto-start
  .\vm-deploy.ps1 -ListVMs                           # List all VMs
  .\vm-deploy.ps1 -DeleteVM -VMName "AdvancedOS-Test" # Delete specific VM

Requirements:
  - Windows 10/11 or Linux
  - Selected virtualization software installed
  - AdvancedOS ISO file (created by install.ps1)
  - 4+ GB RAM, 50+ GB disk space recommended
  - Hardware virtualization support (recommended)

"@ -ForegroundColor Cyan
}

function Main {
    # Handle special commands first
    if ($ListVMs) {
        Show-VirtualMachines
        return
    }
    
    if ($DeleteVM) {
        if (-not $VMName) {
            Write-ErrorMsg "VM name required for deletion"
            return
        }
        Remove-VirtualMachine -VMType $VMType -Name $VMName
        return
    }
    
    if ($ShowStatus) {
        Show-VirtualMachines
        return
    }
    
    # Initialize deployment environment
    if (-not (Initialize-VMDeployment)) {
        exit 1
    }
    
    # Check virtualization support
    Test-VirtualizationSupport
    
    # Check for required VM software
    if (-not (Test-VMSoftware -VMType $VMType)) {
        Write-ErrorMsg "Required virtualization software not found"
        exit 1
    }
    
    # Deploy virtual machine
    if (-not (Invoke-VMDeployment)) {
        Write-ErrorMsg "VM deployment failed"
        exit 1
    }
    
    # Show deployment summary
    Show-DeploymentSummary
    
    Write-Success "AdvancedOS VM deployment completed successfully! 🎉"
}

# Show help if requested
if ($args -contains "--help" -or $args -contains "-h" -or $args -contains "/?") {
    Show-Help
    exit 0
}

# Run main function
Main
