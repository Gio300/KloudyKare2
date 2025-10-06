#!/bin/bash

# Deploy Kloudy App to VPS with Reverse Proxy Setup
# This script deploys the project to kloudykare.com VPS

set -e

# Configuration
VPS_HOST="kloudykare.com"
VPS_USER="kloudykare"
VPS_PATH="/home/kloudykare/KloudyApp"
LOCAL_PATH="./"

echo "🚀 Deploying Kloudy App to VPS..."
echo "=================================="

# Check if we can connect to VPS
echo "📡 Testing VPS connection..."
if ! ssh -o ConnectTimeout=10 -o BatchMode=yes $VPS_USER@$VPS_HOST "echo 'VPS connection successful'"; then
    echo "❌ Cannot connect to VPS. Check SSH key and connection."
    exit 1
fi

# Create backup of current deployment
echo "💾 Creating backup of current deployment..."
ssh $VPS_USER@$VPS_HOST "
    if [ -d '$VPS_PATH' ]; then
        sudo cp -r $VPS_PATH ${VPS_PATH}-backup-$(date +%Y%m%d-%H%M%S)
        echo '✅ Backup created'
    fi
"

# Upload project files
echo "📤 Uploading project files..."
rsync -avz --delete \
    --exclude 'node_modules' \
    --exclude '.git' \
    --exclude '*.log' \
    --exclude '*.db' \
    --exclude 'logs/' \
    --exclude 'uploads/' \
    $LOCAL_PATH $VPS_USER@$VPS_HOST:$VPS_PATH/

# Install dependencies on VPS
echo "📦 Installing dependencies on VPS..."
ssh $VPS_USER@$VPS_HOST "
    cd $VPS_PATH
    
    # Install root dependencies
    if [ -f 'package.json' ]; then
        npm install --production
    fi
    
    # Install API dependencies
    if [ -d 'api' ]; then
        cd api
        npm install --production
        cd ..
    fi
    
    # Install Agent UI dependencies
    if [ -d 'agent-ui' ]; then
        cd agent-ui
        npm install --production
        cd ..
    fi
    
    # Install User UI dependencies
    if [ -d 'user-ui' ]; then
        cd user-ui
        npm install --production
        cd ..
    fi
    
    echo '✅ Dependencies installed'
"

# Set up environment
echo "🔧 Setting up environment..."
ssh $VPS_USER@$VPS_HOST "
    cd $VPS_PATH
    
    # Create logs directory
    mkdir -p api/logs
    mkdir -p agent-ui/logs
    mkdir -p user-ui/logs
    
    # Set permissions
    chmod +x *.sh 2>/dev/null || true
    chmod +x scripts/*.sh 2>/dev/null || true
    
    echo '✅ Environment set up'
"

# Install PM2 if not present
echo "⚙️  Setting up PM2..."
ssh $VPS_USER@$VPS_HOST "
    if ! command -v pm2 &> /dev/null; then
        npm install -g pm2
        echo '✅ PM2 installed'
    else
        echo '✅ PM2 already installed'
    fi
"

# Stop existing processes
echo "🛑 Stopping existing processes..."
ssh $VPS_USER@$VPS_HOST "
    pm2 stop kloudy-api 2>/dev/null || true
    pm2 stop kloudy-agent-ui 2>/dev/null || true
    pm2 stop kloudy-user-ui 2>/dev/null || true
    pm2 delete kloudy-api 2>/dev/null || true
    pm2 delete kloudy-agent-ui 2>/dev/null || true
    pm2 delete kloudy-user-ui 2>/dev/null || true
    echo '✅ Existing processes stopped'
"

# Start services with PM2
echo "🚀 Starting services..."
ssh $VPS_USER@$VPS_HOST "
    cd $VPS_PATH
    
    # Start API server
    pm2 start api/index.js --name 'kloudy-api' -- --port 8717
    
    # Start Agent UI (if different from API)
    if [ -f 'agent-ui/integrated-server.js' ]; then
        pm2 start agent-ui/integrated-server.js --name 'kloudy-agent-ui' -- --port 8718
    fi
    
    # Start User UI
    if [ -f 'user-ui/integrated-server.js' ]; then
        pm2 start user-ui/integrated-server.js --name 'kloudy-user-ui' -- --port 8913
    fi
    
    # Save PM2 configuration
    pm2 save
    
    echo '✅ Services started'
"

# Test local connectivity
echo "🔍 Testing local connectivity..."
ssh $VPS_USER@$VPS_HOST "
    # Wait a moment for services to start
    sleep 3
    
    # Test API health
    if curl -f http://127.0.0.1:8717/health >/dev/null 2>&1; then
        echo '✅ API server responding on 127.0.0.1:8717'
    else
        echo '❌ API server not responding'
        pm2 logs kloudy-api --lines 10
    fi
"

# Check PM2 status
echo "📊 PM2 Status:"
ssh $VPS_USER@$VPS_HOST "pm2 status"

echo ""
echo "🎉 Deployment completed!"
echo "======================="
echo ""
echo "Next steps:"
echo "1. Configure DNS: Add A record for kloudykare.com → $(ssh $VPS_USER@$VPS_HOST 'curl -s ifconfig.me')"
echo "2. Set up Nginx reverse proxy (see VPS_REVERSE_PROXY_SETUP.md)"
echo "3. Obtain SSL certificate with Let's Encrypt"
echo "4. Test: https://kloudykare.com"
echo ""
echo "Local services running:"
echo "- API: http://127.0.0.1:8717"
echo "- Agent UI: http://127.0.0.1:8718"
echo "- User UI: http://127.0.0.1:8913"
echo ""
echo "Monitor with: ssh $VPS_USER@$VPS_HOST 'pm2 logs'"
