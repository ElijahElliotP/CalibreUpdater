# Calibre Update Script - Simplified Version
# This script updates Calibre using winget and logs all activity

# CONFIGURATION
$WingetPath = "$env:LOCALAPPDATA\Microsoft\WindowsApps\winget.exe"
$LogPath = "$env:LOCALAPPDATA\CalibreUpdateLogs\winget_calibre_update.log"
$CalibrePackageId = "calibre.calibre"

# INITIALIZE
$Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$UpdateSuccessful = $false

# DISPLAY HEADER
Write-Host "=== Calibre Update Script ===" -ForegroundColor Cyan
Write-Host "Log file: $LogPath" -ForegroundColor Gray
Write-Host ""

# CHECK PREREQUISITES
if (-not (Test-Path $WingetPath)) {
    $ErrorMessage = "${Timestamp}: ERROR - winget not found at $WingetPath"
    Write-Host $ErrorMessage -ForegroundColor Red
    $ErrorMessage | Out-File -FilePath $LogPath -Append -Encoding UTF8
    exit 1
}

# Ensure log directory exists
$LogDirectory = Split-Path $LogPath -Parent
if (-not (Test-Path $LogDirectory)) {
    New-Item -ItemType Directory -Path $LogDirectory -Force | Out-Null
    $LogMessage = "${Timestamp}: Created log directory: $LogDirectory"
    Write-Host $LogMessage -ForegroundColor White
    $LogMessage | Out-File -FilePath $LogPath -Append -Encoding UTF8
}

# START UPDATE PROCESS
$StartMessage = "${Timestamp}: Starting Calibre update check..."
Write-Host $StartMessage -ForegroundColor White
$StartMessage | Out-File -FilePath $LogPath -Append -Encoding UTF8

# Run winget upgrade command
try {
    $WingetOutput = & $WingetPath upgrade --id $CalibrePackageId --silent --accept-package-agreements --accept-source-agreements 2>&1
    $ExitCode = $LASTEXITCODE
}
catch {
    $ErrorMessage = "${Timestamp}: ERROR - Exception occurred: $($_.Exception.Message)"
    Write-Host $ErrorMessage -ForegroundColor Red
    $ErrorMessage | Out-File -FilePath $LogPath -Append -Encoding UTF8
    exit 1
}

# PROCESS AND LOG WINGET OUTPUT
if ($WingetOutput) {
    foreach ($Line in $WingetOutput) {
        $LineText = $Line.ToString()
        
        # Skip empty lines
        if ([string]::IsNullOrWhiteSpace($LineText)) {
            continue
        }
        
        # Skip progress bars (contains block characters)
        if ($LineText -match "[\u2588\u2593\u2592\u2591\u25D0\u25D3\u25D1\u25D2\u25AC]") {
            continue
        }
        
        # Skip spinner characters
        if ($LineText -match '^\s*[\-\\/\|]+\s*$') {
            continue
        }
        
        # Skip percentage-only lines
        if ($LineText -match '^\s*\d+%\s*$') {
            continue
        }
        
        # Skip download progress indicators
        if ($LineText -match '\d+\s*(KB|MB)\s*/\s*\d+\.?\d*\s*(KB|MB)') {
            continue
        }
        
        # Skip box-drawing characters
        if ($LineText -match '^[\s\u2500-\u257F]+$') {
            continue
        }
        
        # Write valid lines to log
        $LineText | Out-File -FilePath $LogPath -Append -Encoding UTF8
    }
}

# INTERPRET EXIT CODE AND LOG RESULT
if ($ExitCode -eq 0) {
    $ResultMessage = "${Timestamp}: Calibre update completed successfully."
    Write-Host $ResultMessage -ForegroundColor White
    $ResultMessage | Out-File -FilePath $LogPath -Append -Encoding UTF8
    $UpdateSuccessful = $true
}
elseif ($ExitCode -eq -1978335189) {
    $ResultMessage = "${Timestamp}: No updates available for Calibre (already up to date)."
    Write-Host $ResultMessage -ForegroundColor White
    $ResultMessage | Out-File -FilePath $LogPath -Append -Encoding UTF8
    $UpdateSuccessful = $true
}
elseif ($ExitCode -eq -1978335212) {
    $ResultMessage = "${Timestamp}: WARNING - Calibre package not found or not installed via winget."
    Write-Host $ResultMessage -ForegroundColor Yellow
    $ResultMessage | Out-File -FilePath $LogPath -Append -Encoding UTF8
    $UpdateSuccessful = $false
}
elseif ($null -eq $ExitCode) {
    $ResultMessage = "${Timestamp}: WARNING - Unable to determine exit code."
    Write-Host $ResultMessage -ForegroundColor Yellow
    $ResultMessage | Out-File -FilePath $LogPath -Append -Encoding UTF8
    $UpdateSuccessful = $false
}
else {
    $ResultMessage = "${Timestamp}: WARNING - Update completed with exit code: $ExitCode. Check log for details."
    Write-Host $ResultMessage -ForegroundColor Yellow
    $ResultMessage | Out-File -FilePath $LogPath -Append -Encoding UTF8
    $UpdateSuccessful = $false
}

# DISPLAY SUMMARY
Write-Host ""

if ($UpdateSuccessful) {
    Write-Host "Update process completed successfully." -ForegroundColor Green
} else {
    Write-Host "Update process completed with issues. Check the log file for details." -ForegroundColor Yellow
}

# DISPLAY RECENT LOG ENTRIES
Write-Host "`nRecent log entries:" -ForegroundColor Cyan

if (Test-Path $LogPath) {
    Get-Content $LogPath -Tail 10 | ForEach-Object { 
        Write-Host "  $_" -ForegroundColor Gray 
    }
} else {
    Write-Host "  Log file not found." -ForegroundColor Gray
}