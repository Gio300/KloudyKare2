@echo off
REM Start SSH Terminal on Port 80 (requires admin privileges)
REM This will make it accessible at http://kloudykare.com/ssh-terminal.html

echo 🔧 Starting SSH Terminal on Port 80...
echo.
echo ⚠️  This requires administrator privileges to use port 80
echo.

REM Check if running as administrator
net session >nul 2>&1
if %errorLevel% == 0 (
    echo ✅ Running as administrator - can use port 80
) else (
    echo ❌ Not running as administrator
    echo.
    echo Please right-click this file and select "Run as administrator"
    echo.
    pause
    exit /b 1
)

echo.
echo 🚀 Starting SSH Terminal Server...
echo.
echo Once started, your SSH Terminal will be available at:
echo    http://kloudykare.com/ssh-terminal.html
echo    http://localhost/ssh-terminal.html
echo.

cd /d "%~dp0agent-ui"
node integrated-server.js

pause
