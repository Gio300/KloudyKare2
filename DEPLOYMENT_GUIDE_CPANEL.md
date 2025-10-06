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
# SSH as cPanel user
ssh kloudykare@82.32.167.72.host.secureserver.net

cd ~/public_html

# Clean previous deployment
rm -rf api agent-ui user-ui contracts scripts package.json node_modules .env

# Extract deployment package
unzip kloudy-deployment.zip
chmod -R u+w .

# Set Node.js path
export PATH=/opt/cpanel/ea-nodejs20/bin/:$PATH

# Install dependencies
cd api && npm install --production
cd ../agent-ui && npm install --production
cd ../user-ui && npm install --production
cd ../contracts/containers/sandata && npm install --production
cd ../..

# Create .env file
cat > .env << 'EOF'
NODE_ENV=production
PORT=3000
DB_HOST=localhost
DB_USER=kloudykare_db
DB_PASS=your_db_pass
TWILIO_ACCOUNT_SID=AC94a0e6636f89ce64d5bfd75fe46fcef5
TWILIO_AUTH_TOKEN=eb0aa8cfe65b87d3a92a804f75101f91
SANDATA_USERNAME=your_sandata_username
SANDATA_PASSWORD=your_sandata_password
OLLAMA_HOST=https://your_ngrok_url.ngrok-free.app
EOF

chmod 600 .env

# Set permissions
chmod 755 api/index.js agent-ui/integrated-server.js user-ui/integrated-server.js contracts/containers/sandata/start.sh
```

### Database Setup (via cPanel GUI)

1. **Go to cPanel > MySQL Databases**
2. **Create databases**:
   - `kloudykare_mcp`
   - `kloudykare_logic`
   - `kloudykare_agent`
3. **Create user**: `kloudykare_db` with secure password
4. **Grant all privileges** to the user for all databases
5. **Import schemas** if any via phpMyAdmin

### Register Apps in cPanel Application Manager

1. **Go to cPanel > Software > Application Manager**
2. **Register each service**:

   **API Service**:
   - Application root: `/home/kloudykare/public_html/api`
   - Startup file: `index.js`
   - URL: `/api`
   - Environment variables: Copy from .env file

   **Agent UI Service**:
   - Application root: `/home/kloudykare/public_html/agent-ui`
   - Startup file: `integrated-server.js`
   - URL: `/admin`
   - Environment variables: Copy from .env file

   **User UI Service**:
   - Application root: `/home/kloudykare/public_html/user-ui`
   - Startup file: `integrated-server.js`
   - URL: `/app`
   - Environment variables: Copy from .env file

   **Sandata Service**:
   - Application root: `/home/kloudykare/public_html/contracts/containers/sandata`
   - Startup file: `start.sh`
   - URL: internal (no public URL if API-integrated)
   - Environment variables: Copy from .env file

3. **Save and deploy each application**

### URL Rewriting (.htaccess)

```bash
cat > .htaccess << 'EOF'
RewriteEngine On

# Force HTTPS
RewriteCond %{HTTPS} off
RewriteRule ^ https://%{HTTP_HOST}%{REQUEST_URI} [L,R=301]

# API routes
RewriteRule ^api/(.*)$ /api/$1 [P,L]

# Admin dashboard
RewriteRule ^admin/(.*)$ /admin/$1 [P,L]
RewriteRule ^admin$ /admin/rep-assistant.html [P,L]

# User application
RewriteRule ^app/(.*)$ /app/$1 [P,L]
RewriteRule ^app$ /app/user-app.html [P,L]

# Default redirect to user app
RewriteRule ^$ /app/user-app.html [P,L]
EOF
```

### SSL Setup

1. **In cPanel > Security > SSL/TLS**
2. **Enable AutoSSL** or install Let's Encrypt certificate
3. **Force HTTPS** (already included in .htaccess above)

## 3. Testing and Verification

### Service Status Check

```bash
# Check if applications are running
# In cPanel > Software > Application Manager, verify all apps show "Running"

# Test API
curl https://kloudykare.com/api/health

# Test Ollama connection
curl https://your-ngrok-url.ngrok-free.app/api/tags

# Test web interfaces
curl https://kloudykare.com/admin/rep-assistant.html
curl https://kloudykare.com/app/user-app.html
```

### Production URLs

- **Main Site**: https://kloudykare.com (redirects to user app)
- **User App**: https://kloudykare.com/app
- **Admin Dashboard**: https://kloudykare.com/admin
- **API**: https://kloudykare.com/api/

## 4. Management and Maintenance

### Start/Stop Applications

- **Via cPanel**: Go to Application Manager > Start/Stop/Restart
- **Via SSH**: Touch restart file in each app root:
  ```bash
  touch ~/public_html/api/tmp/restart.txt
  touch ~/public_html/agent-ui/tmp/restart.txt
  touch ~/public_html/user-ui/tmp/restart.txt
  touch ~/public_html/contracts/containers/sandata/tmp/restart.txt
  ```

### Logs and Monitoring

- **Application logs**: Check in cPanel > Metrics > Errors
- **System logs**: Check in WHM > Server Status
- **App-specific logs**: Check in each application root directory

### Database Management

- **Via cPanel**: Use phpMyAdmin for database management
- **Via SSH**: Use MySQL command line tools

## 5. Troubleshooting

### Common Issues

**EACCES Permission Errors**:
```bash
chown -R kloudykare:kloudykare ~/public_html
```

**Node.js Not Found**:
```bash
export PATH=/opt/cpanel/ea-nodejs20/bin/:$PATH
echo 'export PATH=/opt/cpanel/ea-nodejs20/bin/:$PATH' >> ~/.bashrc
```

**Application Not Starting**:
1. Check startup file exists and is executable
2. Test manually: `node api/index.js`
3. Check logs in cPanel > Metrics > Errors
4. Verify environment variables in Application Manager

**ngrok URL Changes**:
- Use paid ngrok for static domain
- Update OLLAMA_HOST in .env file
- Restart applications

### Diagnostic Commands

```bash
# Check Node.js version
node --version
npm --version

# Test database connection
mysql -u kloudykare_db -p -e "SHOW DATABASES;"

# Check application status
curl https://kloudykare.com/api/health
curl https://kloudykare.com/admin/rep-assistant.html
curl https://kloudykare.com/app/user-app.html

# Test Ollama tunnel
curl https://your-ngrok-url.ngrok-free.app/api/tags
```

## 6. Security Considerations

- Keep .env file secure (chmod 600)
- Use strong database passwords
- Enable SSL for all traffic
- Keep ngrok URLs private
- Regularly update system packages
- Monitor application logs

## 7. Performance Optimization

- Use cPanel's built-in monitoring tools
- Monitor memory usage in WHM > Server Status
- Optimize database queries
- Use CDN for static assets if needed
- Monitor Ollama response times

This guide provides a complete deployment path for your KloudyKare project on GoDaddy VPS using cPanel's native Application Manager instead of PM2, which is more suitable for cPanel/WHM environments.



