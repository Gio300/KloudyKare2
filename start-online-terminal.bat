@echo off
REM Start SSH Terminal Online via DNS
REM This runs locally and uses your existing PuTTY connection

echo 🚀 Starting SSH Terminal for Online Access...

REM Start the local SSH terminal server
echo 1. Starting local SSH terminal server...
cd agent-ui
start "SSH Terminal Server" cmd /k "node integrated-server.js"

REM Wait a moment for server to start
timeout /t 3 /nobreak > nul

echo 2. SSH Terminal server started on http://localhost:8717
echo.
echo 📋 Next steps to make it online:
echo.
echo 1. In PuTTY, go to Connection > SSH > Tunnels
echo 2. Add a new forwarded port:
echo    - Source port: 8717
echo    - Destination: localhost:8717
echo    - Check "Local" and "Auto"
echo 3. Click "Add" then "Apply"
echo.
echo 4. Point your DNS A record for ssh.kloudykare.com to your server IP
echo 5. Configure server firewall to allow port 8717
echo.
echo 🌐 Your SSH Terminal will then be available at:
echo    http://ssh.kloudykare.com:8717
echo.
echo 💡 Alternative: Use a reverse proxy on your server to forward port 8717
echo.

pause
