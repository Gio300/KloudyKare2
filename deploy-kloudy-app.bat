@echo off
REM Deploy Complete Kloudy Healthcare App to kloudykare.com
REM This deploys the entire application with all components

echo 🚀 Deploying Complete Kloudy Healthcare App to kloudykare.com...

REM Configuration
set SERVER=kloudykare.com
set USER=Johnny
set PASSWORD=Waken19142025
set REMOTE_PATH=/home/Johnny/kloudy-app
set LOCAL_PATH=.

echo 1. Testing connection to kloudykare.com...
sshpass -p "%PASSWORD%" ssh -o ConnectTimeout=10 -o StrictHostKeyChecking=no "%USER%@%SERVER%" "echo Connection successful"
if %errorlevel% neq 0 (
    echo ❌ Connection failed
    exit /b 1
)
echo ✅ Connection successful

echo 2. Creating remote directory structure...
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "mkdir -p %REMOTE_PATH%/{api,user-ui,agent-ui,admin-ui}"

echo 3. Uploading API (Backend)...
rsync -avz --delete -e "sshpass -p %PASSWORD% ssh -o StrictHostKeyChecking=no" --include="*.js" --include="*.json" --include="*.md" --include="src/**" --include="uploads/**" --exclude="node_modules" --exclude="logs" --exclude="*.db" "%LOCAL_PATH%/api/" "%USER%@%SERVER%:%REMOTE_PATH%/api/"

echo 4. Uploading User UI...
rsync -avz --delete -e "sshpass -p %PASSWORD% ssh -o StrictHostKeyChecking=no" --include="*.html" --include="*.js" --include="*.json" --include="*.md" --exclude="node_modules" "%LOCAL_PATH%/user-ui/" "%USER%@%SERVER%:%REMOTE_PATH%/user-ui/"

echo 5. Uploading Agent UI...
rsync -avz --delete -e "sshpass -p %PASSWORD% ssh -o StrictHostKeyChecking=no" --include="*.html" --include="*.js" --include="*.json" --include="*.md" --exclude="node_modules" --exclude="ssh-terminal.html" "%LOCAL_PATH%/agent-ui/" "%USER%@%SERVER%:%REMOTE_PATH%/agent-ui/"

echo 6. Uploading Admin UI...
rsync -avz --delete -e "sshpass -p %PASSWORD% ssh -o StrictHostKeyChecking=no" --include="*.html" --include="*.js" --include="*.json" --include="*.md" --exclude="node_modules" --exclude="logs" --exclude="*.db" "%LOCAL_PATH%/admin-ui/" "%USER%@%SERVER%:%REMOTE_PATH%/admin-ui/"

echo 7. Installing dependencies...
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cd %REMOTE_PATH%/api && npm install --production"
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cd %REMOTE_PATH%/user-ui && npm install --production"
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cd %REMOTE_PATH%/agent-ui && npm install --production"
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cd %REMOTE_PATH%/admin-ui && npm install --production"

echo 8. Creating PM2 ecosystem configuration...
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cat > %REMOTE_PATH%/ecosystem.config.js << 'EOF'
module.exports = {
  apps: [
    {
      name: 'kloudy-api',
      script: './api/index.js',
      cwd: '%REMOTE_PATH%',
      instances: 1,
      exec_mode: 'fork',
      env: {
        NODE_ENV: 'production',
        PORT: 3000
      },
      log_file: '/home/Johnny/logs/kloudy-api.log',
      error_file: '/home/Johnny/logs/kloudy-api-error.log',
      out_file: '/home/Johnny/logs/kloudy-api-out.log'
    },
    {
      name: 'kloudy-user-ui',
      script: './user-ui/integrated-server.js',
      cwd: '%REMOTE_PATH%',
      instances: 1,
      exec_mode: 'fork',
      env: {
        NODE_ENV: 'production',
        PORT: 8913
      },
      log_file: '/home/Johnny/logs/kloudy-user-ui.log',
      error_file: '/home/Johnny/logs/kloudy-user-ui-error.log',
      out_file: '/home/Johnny/logs/kloudy-user-ui-out.log'
    },
    {
      name: 'kloudy-agent-ui',
      script: './agent-ui/integrated-server.js',
      cwd: '%REMOTE_PATH%',
      instances: 1,
      exec_mode: 'fork',
      env: {
        NODE_ENV: 'production',
        PORT: 8717
      },
      log_file: '/home/Johnny/logs/kloudy-agent-ui.log',
      error_file: '/home/Johnny/logs/kloudy-agent-ui-error.log',
      out_file: '/home/Johnny/logs/kloudy-agent-ui-out.log'
    },
    {
      name: 'kloudy-admin-ui',
      script: './admin-ui/server.js',
      cwd: '%REMOTE_PATH%',
      instances: 1,
      exec_mode: 'fork',
      env: {
        NODE_ENV: 'production',
        PORT: 8080
      },
      log_file: '/home/Johnny/logs/kloudy-admin-ui.log',
      error_file: '/home/Johnny/logs/kloudy-admin-ui-error.log',
      out_file: '/home/Johnny/logs/kloudy-admin-ui-out.log'
    }
  ]
};
EOF"

echo 9. Starting all services with PM2...
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cd %REMOTE_PATH% && pm2 stop all || true"
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "cd %REMOTE_PATH% && pm2 start ecosystem.config.js"
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "pm2 save"

echo 10. Configuring Nginx for all services...
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "sudo tee /etc/nginx/sites-available/kloudy-app << 'EOF'
server {
    listen 80;
    server_name kloudykare.com www.kloudykare.com;
    
    # Main user interface
    location / {
        proxy_pass http://localhost:8913;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_cache_bypass \$http_upgrade;
    }
    
    # API endpoints
    location /api/ {
        proxy_pass http://localhost:3000/api/;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
    
    # Agent dashboard
    location /agent/ {
        proxy_pass http://localhost:8717/;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_cache_bypass \$http_upgrade;
    }
    
    # Admin panel
    location /admin/ {
        proxy_pass http://localhost:8080/;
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

sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "sudo ln -sf /etc/nginx/sites-available/kloudy-app /etc/nginx/sites-enabled/"
sshpass -p "%PASSWORD%" ssh -o StrictHostKeyChecking=no "%USER%@%SERVER%" "sudo nginx -t && sudo systemctl reload nginx"

echo.
echo ✅ Kloudy Healthcare App deployed successfully!
echo.
echo 🌐 Your application is now live at:
echo    Main App: http://kloudykare.com
echo    Agent Dashboard: http://kloudykare.com/agent/
echo    Admin Panel: http://kloudykare.com/admin/
echo.
echo 📋 Management commands:
echo    sshpass -p %PASSWORD% ssh -o StrictHostKeyChecking=no %USER%@%SERVER% "pm2 status"
echo    sshpass -p %PASSWORD% ssh -o StrictHostKeyChecking=no %USER%@%SERVER% "pm2 logs kloudy-api"
echo    sshpass -p %PASSWORD% ssh -o StrictHostKeyChecking=no %USER%@%SERVER% "pm2 restart all"
echo.
pause
