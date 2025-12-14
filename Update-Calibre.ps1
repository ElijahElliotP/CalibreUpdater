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
        
        # Use the original approach but capture output properly
        $output = & $WingetPath upgrade --id calibre.calibre --silent --accept-package-agreements --accept-source-agreements 2>&1
        $exitCode = $LASTEXITCODE
        
        # Write winget output to log
        if ($output) {
            $output | ForEach-Object { $_.ToString() } | Out-File -FilePath $LogPath -Append -Encoding UTF8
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
    Get-Content $logFile -Tail 5 | ForEach-Object { 
        Write-Host "  $_" -ForegroundColor Gray 
    }
} else {
    Write-Host " Log file not found." -ForegroundColor Gray
}