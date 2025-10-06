#!/bin/bash

echo "# VPS DevOps Audit Report"
echo "Generated on: $(date)"
echo ""

# 1. System and network
echo "## 1. System and Network"
echo ""

echo "**Distro and version:**"
if [ -f /etc/os-release ]; then
    source /etc/os-release
    echo "YES - $NAME $VERSION"
else
    echo "NO - Cannot determine distro"
fi
echo ""

echo "**Public IP:**"
PUBLIC_IP=$(curl -s ifconfig.me 2>/dev/null || curl -s ipinfo.io/ip 2>/dev/null || echo "Unable to determine")
echo "YES - $PUBLIC_IP"
echo ""

echo "**Hostname and time:**"
echo "YES - Hostname: $(hostname), Time: $(date)"
echo ""

echo "**Open TCP listeners (ports 80, 443, and common app ports):**"
NETSTAT_AVAILABLE=$(command -v netstat 2>/dev/null)
SS_AVAILABLE=$(command -v ss 2>/dev/null)

if [ "$SS_AVAILABLE" ]; then
    LISTENERS=$(ss -tlnp | grep -E ':80 |:443 |:3000 |:8080 |:8000 |:5000 |:4000 |:11434 ' | cat)
elif [ "$NETSTAT_AVAILABLE" ]; then
    LISTENERS=$(netstat -tlnp | grep -E ':80 |:443 |:3000 |:8080 |:8000 |:5000 |:4000 |:11434 ' | cat)
else
    LISTENERS="Neither netstat nor ss available"
fi

if [ -n "$LISTENERS" ] && [ "$LISTENERS" != "Neither netstat nor ss available" ]; then
    echo "YES - Found listeners:"
    echo "$LISTENERS"
else
    echo "NO - No relevant listeners found or tools unavailable"
fi
echo ""

echo "**Firewall status:**"
UFW_AVAILABLE=$(command -v ufw 2>/dev/null)
IPTABLES_AVAILABLE=$(command -v iptables 2>/dev/null)
FIREWALLD_AVAILABLE=$(command -v firewall-cmd 2>/dev/null)

if [ "$UFW_AVAILABLE" ]; then
    UFW_STATUS=$(ufw status 2>/dev/null | head -1)
    echo "YES - UFW: $UFW_STATUS"
elif [ "$FIREWALLD_AVAILABLE" ]; then
    FIREWALLD_STATUS=$(systemctl is-active firewalld 2>/dev/null || echo "inactive")
    echo "YES - Firewalld: $FIREWALLD_STATUS"
elif [ "$IPTABLES_AVAILABLE" ]; then
    IPTABLES_RULES=$(iptables -L 2>/dev/null | wc -l)
    if [ "$IPTABLES_RULES" -gt 8 ]; then
        echo "YES - iptables rules present ($IPTABLES_RULES lines)"
    else
        echo "NO - iptables with default rules only"
    fi
else
    echo "NO - No firewall tools detected"
fi
echo ""

# 2. DNS and TLS
echo "## 2. DNS and TLS"
echo ""

echo "**Domain resolution (assuming kloudy.ai):**"
DOMAIN_IP=$(dig +short kloudy.ai 2>/dev/null | head -1)
if [ -n "$DOMAIN_IP" ]; then
    if [ "$DOMAIN_IP" = "$PUBLIC_IP" ]; then
        echo "YES - kloudy.ai resolves to this VPS ($DOMAIN_IP)"
    else
        echo "NO - kloudy.ai resolves to $DOMAIN_IP (VPS IP: $PUBLIC_IP)"
    fi
else
    echo "NO - Cannot resolve kloudy.ai"
fi
echo ""

echo "**Nginx TLS certificates:**"
if [ -d /etc/nginx ]; then
    if [ -f /etc/nginx/sites-enabled/default ]; then
        CERT_PATH=$(grep -r "ssl_certificate" /etc/nginx/sites-enabled/ 2>/dev/null | head -1 | awk '{print $2}' | tr -d ';')
        if [ -n "$CERT_PATH" ] && [ -f "$CERT_PATH" ]; then
            CERT_EXPIRY=$(openssl x509 -in "$CERT_PATH" -noout -dates 2>/dev/null | grep notAfter | cut -d= -f2)
            echo "YES - Certificate found, expires: $CERT_EXPIRY"
        else
            echo "NO - No valid SSL certificate found"
        fi
    else
        echo "NO - No default nginx site enabled"
    fi
else
    echo "NO - Nginx not installed"
fi
echo ""

echo "**ACME client detection:**"
CERTBOT_AVAILABLE=$(command -v certbot 2>/dev/null)
ACME_SH_AVAILABLE=$(command -v acme.sh 2>/dev/null)

if [ "$CERTBOT_AVAILABLE" ]; then
    CERTBOT_DOMAINS=$(certbot certificates 2>/dev/null | grep -c "Certificate Name" || echo "0")
    echo "YES - Certbot present, managing $CERTBOT_DOMAINS certificates"
elif [ "$ACME_SH_AVAILABLE" ]; then
    echo "YES - acme.sh present"
else
    echo "NO - No ACME client detected"
fi
echo ""

# 3. Web stack
echo "## 3. Web Stack"
echo ""

echo "**Nginx installation and status:**"
NGINX_AVAILABLE=$(command -v nginx 2>/dev/null)
if [ "$NGINX_AVAILABLE" ]; then
    NGINX_VERSION=$(nginx -v 2>&1 | cut -d' ' -f3)
    NGINX_STATUS=$(systemctl is-active nginx 2>/dev/null || echo "inactive")
    NGINX_ENABLED=$(systemctl is-enabled nginx 2>/dev/null || echo "disabled")
    echo "YES - Version: $NGINX_VERSION, Status: $NGINX_STATUS, Enabled: $NGINX_ENABLED"
else
    echo "NO - Nginx not installed"
fi
echo ""

echo "**Active server blocks:**"
if [ -d /etc/nginx/sites-enabled ]; then
    SERVER_BLOCKS=$(ls /etc/nginx/sites-enabled/ 2>/dev/null | wc -l)
    if [ "$SERVER_BLOCKS" -gt 0 ]; then
        echo "YES - $SERVER_BLOCKS server blocks:"
        for file in /etc/nginx/sites-enabled/*; do
            if [ -f "$file" ]; then
                SERVER_NAMES=$(grep -i "server_name" "$file" 2>/dev/null | head -1)
                PROXY_PASS=$(grep -i "proxy_pass" "$file" 2>/dev/null | head -1)
                echo "  - $(basename "$file"): $SERVER_NAMES"
                if [ -n "$PROXY_PASS" ]; then
                    echo "    Backend: $PROXY_PASS"
                fi
            fi
        done
    else
        echo "NO - No server blocks enabled"
    fi
else
    echo "NO - No nginx sites-enabled directory"
fi
echo ""

echo "**Default site conflicts:**"
if [ -f /etc/nginx/sites-enabled/default ]; then
    DEFAULT_PORT=$(grep -E "listen\s+80|listen\s+443" /etc/nginx/sites-enabled/default 2>/dev/null | head -1)
    if [ -n "$DEFAULT_PORT" ]; then
        echo "YES - Default site binds to: $DEFAULT_PORT"
    else
        echo "NO - Default site found but no port binding detected"
    fi
else
    echo "NO - No default site enabled"
fi
echo ""

echo "**Caddy detection:**"
CADDY_AVAILABLE=$(command -v caddy 2>/dev/null)
if [ "$CADDY_AVAILABLE" ]; then
    CADDY_VERSION=$(caddy version 2>/dev/null | head -1)
    CADDY_STATUS=$(systemctl is-active caddy 2>/dev/null || echo "inactive")
    echo "YES - Version: $CADDY_VERSION, Status: $CADDY_STATUS"
    
    # Check if Caddy is bound to 80/443
    CADDY_LISTENERS=$(ss -tlnp 2>/dev/null | grep caddy | grep -E ':80 |:443 ' || echo "")
    if [ -n "$CADDY_LISTENERS" ]; then
        echo "  YES - Caddy bound to 80/443"
    else
        echo "  NO - Caddy not bound to 80/443"
    fi
else
    echo "NO - Caddy not installed"
fi
echo ""

# 4. App runtime
echo "## 4. App Runtime"
echo ""

echo "**Node.js and npm:**"
NODE_AVAILABLE=$(command -v node 2>/dev/null)
NPM_AVAILABLE=$(command -v npm 2>/dev/null)

if [ "$NODE_AVAILABLE" ]; then
    NODE_VERSION=$(node --version)
    echo "YES - Node.js: $NODE_VERSION"
else
    echo "NO - Node.js not installed"
fi

if [ "$NPM_AVAILABLE" ]; then
    NPM_VERSION=$(npm --version)
    echo "YES - npm: $NPM_VERSION"
else
    echo "NO - npm not installed"
fi

echo "**Additional package managers:**"
PNPM_AVAILABLE=$(command -v pnpm 2>/dev/null)
YARN_AVAILABLE=$(command -v yarn 2>/dev/null)

if [ "$PNPM_AVAILABLE" ]; then
    echo "YES - pnpm present"
else
    echo "NO - pnpm not present"
fi

if [ "$YARN_AVAILABLE" ]; then
    echo "YES - yarn present"
else
    echo "NO - yarn not present"
fi
echo ""

echo "**PM2 process manager:**"
PM2_AVAILABLE=$(command -v pm2 2>/dev/null)
if [ "$PM2_AVAILABLE" ]; then
    PM2_VERSION=$(pm2 --version 2>/dev/null)
    PM2_PROCESSES=$(pm2 list 2>/dev/null | grep -c "online\|stopped" || echo "0")
    echo "YES - Version: $PM2_VERSION, Running processes: $PM2_PROCESSES"
    if [ "$PM2_PROCESSES" -gt 0 ]; then
        echo "  Active processes:"
        pm2 list 2>/dev/null | grep -E "online|stopped" | awk '{print "    - " $2 " (" $6 ")"}'
    fi
else
    echo "NO - PM2 not installed"
fi
echo ""

echo "**Docker:**"
DOCKER_AVAILABLE=$(command -v docker 2>/dev/null)
if [ "$DOCKER_AVAILABLE" ]; then
    DOCKER_VERSION=$(docker --version)
    DOCKER_STATUS=$(systemctl is-active docker 2>/dev/null || echo "inactive")
    echo "YES - Version: $DOCKER_VERSION, Status: $DOCKER_STATUS"
    
    DOCKER_CONTAINERS=$(docker ps --format "table {{.Names}}\t{{.Ports}}" 2>/dev/null)
    if [ -n "$DOCKER_CONTAINERS" ]; then
        echo "  Running containers:"
        echo "$DOCKER_CONTAINERS" | tail -n +2 | while read line; do
            echo "    - $line"
        done
    else
        echo "  NO - No running containers"
    fi
else
    echo "NO - Docker not installed"
fi
echo ""

# 5. VPN / tunnel for home GPU
echo "## 5. VPN / Tunnel for Home GPU"
echo ""

echo "**Tailscale:**"
TAILSCALE_AVAILABLE=$(command -v tailscale 2>/dev/null)
if [ "$TAILSCALE_AVAILABLE" ]; then
    TAILSCALE_STATUS=$(tailscale status 2>/dev/null | head -1)
    if echo "$TAILSCALE_STATUS" | grep -q "Logged out"; then
        echo "NO - Tailscale installed but not logged in"
    else
        echo "YES - Tailscale active: $TAILSCALE_STATUS"
        TAILNET_IPS=$(tailscale ip -4 2>/dev/null)
        if [ -n "$TAILNET_IPS" ]; then
            echo "  Tailnet IPs: $TAILNET_IPS"
        fi
    fi
else
    echo "NO - Tailscale not installed"
fi
echo ""

echo "**Other tunnels:**"
CLOUDFLARED_AVAILABLE=$(command -v cloudflared 2>/dev/null)
WIREGUARD_AVAILABLE=$(command -v wg 2>/dev/null)
NGROK_AVAILABLE=$(command -v ngrok 2>/dev/null)

if [ "$CLOUDFLARED_AVAILABLE" ]; then
    echo "YES - Cloudflared present"
else
    echo "NO - Cloudflared not present"
fi

if [ "$WIREGUARD_AVAILABLE" ]; then
    WG_INTERFACES=$(wg show interfaces 2>/dev/null | wc -l)
    if [ "$WG_INTERFACES" -gt 0 ]; then
        echo "YES - WireGuard with $WG_INTERFACES interface(s)"
    else
        echo "NO - WireGuard installed but no active interfaces"
    fi
else
    echo "NO - WireGuard not present"
fi

if [ "$NGROK_AVAILABLE" ]; then
    echo "YES - NGROK present"
else
    echo "NO - NGROK not present"
fi
echo ""

# 6. AI endpoints
echo "## 6. AI Endpoints"
echo ""

echo "**Local AI services (Ollama on port 11434):**"
OLLAMA_LISTENING=$(ss -tlnp 2>/dev/null | grep :11434 || echo "")
if [ -n "$OLLAMA_LISTENING" ]; then
    echo "YES - Service listening on port 11434:"
    echo "$OLLAMA_LISTENING"
else
    echo "NO - No service listening on port 11434"
fi
echo ""

echo "**Outbound Tailnet connectivity test:**"
if [ "$TAILSCALE_AVAILABLE" ] && ! echo "$TAILSCALE_STATUS" | grep -q "Logged out"; then
    # Try to ping a common Tailscale IP (this won't work but shows the attempt)
    echo "YES - Tailscale active, testing connectivity..."
    # Note: We won't actually ping since we don't know the home IP
    echo "  (Would test connectivity to home Tailnet IP if known)"
else
    echo "NO - Tailscale not available for connectivity test"
fi
echo ""

# Summary
echo "## What's Missing Checklist"
echo ""

echo "**DNS:**"
if [ -n "$DOMAIN_IP" ] && [ "$DOMAIN_IP" = "$PUBLIC_IP" ]; then
    echo "✓ Domain resolves correctly"
else
    echo "✗ Domain resolution needs setup"
fi

echo "**TLS:**"
if [ -n "$CERT_PATH" ] && [ -f "$CERT_PATH" ]; then
    echo "✓ TLS certificate present"
else
    echo "✗ TLS certificate needed"
fi

echo "**Reverse Proxy:**"
if [ "$NGINX_AVAILABLE" ] && [ "$NGINX_STATUS" = "active" ]; then
    echo "✓ Nginx reverse proxy active"
elif [ "$CADDY_AVAILABLE" ] && [ "$CADDY_STATUS" = "active" ]; then
    echo "✓ Caddy reverse proxy active"
else
    echo "✗ Reverse proxy needs setup"
fi

echo "**App Process:**"
if [ "$PM2_AVAILABLE" ] && [ "$PM2_PROCESSES" -gt 0 ]; then
    echo "✓ App processes running via PM2"
elif [ "$DOCKER_AVAILABLE" ]; then
    DOCKER_RUNNING=$(docker ps -q | wc -l)
    if [ "$DOCKER_RUNNING" -gt 0 ]; then
        echo "✓ App processes running via Docker"
    else
        echo "✗ No app processes detected"
    fi
else
    echo "✗ App process management needed"
fi

echo "**Tunnel/VPN:**"
if [ "$TAILSCALE_AVAILABLE" ] && ! echo "$TAILSCALE_STATUS" | grep -q "Logged out"; then
    echo "✓ Tailscale tunnel active"
elif [ "$CLOUDFLARED_AVAILABLE" ] || [ "$WIREGUARD_AVAILABLE" ] || [ "$NGROK_AVAILABLE" ]; then
    echo "✓ Alternative tunnel solution available"
else
    echo "✗ Tunnel/VPN needed for home GPU access"
fi

echo ""
echo "---"
echo "Audit completed at: $(date)"

