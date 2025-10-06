# VPS Reverse Proxy Setup for kloudykare.com

This document provides step-by-step instructions for setting up your Kloudy project to run behind a reverse proxy on your VPS.

## Overview

- **Public Access**: `https://kloudykare.com` (ports 80/443)
- **Local Project**: `127.0.0.1:8717` (not exposed externally)
- **VPS Role**: Reverse proxy forwards requests from public ports to local project

## Step 1: DNS Configuration

Configure your domain's DNS records:

### A Record (Required)
```
Type: A
Name: @
Value: [YOUR_VPS_IP_ADDRESS]
TTL: 300 (or default)
```

### CNAME Record (Optional)
```
Type: CNAME
Name: www
Value: kloudykare.com
TTL: 300 (or default)
```

**DNS Propagation**: Wait 5-30 minutes for DNS changes to propagate globally.

## Step 2: Project Configuration

The project is now configured to:
- Bind to `127.0.0.1:8717` (localhost only)
- Not expose port 8717 externally
- Accept connections only from the VPS reverse proxy

### Current Configuration:
- **API Server**: `127.0.0.1:8717`
- **Agent UI**: `127.0.0.1:8717` 
- **User UI**: `127.0.0.1:8913`

## Step 3: Deploy to VPS

### 3.1 Upload Project to VPS
```bash
# From your local machine
scp -r ./KloudyApp kloudykare@kloudykare.com:/home/kloudykare/
```

### 3.2 Install Dependencies on VPS
```bash
# SSH into VPS
ssh kloudykare@kloudykare.com

# Navigate to project
cd /home/kloudykare/KloudyApp

# Install dependencies
npm install
cd api && npm install
cd ../agent-ui && npm install
cd ../user-ui && npm install
```

### 3.3 Start the Project
```bash
# Start the main API server
cd /home/kloudykare/KloudyApp/api
npm start

# Or use PM2 for production
pm2 start index.js --name "kloudy-api" -- --port 8717
```

## Step 4: VPS Reverse Proxy Configuration

### 4.1 Install Nginx (if not already installed)
```bash
sudo apt update
sudo apt install nginx
```

### 4.2 Create Nginx Configuration
Create `/etc/nginx/sites-available/kloudykare.com`:

```nginx
server {
    listen 80;
    server_name kloudykare.com www.kloudykare.com;
    
    # Redirect HTTP to HTTPS
    return 301 https://$server_name$request_uri;
}

server {
    listen 443 ssl http2;
    server_name kloudykare.com www.kloudykare.com;
    
    # SSL Configuration (Let's Encrypt)
    ssl_certificate /etc/letsencrypt/live/kloudykare.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/kloudykare.com/privkey.pem;
    
    # SSL Security Settings
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-RSA-AES256-GCM-SHA512:DHE-RSA-AES256-GCM-SHA512:ECDHE-RSA-AES256-GCM-SHA384:DHE-RSA-AES256-GCM-SHA384;
    ssl_prefer_server_ciphers off;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;
    
    # Security Headers
    add_header X-Frame-Options DENY;
    add_header X-Content-Type-Options nosniff;
    add_header X-XSS-Protection "1; mode=block";
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
    
    # Proxy to local Kloudy project
    location / {
        proxy_pass http://127.0.0.1:8717;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_cache_bypass $http_upgrade;
        proxy_read_timeout 300s;
        proxy_connect_timeout 75s;
    }
    
    # Health check endpoint
    location /health {
        proxy_pass http://127.0.0.1:8717/health;
        access_log off;
    }
}
```

### 4.3 Enable the Site
```bash
# Enable the site
sudo ln -s /etc/nginx/sites-available/kloudykare.com /etc/nginx/sites-enabled/

# Test configuration
sudo nginx -t

# Reload Nginx
sudo systemctl reload nginx
```

## Step 5: SSL Certificate (Let's Encrypt)

### 5.1 Install Certbot
```bash
sudo apt install certbot python3-certbot-nginx
```

### 5.2 Obtain SSL Certificate
```bash
sudo certbot --nginx -d kloudykare.com -d www.kloudykare.com
```

### 5.3 Auto-renewal
```bash
# Test auto-renewal
sudo certbot renew --dry-run

# Certbot will automatically set up renewal
```

## Step 6: Firewall Configuration

### 6.1 Configure UFW
```bash
# Allow SSH, HTTP, and HTTPS
sudo ufw allow 22/tcp
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# Deny direct access to port 8717
sudo ufw deny 8717/tcp

# Enable firewall
sudo ufw enable
```

### 6.2 Verify Firewall
```bash
sudo ufw status
```

## Step 7: Verification

### 7.1 Test Local Access
```bash
# On VPS, test local connection
curl http://127.0.0.1:8717/health
```

### 7.2 Test Public Access
```bash
# Test from external machine
curl https://kloudykare.com/health
```

### 7.3 Browser Test
Visit `https://kloudykare.com` in your browser.

## Step 8: Production Optimization

### 8.1 Use PM2 for Process Management
```bash
# Install PM2
npm install -g pm2

# Start with PM2
pm2 start /home/kloudykare/KloudyApp/api/index.js --name "kloudy-api"

# Save PM2 configuration
pm2 save
pm2 startup
```

### 8.2 Log Rotation
```bash
# Configure logrotate for application logs
sudo nano /etc/logrotate.d/kloudy
```

Add:
```
/home/kloudykare/KloudyApp/api/logs/*.log {
    daily
    missingok
    rotate 30
    compress
    delaycompress
    notifempty
    create 644 kloudykare kloudykare
}
```

## Troubleshooting

### Check Service Status
```bash
# Check Nginx
sudo systemctl status nginx

# Check PM2 processes
pm2 status

# Check logs
pm2 logs kloudy-api
sudo tail -f /var/log/nginx/error.log
```

### Test Connectivity
```bash
# Test local connection
curl -v http://127.0.0.1:8717/health

# Test external connection
curl -v https://kloudykare.com/health
```

### Common Issues
1. **DNS not propagated**: Wait longer or check with `nslookup kloudykare.com`
2. **SSL certificate issues**: Run `sudo certbot renew --dry-run`
3. **Port conflicts**: Ensure port 8717 is only bound to localhost
4. **Firewall blocking**: Check `sudo ufw status`

## Security Notes

- Port 8717 is only accessible from localhost (127.0.0.1)
- Only ports 80 and 443 are exposed externally
- SSL/TLS encryption is enforced
- Security headers are configured
- Firewall blocks direct access to application ports

## Maintenance

- Monitor logs regularly: `pm2 logs` and `sudo tail -f /var/log/nginx/access.log`
- Keep SSL certificates updated (automatic with Let's Encrypt)
- Update dependencies regularly
- Monitor server resources: `htop`, `df -h`, `free -m`
