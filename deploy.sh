#!/bin/bash

# KloudyKare SSH Terminal Deployment Script
# Deploys the SSH terminal web interface to kloudykare.com

echo "🚀 Deploying SSH Terminal to kloudykare.com..."

# Configuration
SERVER="kloudykare.com"
USER="kloudykare"
SSH_KEY="/home/kloudykare/.ssh/KloudyKare"
REMOTE_PATH="/home/kloudykare/apps/ssh-terminal"
LOCAL_PATH="./agent-ui"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Step 1: Check SSH key
echo "1. Checking SSH key..."
if [ ! -f "$SSH_KEY" ]; then
    print_error "SSH key not found at $SSH_KEY"
    exit 1
fi
print_status "SSH key found"

# Step 2: Test SSH connection
echo "2. Testing SSH connection..."
ssh -i "$SSH_KEY" -o ConnectTimeout=10 -o BatchMode=yes "$USER@$SERVER" "echo 'SSH connection successful'" > /dev/null 2>&1
if [ $? -ne 0 ]; then
    print_error "SSH connection failed"
    exit 1
fi
print_status "SSH connection successful"

# Step 3: Create remote directory
echo "3. Creating remote directory..."
ssh -i "$SSH_KEY" "$USER@$SERVER" "mkdir -p $REMOTE_PATH"
print_status "Remote directory created"

# Step 4: Copy files
echo "4. Copying files to server..."
rsync -avz --delete -e "ssh -i $SSH_KEY" \
    --include="integrated-server-prod.js" \
    --include="ssh-terminal.html" \
    --include="package.json" \
    --include="package-lock.json" \
    --exclude="*" \
    "$LOCAL_PATH/" "$USER@$SERVER:$REMOTE_PATH/"

if [ $? -ne 0 ]; then
    print_error "File upload failed"
    exit 1
fi
print_status "Files uploaded successfully"

# Step 5: Install dependencies
echo "5. Installing dependencies..."
ssh -i "$SSH_KEY" "$USER@$SERVER" "cd $REMOTE_PATH && npm install --production"
if [ $? -ne 0 ]; then
    print_error "Dependency installation failed"
    exit 1
fi
print_status "Dependencies installed"

# Step 6: Create PM2 ecosystem file
echo "6. Creating PM2 configuration..."
ssh -i "$SSH_KEY" "$USER@$SERVER" "cat > $REMOTE_PATH/ecosystem.config.js << 'EOF'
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
    log_file: '/home/kloudykare/logs/ssh-terminal.log',
    error_file: '/home/kloudykare/logs/ssh-terminal-error.log',
    out_file: '/home/kloudykare/logs/ssh-terminal-out.log'
  }]
};
EOF"
print_status "PM2 configuration created"

# Step 7: Start/restart application
echo "7. Starting application with PM2..."
ssh -i "$SSH_KEY" "$USER@$SERVER" "cd $REMOTE_PATH && pm2 stop kloudy-ssh-terminal || true"
ssh -i "$SSH_KEY" "$USER@$SERVER" "cd $REMOTE_PATH && pm2 start ecosystem.config.js"
ssh -i "$SSH_KEY" "$USER@$SERVER" "pm2 save"
print_status "Application started with PM2"

# Step 8: Configure Nginx (if needed)
echo "8. Configuring Nginx..."
ssh -i "$SSH_KEY" "$USER@$SERVER" "sudo tee /etc/nginx/sites-available/ssh-terminal << 'EOF'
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

ssh -i "$SSH_KEY" "$USER@$SERVER" "sudo ln -sf /etc/nginx/sites-available/ssh-terminal /etc/nginx/sites-enabled/"
ssh -i "$SSH_KEY" "$USER@$SERVER" "sudo nginx -t && sudo systemctl reload nginx"
print_status "Nginx configured"

echo ""
print_status "Deployment completed successfully!"
echo ""
echo "🌐 Your SSH Terminal is now available at:"
echo "   https://ssh.kloudykare.com"
echo ""
echo "📋 Management commands:"
echo "   ssh -i $SSH_KEY $USER@$SERVER \"pm2 status\""
echo "   ssh -i $SSH_KEY $USER@$SERVER \"pm2 logs kloudy-ssh-terminal\""
echo "   ssh -i $SSH_KEY $USER@$SERVER \"pm2 restart kloudy-ssh-terminal\""
echo ""
