@echo off
set "BUSID=3-1"

:: Self-elevate to Administrator if not already elevated
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting Administrator privileges...
    powershell -NoProfile -Command "Start-Process cmd -ArgumentList '/k \"\"%~f0\"\"' -Verb RunAs"
    exit /b
)

echo Binding and watching usbipd bus %BUSID% for pico2-ice...
echo Close this window or press Ctrl+C to detach and reset.
echo.

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$bus='%BUSID%'; " ^
  "$line = usbipd list | Select-String \"^\s*$bus\s\"; " ^
  "if (-not $line) { Write-Host \"Bus $bus not found.\" -ForegroundColor Yellow; exit 1 }; " ^
  "if ($line -match 'Not shared') { usbipd bind --busid $bus | Out-Null }; " ^
  "try { " ^
  "  while ($true) { " ^
  "    $st = usbipd list | Select-String \"^\s*$bus\s\"; " ^
  "    if ($st -and ($st -notmatch 'Attached')) { " ^
  "      usbipd attach --wsl --busid $bus 2>$null | Out-Null; " ^
  "      Write-Host \"[$(Get-Date -Format 'HH:mm:ss')] Attached $bus to WSL2\" -ForegroundColor DarkGray " ^
  "    } " ^
  "    Start-Sleep -Seconds 2 " ^
  "  } " ^
  "} finally { " ^
  "  Write-Host \"`nDetaching $bus...\" -ForegroundColor Cyan; " ^
  "  usbipd detach --busid $bus 2>$null | Out-Null; " ^
  "  Write-Host 'Reset complete.' -ForegroundColor Green " ^
  "}"
