@echo off
REM Simple DNS-based deployment for kloudykare.com
REM Just point DNS to your server and run this locally

echo 🚀 Simple DNS Deployment for SSH Terminal...

REM Configuration
set SERVER=kloudykare.com
set USER=Johnny
set PASSWORD=Waken19142025
set LOCAL_PORT=8717
set REMOTE_PORT=8717

echo 1. Testing connection to kloudykare.com...
sshpass -p "%PASSWORD%" ssh -o ConnectTimeout=10 -o StrictHostKeyChecking=no "%USER%@%SERVER%" "echo Connection successful"
if %errorlevel% neq 0 (
    echo ❌ Connection failed
    exit /b 1
)
echo ✅ Connection successful

echo 2. Setting up port forwarding...
echo This will forward your local port %LOCAL_PORT% to kloudykare.com:%REMOTE_PORT%
echo.
echo To complete the setup:
echo 1. Point your DNS A record for ssh.kloudykare.com to your server IP
echo 2. Configure your server firewall to allow port %REMOTE_PORT%
echo 3. Run this command to start port forwarding:
echo    sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no -L %REMOTE_PORT%:localhost:%LOCAL_PORT% -N "%USER%@%SERVER%"
echo.
echo 4. Start your local SSH terminal server:
echo    cd agent-ui
echo    node integrated-server.js
echo.
echo 5. Access at: http://ssh.kloudykare.com:%REMOTE_PORT%
echo.

pause
