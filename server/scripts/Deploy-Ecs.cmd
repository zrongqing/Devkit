@echo off
setlocal
powershell.exe -NoProfile -File "%~dp0Deploy-Ecs.ps1"
set "result=%errorlevel%"
if not "%result%"=="0" echo Deployment failed. Check the output above.
pause
exit /b %result%
