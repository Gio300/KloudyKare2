# Complete Deployment Guide for KloudyKare on GoDaddy VPS with cPanel/WHM

## Project Overview

**Structure**: 
- `api/` - Node.js API server
- `agent-ui/` - Admin dashboard 
- `user-ui/` - User interface
- `contracts/containers/sandata/` - Sandata EVV integration
- `scripts/` - Utility scripts
- `package.json` - Root dependencies

**Dependencies**: Node.js LTS, npm, MySQL, Twilio/Sandata credentials, Ollama on local GPUs

**Architecture**: VPS hosts web services via cPanel Application Manager, local machine handles AI via ngrok tunnel

**End Goal**: Live at https://kloudykare.com with GPU-accelerated AI responses

**VPS Setup**: GoDaddy VPS with cPanel/WHM, AlmaLinux/CentOS, EasyApache 4 with Node.js

## Prerequisites

### Local Machine
- Windows with Node.js, Ollama, ngrok installed
- Dual A5000 GPUs for AI processing

### VPS Requirements
- GoDaddy VPS with cPanel/WHM
- AlmaLinux/CentOS (common for GoDaddy)
- WHM root access for Node.js installation
- DNS A record pointing kloudykare.com to VPS IP

### Accounts & Credentials
- ngrok account (free tier works, paid recommended for static URLs)
- Real credentials for Twilio, Sandata, and database
- cPanel user account (kloudykare)

## 1. Local Machine Setup (Windows)

### Prepare Clean Deployment Package

```batch
:: Clean node_modules to avoid permission issues
rd /s /q api\node_modules agent-ui\node_modules user-ui\node_modules contracts\containers\sandata\node_modules

:: Create deployment ZIP
powershell Compress-Archive -Path api,agent-ui,user-ui,contracts,scripts,package.json -DestinationPath kloudy-deployment.zip

:: Upload to VPS (replace with your VPS details)
scp -o StrictHostKeyChecking=no -o ServerAliveInterval=60 kloudy-deployment.zip kloudykare@82.32.167.72.host.secureserver.net:/home/kloudykare/public_html/
```

### Ollama GPU Setup

First, pull the model:
```bash
ollama pull llama3.3:latest
```

Then run the optimization script to use both GPUs.

### ngrok Setup

```bash
# Install ngrok
# Download from https://ngrok.com/download

# Start tunnel for Ollama
ngrok http 11434

# Copy the https URL (e.g., https://abc123.ngrok-free.app)
# This goes in your VPS .env file as OLLAMA_HOST
```

## 2. VPS Setup (via cPanel/WHM)

### WHM Root Setup

```bash
# SSH as root
ssh root@82.32.167.72.host.secureserver.net

# Update system
yum update -y

# Install Node.js via EasyApache 4
# In WHM: Software > EasyApache 4 > Install ea-nodejs20 (LTS)
# Or via command line:
yum install -y ea-nodejs20
```

### cPanel User Setup

```bash
# SSH as cPanel user
ssh kloudykare@82.32.167.72.host.secureserver.net

# Set Node.js path
export PATH=/opt/cpanel/ea-nodejs20/bin/:$PATH
echo 'export PATH=/opt/cpanel/ea-nodejs20/bin/:$PATH' >> ~/.bashrc
```

### Application Deployment

```bash
# Switch to kloudykare user
su - kloudykare << 'EOF'
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
nvm use --lts

cd /home/kloudykare/public_html

# Clean previous deployment
rm -rf api agent-ui user-ui contracts scripts package.json node_modules .env logs pids

# Extract new deployment
unzip kloudy-deployment.zip
chmod -R u+w .

# Install dependencies
cd api && rm -rf node_modules && npm install --production
cd ../agent-ui && rm -rf node_modules && npm install --production
cd ../user-ui && rm -rf node_modules && npm install --production
cd ../contracts/containers/sandata && rm -rf node_modules && npm install --production
cd ../../..

# Create .env file (USER MUST EDIT WITH REAL VALUES)
cat > .env << 'ENV_EOF'
NODE_ENV=production
PORT=3000
DB_HOST=localhost
DB_USER=kloudykare_db
DB_PASS=your_secure_database_password
TWILIO_ACCOUNT_SID=AC94a0e6636f89ce64d5bfd75fe46fcef5
TWILIO_AUTH_TOKEN=eb0aa8cfe65b87d3a92a804f75101f91
SANDATA_USERNAME=your_sandata_username
SANDATA_PASSWORD=your_sandata_password
OLLAMA_HOST=https://your-ngrok-url.ngrok-free.app
ENV_EOF

chmod 600 .env

# Set permissions
chmod 755 api/index.js agent-ui/integrated-server.js user-ui/integrated-server.js contracts/containers/sandata/start.sh

# Create directories
mkdir -p logs pids

# Start services with PM2
pm2 start api/index.js --name kloudy-api --env .env
pm2 start agent-ui/integrated-server.js --name kloudy-agent --env ../.env
pm2 start user-ui/integrated-server.js --name kloudy-user --env ../.env
cd contracts/containers/sandata && pm2 start start.sh --name kloudy-sandata --interpreter bash --env ../../../.env
cd ../../..

# Save PM2 configuration
pm2 save
pm2 startup systemd -u kloudykare --hp /home/kloudykare

# Create .htaccess for Apache proxying
cat > .htaccess << 'HT_EOF'
RewriteEngine On
RewriteRule ^api/(.*)$ http://localhost:3000/api/$1 [P,L]
RewriteRule ^admin/(.*)$ http://localhost:8717/$1 [P,L]
RewriteRule ^admin$ http://localhost:8717/rep-assistant.html [P,L]
RewriteRule ^app/(.*)$ http://localhost:8913/$1 [P,L]
RewriteRule ^app$ http://localhost:8913/user-app.html [P,L]
RewriteRule ^$ http://localhost:8913/user-app.html [P,L]
HT_EOF

EOF
```

### Database Setup

```bash
# Create databases and user
mysql -u root -p << 'MYSQL_EOF'
CREATE DATABASE IF NOT EXISTS mcp;
CREATE DATABASE IF NOT EXISTS logic;
CREATE DATABASE IF NOT EXISTS agent;
CREATE USER IF NOT EXISTS 'kloudykare_db'@'localhost' IDENTIFIED BY 'your_secure_database_password';
GRANT ALL PRIVILEGES ON mcp.* TO 'kloudykare_db'@'localhost';
GRANT ALL PRIVILEGES ON logic.* TO 'kloudykare_db'@'localhost';
GRANT ALL PRIVILEGES ON agent.* TO 'kloudykare_db'@'localhost';
FLUSH PRIVILEGES;
MYSQL_EOF
```

### Security and SSL

```bash
# Configure firewall
ufw allow 80/tcp
ufw allow 443/tcp
ufw allow 3000/tcp 8717/tcp 8913/tcp  # For testing
ufw reload

# Setup SSL
certbot --apache -d kloudykare.com -d www.kloudykare.com --non-interactive --agree-tos --email your@email.com
```

## 3. Testing and Verification

### Service Status Check

```bash
# Check PM2 processes
pm2 status

# Check logs
pm2 logs kloudy-api
pm2 logs kloudy-agent
pm2 logs kloudy-user
pm2 logs kloudy-sandata

# Check ports
netstat -tlnp | grep -E "3000|8717|8913"
```

### API Testing

```bash
# Test API health
curl http://localhost:3000/api/health

# Test Ollama connection
curl https://your-ngrok-url.ngrok-free.app/api/tags

# Test web interfaces
curl http://localhost:8717/rep-assistant.html
curl http://localhost:8913/user-app.html
```

### Production URLs

- **Main Site**: https://kloudykare.com (redirects to user app)
- **User App**: https://kloudykare.com/app
- **Admin Dashboard**: https://kloudykare.com/admin
- **API**: https://kloudykare.com/api/

## 4. Troubleshooting

### Common Issues

**EACCES Permission Errors**:
```bash
chown -R kloudykare:kloudykare /home/kloudykare/public_html
```

**SSH Timeouts**:
```bash
# Add to ~/.ssh/config
Host your-vps
    ServerAliveInterval 60
    ServerAliveCountMax 3
```

**PM2 Process Issues**:
```bash
pm2 restart all
pm2 delete all
pm2 start ecosystem.config.js
```

**Database Connection Issues**:
```bash
# Test connection
mysql -u kloudykare_db -p -e "SHOW DATABASES;"
```

**Ollama Tunnel Issues**:
```bash
# Test from VPS
curl https://your-ngrok-url.ngrok-free.app/api/tags
```

### Log Locations

- PM2 logs: `pm2 logs`
- Application logs: `/home/kloudykare/public_html/logs/`
- Apache logs: `/var/log/httpd/`
- MySQL logs: `/var/log/mysqld.log`

## 5. Maintenance Commands

### Restart Services

```bash
pm2 restart all
```

### Update Deployment

```bash
# Stop services
pm2 stop all

# Extract new deployment
unzip kloudy-deployment.zip

# Restart services
pm2 start all
```

### Monitor Performance

```bash
pm2 monit
```

### Backup

```bash
# Database backup
mysqldump -u kloudykare_db -p mcp logic agent > backup_$(date +%Y%m%d).sql

# Application backup
tar -czf kloudy_backup_$(date +%Y%m%d).tar.gz /home/kloudykare/public_html
```

## 6. Security Considerations

- Keep .env file secure (chmod 600)
- Regularly update system packages
- Monitor PM2 logs for errors
- Use strong database passwords
- Keep ngrok URLs private
- Enable SSL for all traffic
- Regular database backups

## 7. Performance Optimization

- Use PM2 cluster mode for API server
- Monitor memory usage with `pm2 monit`
- Optimize database queries
- Use CDN for static assets
- Monitor Ollama response times
- Scale horizontally if needed

This guide provides a complete deployment path for your KloudyKare project on GoDaddy VPS with local GPU acceleration via ngrok tunneling.
