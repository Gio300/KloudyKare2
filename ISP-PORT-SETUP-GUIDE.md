# ISP Port Forwarding Setup Guide

## Overview
Your Cox Business router is configured with port forwarding for 3 services pointing to `192.168.0.67`. We need to configure the system to use these exact forwarded ports for online access.

## Current ISP Forwarding Configuration
From your Cox Business router screenshot:
- **Kloudy-User**: External port → 192.168.0.67:???
- **Kloudy-API**: External port → 192.168.0.67:???  
- **Kloudy-admin**: External port → 192.168.0.67:???

## Required Information
**Please provide the external port numbers for each service:**

1. **Kloudy-User** - What external port forwards to your internal 192.168.0.67?
2. **Kloudy-API** - What external port forwards to your internal 192.168.0.67?
3. **Kloudy-admin** - What external port forwards to your internal 192.168.0.67?

## Configuration Steps

### Step 1: Update Port Configuration
Once you provide the port numbers, update these files:

**port-config.js**
```javascript
const ISP_FORWARDED_PORTS = {
  user: 'YOUR_USER_PORT',      // e.g., 8080
  api: 'YOUR_API_PORT',        // e.g., 8081  
  admin: 'YOUR_ADMIN_PORT',    // e.g., 8082
};
```

**start-online-services.bat**
```batch
set ISP_USER_PORT=YOUR_USER_PORT
set ISP_API_PORT=YOUR_API_PORT  
set ISP_ADMIN_PORT=YOUR_ADMIN_PORT
```

### Step 2: Update .htaccess
Replace the port numbers in `.htaccess`:
```apache
RewriteRule ^api/(.*)$ http://192.168.0.67:YOUR_API_PORT/api/$1 [P,L]
RewriteRule ^admin/(.*)$ http://192.168.0.67:YOUR_ADMIN_PORT/$1 [P,L]
RewriteRule ^(.*)$ http://192.168.0.67:YOUR_USER_PORT/$1 [P,L]
```

### Step 3: Update VPS Nginx
Replace port numbers in `nginx-isp-forwarded.conf`:
```nginx
upstream local_api {
    server YOUR_LOCAL_PC_EXTERNAL_IP:YOUR_API_PORT;
}
upstream local_user_ui {
    server YOUR_LOCAL_PC_EXTERNAL_IP:YOUR_USER_PORT;
}
upstream local_admin_ui {
    server YOUR_LOCAL_PC_EXTERNAL_IP:YOUR_ADMIN_PORT;
}
```

### Step 4: Update VPS Firewall
Allow your ISP forwarded ports on the VPS:
```bash
sudo ufw allow YOUR_USER_PORT
sudo ufw allow YOUR_API_PORT
sudo ufw allow YOUR_ADMIN_PORT
```

## Service Mapping
- **User UI** → ISP forwarded user port (main application)
- **API Server** → ISP forwarded API port (backend services)
- **Admin UI** → ISP forwarded admin port (administrative interface)
- **Ollama** → Local port 11434 (stays local, no forwarding needed)
- **MCP Service** → Local port 8080 (stays local)

## Testing
1. Start services: `start-online-services.bat`
2. Test locally: Check each service responds on its assigned port
3. Test externally: Access via your external IP and forwarded ports
4. Test VPS: Verify kloudykare.com proxies correctly

## Next Steps
1. **Provide the 3 external port numbers** from your Cox Business router
2. **I'll update all configuration files** with the correct ports
3. **Test the system locally** with the new ports
4. **Deploy to VPS** with updated Nginx configuration
5. **Verify external access** works through your ISP forwarding

---

**⚠️ IMPORTANT**: Please check your Cox Business router interface to find the specific external port numbers for each of the 3 Kloudy services. The screenshot shows the rules are configured but doesn't display the actual port numbers.
