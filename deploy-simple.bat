@echo off
REM Simple deployment for Kloudy App using Windows SSH

echo 🚀 Deploying Kloudy Healthcare App to kloudykare.com...

REM Configuration
set SERVER=kloudykare.com
set USER=Johnny
set REMOTE_PATH=/home/Johnny/kloudy-app

echo 1. Testing SSH connection...
ssh -o ConnectTimeout=10 -o StrictHostKeyChecking=no "%USER%@%SERVER%" "echo Connection successful"
if %errorlevel% neq 0 (
    echo ❌ SSH connection failed
    echo Please ensure you can connect to kloudykare.com
    pause
    exit /b 1
)
echo ✅ SSH connection successful

echo 2. Creating remote directory...
ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "mkdir -p %REMOTE_PATH%"

echo 3. Uploading files (this may take a few minutes)...
echo Uploading API...
scp -r -o StrictHostKeyChecking=no api/ "%USER%@%SERVER%:%REMOTE_PATH%/api/"

echo Uploading User UI...
scp -r -o StrictHostKeyChecking=no user-ui/ "%USER%@%SERVER%:%REMOTE_PATH%/user-ui/"

echo Uploading Agent UI...
scp -r -o StrictHostKeyChecking=no agent-ui/ "%USER%@%SERVER%:%REMOTE_PATH%/agent-ui/"

echo Uploading Admin UI...
scp -r -o StrictHostKeyChecking=no admin-ui/ "%USER%@%SERVER%:%REMOTE_PATH%/admin-ui/"

echo 4. Installing dependencies...
ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cd %REMOTE_PATH%/api && npm install --production"
ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cd %REMOTE_PATH%/user-ui && npm install --production"
ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cd %REMOTE_PATH%/agent-ui && npm install --production"
ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cd %REMOTE_PATH%/admin-ui && npm install --production"

echo 5. Creating startup script...
ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cat > %REMOTE_PATH%/start-kloudy.sh << 'EOF'
#!/bin/bash
cd /home/Johnny/kloudy-app

# Start API
cd api && nohup node index.js > ../logs/api.log 2>&1 &
cd ..

# Start User UI
cd user-ui && nohup node integrated-server.js > ../logs/user-ui.log 2>&1 &
cd ..

# Start Agent UI
cd agent-ui && nohup node integrated-server.js > ../logs/agent-ui.log 2>&1 &
cd ..

# Start Admin UI
cd admin-ui && nohup node server.js > ../logs/admin-ui.log 2>&1 &
cd ..

echo 'Kloudy App started on ports:'
echo 'API: 3000'
echo 'User UI: 8913'
echo 'Agent UI: 8717'
echo 'Admin UI: 8080'
EOF"

ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "chmod +x %REMOTE_PATH%/start-kloudy.sh"

echo 6. Starting the application...
ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "mkdir -p %REMOTE_PATH%/logs"
ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cd %REMOTE_PATH% && ./start-kloudy.sh"

echo.
echo ✅ Kloudy Healthcare App deployed!
echo.
echo 🌐 Your application should be running on:
echo    API: http://kloudykare.com:3000
echo    User UI: http://kloudykare.com:8913
echo    Agent UI: http://kloudykare.com:8717
echo    Admin UI: http://kloudykare.com:8080
echo.
echo 📋 To check status:
echo    ssh %USER%@%SERVER% "ps aux | grep node"
echo.
pause
