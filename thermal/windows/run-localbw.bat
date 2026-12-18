@echo off
setlocal enabledelayedexpansion
rem Runs clamchowder GpuMemLatency "localbw" in a loop. Ctrl+C to stop.
rem Watch the GPU hotspot in HWiNFO and stop if it passes 105 C.
cd /d "%~dp0"
set N=%1
if "%N%"=="" set N=15
for /L %%i in (1,1,%N%) do (
  echo ===== run %%i of %N% - !time! =====
  echo ===== run %%i of %N% - !time! ===== >> localbw-log.txt
  GpuMemLatency_w64.exe -platform 0 -device 0 -test localbw >> localbw-log.txt 2>&1
)
echo Done. Results in localbw-log.txt
pause
