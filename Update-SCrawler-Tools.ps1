# SCrawler Tools Update Script
# This script automatically finds SCrawler installations and updates yt-dlp and gallery-dl
# 
# Features:
#   • Auto-detects SCrawler installations regardless of directory name
#   • Interactive menu to choose between yt-dlp and gallery-dl updates
#   • Searches common locations (Downloads, Desktop, Program Files, etc.)
#   • Identifies SCrawler by presence of SCrawler.exe and Environment folder
#   • Safe updates with automatic backups
# 
# Usage:
#   .\Update-SCrawler-Tools.ps1                    # Interactive menu to choose tool
#   .\Update-SCrawler-Tools.ps1 -Tool "yt-dlp"     # Update yt-dlp directly
#   .\Update-SCrawler-Tools.ps1 -Tool "gallery-dl" # Update gallery-dl directly
#   .\Update-SCrawler-Tools.ps1 -Force             # Force update without prompting
#   .\Update-SCrawler-Tools.ps1 -Quiet             # Run quietly (minimal output)
#   .\Update-SCrawler-Tools.ps1 -EnvironmentPath "C:\Custom\Path"  # Specify custom path

param(
    [string]$EnvironmentPath = "",
    [string]$Tool = "",
    [switch]$Force,
    [switch]$Quiet
)

# Tool configuration
$Tools = @{
    "yt-dlp" = @{
        "Name" = "yt-dlp"
        "Executable" = "yt-dlp.exe"
        "ApiUrl" = "https://api.github.com/repos/yt-dlp/yt-dlp/releases/latest"
        "DownloadUrl" = "https://github.com/yt-dlp/yt-dlp/releases/download/{version}/yt-dlp.exe"
        "ChecksumUrl" = "https://github.com/yt-dlp/yt-dlp/releases/download/{version}/SHA2-256SUMS"
    }
    "gallery-dl" = @{
        "Name" = "gallery-dl"
        "Executable" = "gallery-dl.exe"
        # gallery-dl moved to Codeberg; its GitHub releases no longer include the .exe
        "ApiUrl" = "https://codeberg.org/api/v1/repos/mikf/gallery-dl/releases/latest"
        "DownloadUrl" = "https://codeberg.org/mikf/gallery-dl/releases/download/{version}/gallery-dl.exe"
        "ChecksumUrl" = "https://codeberg.org/mikf/gallery-dl/releases/download/{version}/SHA256SUMS"
    }
}

# Auto-detect SCrawler Environment folder if not specified
if (-not $EnvironmentPath) {
    $scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
    $EnvironmentPath = Join-Path $scriptDir "Environment"
    
    # If Environment folder not found in script directory, search for SCrawler installations
    if (-not (Test-Path $EnvironmentPath)) {
        $searchPaths = @(
            $env:USERPROFILE
            $env:USERPROFILE + "\Downloads"
            $env:USERPROFILE + "\Desktop"
            $env:USERPROFILE + "\Documents"
            $env:PROGRAMFILES
            ${env:ProgramFiles(x86)}
            "C:\"
            "D:\"
            "E:\"
            "F:\"
        )
        
        foreach ($searchPath in $searchPaths) {
            if (Test-Path $searchPath) {
                # Look for any directory that contains SCrawler.exe and Environment folder with tools
                try {
                    $scrawlerDirs = Get-ChildItem -Path $searchPath -Directory -Recurse -Depth 2 -ErrorAction SilentlyContinue | 
                        Where-Object { 
                            (Test-Path (Join-Path $_.FullName "SCrawler.exe")) -and 
                            (Test-Path (Join-Path $_.FullName "Environment")) -and
                            ((Test-Path (Join-Path $_.FullName "Environment\yt-dlp.exe")) -or 
                             (Test-Path (Join-Path $_.FullName "Environment\gallery-dl.exe")))
                        }
                    
                    if ($scrawlerDirs) {
                        $EnvironmentPath = Join-Path $scrawlerDirs[0].FullName "Environment"
                        break
                    }
                }
                catch {
                    # Ignore access denied errors and continue searching
                    continue
                }
            }
        }
    }
}

# Check if script is being run with restricted execution policy
if ($ExecutionContext.SessionState.LanguageMode -eq "ConstrainedLanguage") {
    Write-Host "Error: PowerShell execution policy is restricting script execution." -ForegroundColor Red
    Write-Host "Please run this script with one of the following methods:" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Method 1 (Recommended): Right-click the script and select 'Run with PowerShell'" -ForegroundColor Cyan
    Write-Host "Method 2: Open PowerShell as Administrator and run:" -ForegroundColor Cyan
    Write-Host "         Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser" -ForegroundColor White
    Write-Host "Method 3: Run from Command Prompt:" -ForegroundColor Cyan
    Write-Host "         powershell -ExecutionPolicy Bypass -File `"$($MyInvocation.MyCommand.Path)`"" -ForegroundColor White
    Write-Host ""
    Write-Host "Press any key to exit..." -ForegroundColor Gray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}

# Function to write colored output
function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    if (-not $Quiet) {
        Write-Host $Message -ForegroundColor $Color
    }
}

# Function to check whether the window will close as soon as the script ends
# True when File Explorer started this script ("Run with PowerShell" or a shortcut), false in
# an open terminal, a batch file or a scheduled task.
function Test-WindowWillClose {
    if ($Quiet -or $Host.Name -ne "ConsoleHost" -or [Console]::IsInputRedirected) { return $false }
    
    # A terminal opened from the Start menu also belongs to Explorer, but was not started with this script
    $scriptName = Split-Path -Leaf $PSCommandPath
    if ([Environment]::CommandLine.IndexOf($scriptName, [StringComparison]::OrdinalIgnoreCase) -lt 0) { return $false }
    
    try {
        $parentId = (Get-CimInstance Win32_Process -Filter "ProcessId=$PID" -ErrorAction Stop).ParentProcessId
        return (Get-Process -Id $parentId -ErrorAction Stop).ProcessName -eq "explorer"
    }
    catch {
        return $false
    }
}

# Function to end the script, keeping the window open if the result would otherwise be lost
function Exit-Script {
    param([int]$ExitCode)
    
    if (Test-WindowWillClose) {
        Write-Host ""
        $null = Read-Host "Press Enter to close this window"
    }
    exit $ExitCode
}

# Function to show interactive menu
function Show-ToolMenu {
    if ($Quiet) { return "yt-dlp" }  # Default to yt-dlp in quiet mode
    
    Write-ColorOutput ""
    Write-ColorOutput "=== SCrawler Tools Update Script ===" "Cyan"
    Write-ColorOutput ""
    Write-ColorOutput "Which tool would you like to check for updates?" "Yellow"
    Write-ColorOutput ""
    Write-ColorOutput "1. yt-dlp (YouTube Downloader)" "White"
    Write-ColorOutput "2. gallery-dl (Gallery Downloader)" "White"
    Write-ColorOutput "3. Both tools" "White"
    Write-ColorOutput "4. Exit" "White"
    Write-ColorOutput ""
    
    do {
        $choice = Read-Host "Enter your choice (1-4)"
        switch ($choice) {
            "1" { return "yt-dlp" }
            "2" { return "gallery-dl" }
            "3" { return "both" }
            "4" { 
                Write-ColorOutput "Exiting..." "Yellow"
                exit 0 
            }
            default {
                Write-ColorOutput "Invalid choice. Please enter 1, 2, 3, or 4." "Red"
            }
        }
    } while ($true)
}

# Function to get current tool version
function Get-CurrentVersion {
    param(
        [string]$Path,
        [string]$ToolName
    )
    
    $toolConfig = $Tools[$ToolName]
    $toolPath = Join-Path $Path $toolConfig.Executable
    
    try {
        if (-not (Test-Path $toolPath)) {
            Write-ColorOutput "Error: $($toolConfig.Executable) not found in $Path" "Red"
            return $null
        }
        
        # Both tools use --version flag
        $version = & $toolPath --version 2>$null
        if ($LASTEXITCODE -eq 0) {
            return $version.Trim()
        } else {
            Write-ColorOutput "Error: Failed to get current $ToolName version" "Red"
            return $null
        }
    }
    catch {
        Write-ColorOutput "Error: Exception while getting current $ToolName version - $($_.Exception.Message)" "Red"
        return $null
    }
}

# Function to get latest version from the release API
function Get-LatestVersion {
    param([string]$ToolName)
    
    $toolConfig = $Tools[$ToolName]
    
    try {
        $apiUrl = $toolConfig.ApiUrl
        $response = Invoke-RestMethod -Uri $apiUrl -Method Get -ErrorAction Stop
        
        return $response.tag_name
    }
    catch {
        Write-ColorOutput "Error: Failed to fetch latest $ToolName version - $($_.Exception.Message)" "Red"
        return $null
    }
}

# Function to check a download against the SHA-256 checksum published with the release
# Throws if the checksum is missing or different, so an unverified file is never run.
function Confirm-Checksum {
    param(
        [string]$Path,
        [string]$ChecksumUrl,
        [string]$FileName
    )
    
    $checksumPath = "$Path.sha256"
    try {
        Invoke-WebRequest -Uri $ChecksumUrl -OutFile $checksumPath -UseBasicParsing -ErrorAction Stop
        $pattern = "^([0-9a-fA-F]{64})\s+\*?$([regex]::Escape($FileName))\s*$"
        $expected = Get-Content $checksumPath -ErrorAction Stop |
            ForEach-Object { if ($_ -match $pattern) { $Matches[1] } } |
            Select-Object -First 1
    }
    catch {
        throw "Could not get the official checksum, so the download was not installed. $($_.Exception.Message)"
    }
    finally {
        Remove-Item $checksumPath -Force -ErrorAction SilentlyContinue
    }
    
    if (-not $expected) {
        throw "No official checksum was found for $FileName, so the download was not installed."
    }
    
    $actual = (Get-FileHash $Path -Algorithm SHA256 -ErrorAction Stop).Hash
    if ($actual -ne $expected) {
        throw "The download does not match the official checksum, so it was not installed. Expected $expected but got $actual."
    }
}

# Function to put the new executable in place
# Files can stay locked briefly after being run (antivirus scan, process still closing), so
# retry for a while. Copies rather than moves: a failed move can delete the old executable.
function Install-ToolFile {
    param(
        [string]$Source,
        [string]$Destination,
        [string]$Backup
    )

    $maxAttempts = 10
    for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
        try {
            Copy-Item $Source $Destination -Force -ErrorAction Stop
            return
        }
        catch {
            $copyError = $_
            if ($attempt -lt $maxAttempts) { Start-Sleep -Seconds 1 }
        }
    }

    # Could not install: make sure the old version is still there
    if ($Backup -and (Test-Path $Backup)) {
        try { Copy-Item $Backup $Destination -Force -ErrorAction Stop } catch { }  # fails if the old version is in use, i.e. still intact
    }
    throw "$($copyError.Exception.Message) Close SCrawler and any running downloads, then try again."
}

# Function to download and replace tool
function Update-Tool {
    param(
        [string]$EnvironmentPath,
        [string]$LatestVersion,
        [string]$ToolName
    )
    
    $toolConfig = $Tools[$ToolName]
    $toolPath = Join-Path $EnvironmentPath $toolConfig.Executable
    $downloadUrl = $toolConfig.DownloadUrl -replace "\{version\}", $LatestVersion
    $checksumUrl = $toolConfig.ChecksumUrl -replace "\{version\}", $LatestVersion
    $tempPath = Join-Path $env:TEMP "$($ToolName)_new.exe"
    
    try {
        Write-ColorOutput "Downloading $ToolName version $LatestVersion..." "Yellow"
        
        # Download the new version
        Invoke-WebRequest -Uri $downloadUrl -OutFile $tempPath -UseBasicParsing -ErrorAction Stop
        
        # Verify the download
        if (-not (Test-Path $tempPath)) {
            Write-ColorOutput "Error: Download failed" "Red"
            return $false
        }
        
        # Check it is the official file before running it
        Write-ColorOutput "Verifying checksum..." "Yellow"
        Confirm-Checksum -Path $tempPath -ChecksumUrl $checksumUrl -FileName $toolConfig.Executable
        Write-ColorOutput "Checksum OK" "Green"
        
        # Test the new executable
        Write-ColorOutput "Testing new version..." "Yellow"
        $testResult = & $tempPath --version 2>$null
        if ($LASTEXITCODE -ne 0) {
            Write-ColorOutput "Error: Downloaded file is not a valid $ToolName executable" "Red"
            Remove-Item $tempPath -Force
            return $false
        }
        
        # Backup current version with version number
        $currentVersionForBackup = Get-CurrentVersion -Path $EnvironmentPath -ToolName $ToolName
        if ($currentVersionForBackup) {
            # Clean version number for filename (comprehensive cleaning)
            $cleanVersion = $currentVersionForBackup
            # Use character array approach to remove all non-alphanumeric except dots
            $charArray = $cleanVersion.ToCharArray()
            $result = ""
            foreach ($char in $charArray) {
                if ($char -match '[a-zA-Z0-9\.]') {
                    $result += $char
                }
            }
            $cleanVersion = $result -replace '\.', '_'                             # Replace dots with underscores
            $cleanVersion = $cleanVersion -replace '^v', ''                        # Remove 'v' prefix
            
            $backupSuffix = "_backup.$cleanVersion.exe"
            $backupPath = Join-Path $EnvironmentPath ($toolConfig.Executable -replace "\.exe$", $backupSuffix)
            
            
            if (Test-Path $toolPath) {
                Copy-Item $toolPath $backupPath -Force
                Write-ColorOutput "Backup created: $backupPath" "Green"
            }
        }
        
        # Replace the old version
        Install-ToolFile -Source $tempPath -Destination $toolPath -Backup $backupPath
        Remove-Item $tempPath -Force -ErrorAction SilentlyContinue

        Write-ColorOutput "$ToolName successfully updated to version $LatestVersion" "Green"
        return $true
    }
    catch {
        Write-ColorOutput "Error: Failed to update $ToolName - $($_.Exception.Message)" "Red"
        Remove-Item $tempPath -Force -ErrorAction SilentlyContinue
        return $false
    }
}

# Function to update a single tool
function Update-SingleTool {
    param(
        [string]$ToolName,
        [string]$EnvironmentPath
    )
    
    $toolConfig = $Tools[$ToolName]
    Write-ColorOutput ""
    Write-ColorOutput "=== Checking $ToolName ===" "Cyan"
    
    # Get current version
    Write-ColorOutput "Checking current $ToolName version..." "Yellow"
    $currentVersion = Get-CurrentVersion -Path $EnvironmentPath -ToolName $ToolName
    if (-not $currentVersion) {
        Write-ColorOutput "Skipping $ToolName (not found or error)" "Red"
        return $false
    }
    
    Write-ColorOutput "Current version: $currentVersion" "White"
    
    # Get latest version
    Write-ColorOutput "Fetching latest version..." "Yellow"
    $latestVersion = Get-LatestVersion -ToolName $ToolName
    if (-not $latestVersion) {
        Write-ColorOutput "Failed to get latest $ToolName version" "Red"
        return $false
    }
    
    Write-ColorOutput "Latest version: $latestVersion" "White"
    Write-ColorOutput ""
    
    # Compare versions
    # Ignore a leading 'v' (tag is v1.2.3, --version prints 1.2.3)
    if (($currentVersion -replace '^v', '') -eq ($latestVersion -replace '^v', '')) {
        Write-ColorOutput "[OK] $ToolName is already up to date!" "Green"
        return $true
    } else {
        Write-ColorOutput "[UPDATE] A newer version of $ToolName is available!" "Yellow"
        Write-ColorOutput "Current: $currentVersion" "Gray"
        Write-ColorOutput "Latest:  $latestVersion" "Gray"
        Write-ColorOutput ""
        
        if ($Force) {
            Write-ColorOutput "Force update enabled. Proceeding with update..." "Yellow"
            $success = Update-Tool -EnvironmentPath $EnvironmentPath -LatestVersion $latestVersion -ToolName $ToolName
            return $success
        } else {
            Write-ColorOutput "Would you like to update $ToolName to the latest version? (Y/N)" "Yellow"
            $response = Read-Host
            
            if ($response -match '^[Yy]') {
                $success = Update-Tool -EnvironmentPath $EnvironmentPath -LatestVersion $latestVersion -ToolName $ToolName
                return $success
            } else {
                Write-ColorOutput "Update cancelled by user." "Yellow"
                return $false
            }
        }
    }
}

# Main script execution
function Main {
    # Determine which tool(s) to update
    if (-not $Tool) {
        $Tool = Show-ToolMenu
    }
    
    Write-ColorOutput ""
    Write-ColorOutput "Environment Path: $EnvironmentPath" "Gray"
    Write-ColorOutput ""
    
    # Check if Environment folder exists
    if (-not (Test-Path $EnvironmentPath)) {
        Write-ColorOutput "Error: SCrawler installation not found!" "Red"
        Write-ColorOutput ""
        Write-ColorOutput "The script searched for SCrawler in these locations:" "Yellow"
        Write-ColorOutput "  • Script directory: $PSScriptRoot" "Gray"
        Write-ColorOutput "  • User profile and subfolders (Downloads, Desktop, Documents)" "Gray"
        Write-ColorOutput "  • Program Files directories" "Gray"
        Write-ColorOutput "  • Root drives (C:\, D:\, E:\, F:\)" "Gray"
        Write-ColorOutput ""
        Write-ColorOutput "SCrawler is identified by the presence of:" "Yellow"
        Write-ColorOutput "  • SCrawler.exe in the main directory" "Gray"
        Write-ColorOutput "  • Environment folder with downloader tools" "Gray"
        Write-ColorOutput ""
        Write-ColorOutput "To fix this, either:" "Yellow"
        Write-ColorOutput "  1. Move this script to your SCrawler directory, or" "White"
        Write-ColorOutput "  2. Run with: .\Update-SCrawler-Tools.ps1 -EnvironmentPath `"C:\Path\To\SCrawler\Environment`"" "White"
        Exit-Script 1
    }
    
    # Update the selected tool(s)
    $success = $true
    if ($Tool -eq "both") {
        $success = Update-SingleTool -ToolName "yt-dlp" -EnvironmentPath $EnvironmentPath
        $success = (Update-SingleTool -ToolName "gallery-dl" -EnvironmentPath $EnvironmentPath) -and $success
    } else {
        $success = Update-SingleTool -ToolName $Tool -EnvironmentPath $EnvironmentPath
    }
    
    if ($success) {
        Write-ColorOutput ""
        Write-ColorOutput "All requested updates completed!" "Green"
        Exit-Script 0
    } else {
        Write-ColorOutput ""
        Write-ColorOutput "Some updates failed or were cancelled." "Yellow"
        Exit-Script 1
    }
}

# Run the main function
Main
