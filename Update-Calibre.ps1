function Update-Calibre {
    param(
        [string]$LogPath = "C:\winget_calibre_update.log",
        [string]$WingetPath = "$env:LOCALAPPDATA\Microsoft\WindowsApps\winget.exe"
    )
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    
    # Function to write to both console and log
    function Write-LogEntry {
        param(
            [string]$Message,
            [string]$Type = "Info"
        )
        $logEntry = "${timestamp}: $Message"
        
        # Write to log file first
        $logEntry | Out-File -FilePath $LogPath -Append -Encoding UTF8
        
        # Then write to console
        switch ($Type) {
            "Error" { Write-Host $logEntry -ForegroundColor Red }
            "Warning" { Write-Host $logEntry -ForegroundColor Yellow }
            default { Write-Host $logEntry -ForegroundColor White }
        }
    }
    
    # Function to filter out progress bars and spinner characters
    function Filter-WingetOutput {
        param([string]$Line)
        
        # Skip empty or whitespace-only lines
        if ([string]::IsNullOrWhiteSpace($Line)) {
            return $false
        }
        
        # Skip lines that contain common progress bar Unicode characters (using Unicode codes)
        if ($Line -match "[\u2588\u2593\u2592\u2591\u25D0\u25D3\u25D1\u25D2\u25AC]") {
            return $false
        }
        
        # Skip lines with only spinner characters and whitespace
        if ($Line -match '^\s*[\-\\/\|]+\s*$') {
            return $false
        }
        
        # Skip lines that are just percentages
        if ($Line -match '^\s*\d+%\s*$') {
            return $false
        }
        
        # Skip lines with download progress (KB/MB indicators)
        if ($Line -match '\d+\s*(KB|MB)\s*/\s*\d+\.?\d*\s*(KB|MB)') {
            return $false
        }
        
        # Skip lines that only contain special box-drawing characters
        if ($Line -match '^[\s\u2500-\u257F]+$') {
            return $false
        }
        
        return $true
    }
    
    try {
        # Check if winget exists
        if (-not (Test-Path $WingetPath)) {
            Write-LogEntry "winget not found at $WingetPath" "Error"
            return $false
        }
        
        # Ensure log directory exists
        $logDir = Split-Path $LogPath -Parent
        if (-not (Test-Path $logDir)) {
            New-Item -ItemType Directory -Path $logDir -Force | Out-Null
            Write-LogEntry "Created log directory: $logDir"
        }
        
        Write-LogEntry "Starting Calibre update check..."
        
        # Capture output and filter it
        $output = & $WingetPath upgrade --id calibre.calibre --silent --accept-package-agreements --accept-source-agreements 2>&1
        $exitCode = $LASTEXITCODE
        
        # Filter and write winget output to log
        if ($output) {
            $filteredOutput = $output | ForEach-Object { 
                $line = $_.ToString()
                if (Filter-WingetOutput -Line $line) {
                    $line
                }
            }
            
            if ($filteredOutput) {
                $filteredOutput | Out-File -FilePath $LogPath -Append -Encoding UTF8
            }
        }
        
        # Handle different exit codes
        switch ($exitCode) {
            0 { 
                Write-LogEntry "Calibre update completed successfully."
                return $true
            }
            -1978335189 { 
                Write-LogEntry "No updates available for Calibre (already up to date)."
                return $true
            }
            -1978335212 { 
                Write-LogEntry "Calibre package not found or not installed via winget." "Warning"
                return $false
            }
            $null {
                Write-LogEntry "Unable to determine exit code." "Warning"
                return $false
            }
            default { 
                Write-LogEntry "Update completed with exit code: $exitCode. Check log for details." "Warning"
                return $false
            }
        }
        
    } catch {
        Write-LogEntry "An error occurred during the Calibre update check: $($_.Exception.Message)" "Error"
        return $false
    }
}

# Main execution
$wingetPath = "$env:LOCALAPPDATA\Microsoft\WindowsApps\winget.exe"
$logFile = "C:\winget_calibre_update.log"

Write-Host "=== Calibre Update Script ===" -ForegroundColor Cyan
Write-Host "Log file: $logFile" -ForegroundColor Gray
Write-Host "" # Empty line

$result = Update-Calibre -LogPath $logFile -WingetPath $wingetPath

Write-Host "" # Empty line

if ($result) {
    Write-Host "Update process completed successfully." -ForegroundColor Green
} else {
    Write-Host "Update process completed with issues. Check the log file for details." -ForegroundColor Yellow
}

# Optional: Display recent log entries
Write-Host "`nRecent log entries:" -ForegroundColor Cyan
if (Test-Path $logFile) {
    Get-Content $logFile -Tail 10 | ForEach-Object { 
        Write-Host "  $_" -ForegroundColor Gray 
    }
} else {
    Write-Host " Log file not found." -ForegroundColor Gray
}