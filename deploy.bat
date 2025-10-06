@echo off
REM KloudyKare SSH Terminal Deployment Script for Windows
REM Deploys the SSH terminal web interface to kloudykare.com

echo 🚀 Deploying SSH Terminal to kloudykare.com...

REM Configuration
set SERVER=kloudykare.com
set USER=Johnny
set PASSWORD=Waken19142025
set REMOTE_PATH=/home/Johnny/apps/ssh-terminal
set LOCAL_PATH=./agent-ui

REM Step 1: Check SSH connection
echo 1. Checking SSH connection...
sshpass -p "%PASSWORD%" ssh -o ConnectTimeout=10 -o StrictHostKeyChecking=no "%USER%@%SERVER%" "echo SSH connection successful"
if %errorlevel% neq 0 (
    echo ❌ SSH connection failed
    echo Trying without sshpass...
    ssh -o ConnectTimeout=10 -o StrictHostKeyChecking=no "%USER%@%SERVER%" "echo SSH connection successful"
    if %errorlevel% neq 0 (
        echo ❌ SSH connection failed
        exit /b 1
    )
)
echo ✅ SSH connection successful

REM Step 2: Create remote directory
echo 2. Creating remote directory...
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "mkdir -p %REMOTE_PATH%"
echo ✅ Remote directory created

REM Step 3: Copy files
echo 3. Copying files to server...
rsync -avz --delete -e "sshpass -p %PASSWORD% ssh -o StrictHostKeyChecking=no" --include="integrated-server-prod.js" --include="ssh-terminal.html" --include="package.json" --include="package-lock.json" --exclude="*" "%LOCAL_PATH%/" "%USER%@%SERVER%:%REMOTE_PATH%/"
if %errorlevel% neq 0 (
    echo ❌ File upload failed
    exit /b 1
)
echo ✅ Files uploaded successfully

REM Step 4: Install dependencies
echo 4. Installing dependencies...
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cd %REMOTE_PATH% && npm install --production"
if %errorlevel% neq 0 (
    echo ❌ Dependency installation failed
    exit /b 1
)
echo ✅ Dependencies installed

REM Step 5: Create PM2 ecosystem file
echo 5. Creating PM2 configuration...
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cat > %REMOTE_PATH%/ecosystem.config.js << 'EOF'
module.exports = {
  apps: [{
    name: 'kloudy-ssh-terminal',
    script: 'integrated-server-prod.js',
    instances: 1,
    exec_mode: 'fork',
    env: {
      NODE_ENV: 'production',
      PORT: 3000
    },
    log_file: '/home/Johnny/logs/ssh-terminal.log',
    error_file: '/home/Johnny/logs/ssh-terminal-error.log',
    out_file: '/home/Johnny/logs/ssh-terminal-out.log'
  }]
};
EOF"
echo ✅ PM2 configuration created

REM Step 6: Start/restart application
echo 6. Starting application with PM2...
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cd %REMOTE_PATH% && pm2 stop kloudy-ssh-terminal || true"
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cd %REMOTE_PATH% && pm2 start ecosystem.config.js"
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "pm2 save"
echo ✅ Application started with PM2

REM Step 7: Configure Nginx
echo 7. Configuring Nginx...
ssh -i "%SSH_KEY%" "%USER%@%SERVER%" "sudo tee /etc/nginx/sites-available/ssh-terminal << 'EOF'
server {
    listen 80;
    server_name ssh.kloudykare.com;
    return 301 https://\$server_name\$request_uri;
}

server {
    listen 443 ssl http2;
    server_name ssh.kloudykare.com;
    
    ssl_certificate /etc/letsencrypt/live/ssh.kloudykare.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/ssh.kloudykare.com/privkey.pem;
    
    location / {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_cache_bypass \$http_upgrade;
    }
}
EOF"

ssh -i "%SSH_KEY%" "%USER%@%SERVER%" "sudo ln -sf /etc/nginx/sites-available/ssh-terminal /etc/nginx/sites-enabled/"
ssh -i "%SSH_KEY%" "%USER%@%SERVER%" "sudo nginx -t && sudo systemctl reload nginx"
echo ✅ Nginx configured

echo.
echo ✅ Deployment completed successfully!
echo.
echo 🌐 Your SSH Terminal is now available at:
echo    https://ssh.kloudykare.com
echo.
echo 📋 Management commands:
echo    ssh -i %SSH_KEY% %USER%@%SERVER% "pm2 status"
echo    ssh -i %SSH_KEY% %USER%@%SERVER% "pm2 logs kloudy-ssh-terminal"
echo    ssh -i %SSH_KEY% %USER%@%SERVER% "pm2 restart kloudy-ssh-terminal"
echo.
pause
