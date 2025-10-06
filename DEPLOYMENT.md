# KloudyKare SSH Terminal - Deployment Guide

## Overview
This guide will help you deploy the SSH Terminal web interface to kloudykare.com, making it accessible online at `https://ssh.kloudykare.com`.

## Prerequisites
- SSH access to kloudykare.com with your generated key
- Node.js and npm installed on the server
- PM2 process manager installed
- Nginx web server configured
- SSL certificate for ssh.kloudykare.com

## Quick Deployment

### Option 1: Automated Deployment (Windows)
```bash
# Run the deployment script
deploy.bat
```

### Option 2: Manual Deployment

#### Step 1: Upload Files
```bash
# Create remote directory
ssh -i /home/kloudykare/.ssh/KloudyKare kloudykare@kloudykare.com "mkdir -p /home/kloudykare/apps/ssh-terminal"

# Upload files
rsync -avz --delete -e "ssh -i /home/kloudykare/.ssh/KloudyKare" \
    --include="integrated-server-prod.js" \
    --include="ssh-terminal.html" \
    --include="package.json" \
    --include="package-lock.json" \
    --exclude="*" \
    ./agent-ui/ kloudykare@kloudykare.com:/home/kloudykare/apps/ssh-terminal/
```

#### Step 2: Install Dependencies
```bash
ssh -i /home/kloudykare/.ssh/KloudyKare kloudykare@kloudykare.com \
    "cd /home/kloudykare/apps/ssh-terminal && npm install --production"
```

#### Step 3: Create PM2 Configuration
```bash
ssh -i /home/kloudykare/.ssh/KloudyKare kloudykare@kloudykare.com "cat > /home/kloudykare/apps/ssh-terminal/ecosystem.config.js << 'EOF'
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
```

#### Step 4: Start Application
```bash
ssh -i /home/kloudykare/.ssh/KloudyKare kloudykare@kloudykare.com \
    "cd /home/kloudykare/apps/ssh-terminal && pm2 start ecosystem.config.js && pm2 save"
```

#### Step 5: Configure Nginx
```bash
# Create Nginx configuration
ssh -i /home/kloudykare/.ssh/KloudyKare kloudykare@kloudykare.com "sudo tee /etc/nginx/sites-available/ssh-terminal << 'EOF'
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

# Enable site and reload Nginx
ssh -i /home/kloudykare/.ssh/KloudyKare kloudykare@kloudykare.com \
    "sudo ln -sf /etc/nginx/sites-available/ssh-terminal /etc/nginx/sites-enabled/ && \
     sudo nginx -t && sudo systemctl reload nginx"
```

## SSL Certificate Setup

If you don't have an SSL certificate for ssh.kloudykare.com:

```bash
# Install Certbot (if not already installed)
ssh -i /home/kloudykare/.ssh/KloudyKare kloudykare@kloudykare.com \
    "sudo apt update && sudo apt install certbot python3-certbot-nginx"

# Get SSL certificate
ssh -i /home/kloudykare/.ssh/KloudyKare kloudykare@kloudykare.com \
    "sudo certbot --nginx -d ssh.kloudykare.com"
```

## Management Commands

### Check Application Status
```bash
ssh -i /home/kloudykare/.ssh/KloudyKare kloudykare@kloudykare.com "pm2 status"
```

### View Logs
```bash
ssh -i /home/kloudykare/.ssh/KloudyKare kloudykare@kloudykare.com "pm2 logs kloudy-ssh-terminal"
```

### Restart Application
```bash
ssh -i /home/kloudykare/.ssh/KloudyKare kloudykare@kloudykare.com "pm2 restart kloudy-ssh-terminal"
```

### Stop Application
```bash
ssh -i /home/kloudykare/.ssh/KloudyKare kloudykare@kloudykare.com "pm2 stop kloudy-ssh-terminal"
```

## Security Features

The production version includes:
- Rate limiting (100 requests per 15 minutes per IP)
- Command sanitization (blocks dangerous commands)
- Input validation
- Helmet.js security headers
- CORS protection
- Request logging

## Access

Once deployed, your SSH Terminal will be available at:
- **URL**: https://ssh.kloudykare.com
- **Features**: 
  - Web-based SSH terminal
  - Real-time command execution
  - Server status monitoring
  - File listing capabilities
  - Secure HTTPS access

## Troubleshooting

### Check if the application is running
```bash
ssh -i /home/kloudykare/.ssh/KloudyKare kloudykare@kloudykare.com "pm2 status"
```

### Check Nginx status
```bash
ssh -i /home/kloudykare/.ssh/KloudyKare kloudykare@kloudykare.com "sudo systemctl status nginx"
```

### Check SSL certificate
```bash
ssh -i /home/kloudykare/.ssh/KloudyKare kloudykare@kloudykare.com "sudo certbot certificates"
```

### View application logs
```bash
ssh -i /home/kloudykare/.ssh/KloudyKare kloudykare@kloudykare.com "pm2 logs kloudy-ssh-terminal --lines 50"
```

## File Structure on Server

```
/home/kloudykare/apps/ssh-terminal/
├── integrated-server-prod.js    # Production server
├── ssh-terminal.html            # Web interface
├── package.json                 # Dependencies
├── package-lock.json           # Lock file
├── ecosystem.config.js         # PM2 configuration
└── node_modules/               # Dependencies
```

## Environment Variables

The application uses these environment variables:
- `NODE_ENV=production`
- `PORT=3000`
- SSH connection uses the key at `/home/kloudykare/.ssh/KloudyKare`
