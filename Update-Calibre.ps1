$wingetPath = "$env:LOCALAPPDATA\Microsoft\WindowsApps\winget.exe"
$logFile = "C:\winget_calibre_update.log" # Adjust the log file path as needed
$timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
try {
    Write-Host "${timestamp}: Checking for Calibre updates..."
    & $wingetPath upgrade --id calibre.calibre --silent --accept-package-agreements --accept-source-agreements >> $logFile 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "${timestamp}: Calibre update check completed."
    } else {
        Write-Warning "${timestamp}: Calibre update check completed with errors (Exit Code: $LASTEXITCODE). Check the log file for details."
    }
} catch {
    Write-Error "${timestamp}: An error occurred during the Calibre update check: $_"
    "${timestamp}: An error occurred during the Calibre update check: $_" >> $logFile 2>&1
}