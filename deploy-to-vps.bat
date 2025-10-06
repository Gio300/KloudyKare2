@echo off
REM Deploy Kloudy App to VPS with Reverse Proxy Setup
REM This script deploys the project to kloudykare.com VPS

echo 🚀 Deploying Kloudy App to VPS...
echo ==================================

REM Configuration
set VPS_HOST=kloudykare.com
set VPS_USER=kloudykare
set VPS_PATH=/home/kloudykare/KloudyApp
set LOCAL_PATH=./

REM Check if we can connect to VPS
echo 📡 Testing VPS connection...
ssh -o ConnectTimeout=10 -o BatchMode=yes %VPS_USER%@%VPS_HOST% "echo VPS connection successful"
if errorlevel 1 (
    echo ❌ Cannot connect to VPS. Check SSH key and connection.
    pause
    exit /b 1
)

REM Create backup of current deployment
echo 💾 Creating backup of current deployment...
ssh %VPS_USER%@%VPS_HOST% "if [ -d '%VPS_PATH%' ]; then sudo cp -r %VPS_PATH% %VPS_PATH%-backup-$(date +%%Y%%m%%d-%%H%%M%%S); echo ✅ Backup created; fi"

REM Upload project files (using scp since rsync might not be available on Windows)
echo 📤 Uploading project files...
scp -r -o StrictHostKeyChecking=no . %VPS_USER%@%VPS_HOST%:%VPS_PATH%/

REM Install dependencies on VPS
echo 📦 Installing dependencies on VPS...
ssh %VPS_USER%@%VPS_HOST% "cd %VPS_PATH% && npm install --production && cd api && npm install --production && cd ../agent-ui && npm install --production && cd ../user-ui && npm install --production && echo ✅ Dependencies installed"

REM Set up environment
echo 🔧 Setting up environment...
ssh %VPS_USER%@%VPS_HOST% "cd %VPS_PATH% && mkdir -p api/logs agent-ui/logs user-ui/logs && chmod +x *.sh scripts/*.sh 2>/dev/null || true && echo ✅ Environment set up"

REM Install PM2 if not present
echo ⚙️  Setting up PM2...
ssh %VPS_USER%@%VPS_HOST% "if ! command -v pm2 &> /dev/null; then npm install -g pm2; echo ✅ PM2 installed; else echo ✅ PM2 already installed; fi"

REM Stop existing processes
echo 🛑 Stopping existing processes...
ssh %VPS_USER%@%VPS_HOST% "pm2 stop kloudy-api 2>/dev/null || true && pm2 stop kloudy-agent-ui 2>/dev/null || true && pm2 stop kloudy-user-ui 2>/dev/null || true && pm2 delete kloudy-api 2>/dev/null || true && pm2 delete kloudy-agent-ui 2>/dev/null || true && pm2 delete kloudy-user-ui 2>/dev/null || true && echo ✅ Existing processes stopped"

REM Start services with PM2
echo 🚀 Starting services...
ssh %VPS_USER%@%VPS_HOST% "cd %VPS_PATH% && pm2 start api/index.js --name 'kloudy-api' -- --port 8717 && pm2 start agent-ui/integrated-server.js --name 'kloudy-agent-ui' -- --port 8718 && pm2 start user-ui/integrated-server.js --name 'kloudy-user-ui' -- --port 8913 && pm2 save && echo ✅ Services started"

REM Test local connectivity
echo 🔍 Testing local connectivity...
ssh %VPS_USER%@%VPS_HOST% "sleep 3 && if curl -f http://127.0.0.1:8717/health >/dev/null 2>&1; then echo ✅ API server responding on 127.0.0.1:8717; else echo ❌ API server not responding; pm2 logs kloudy-api --lines 10; fi"

REM Check PM2 status
echo 📊 PM2 Status:
ssh %VPS_USER%@%VPS_HOST% "pm2 status"

echo.
echo 🎉 Deployment completed!
echo =======================
echo.
echo Next steps:
echo 1. Configure DNS: Add A record for kloudykare.com → [VPS_IP]
echo 2. Set up Nginx reverse proxy (see VPS_REVERSE_PROXY_SETUP.md)
echo 3. Obtain SSL certificate with Let's Encrypt
echo 4. Test: https://kloudykare.com
echo.
echo Local services running:
echo - API: http://127.0.0.1:8717
echo - Agent UI: http://127.0.0.1:8718
echo - User UI: http://127.0.0.1:8913
echo.
echo Monitor with: ssh %VPS_USER%@%VPS_HOST% "pm2 logs"
pause
