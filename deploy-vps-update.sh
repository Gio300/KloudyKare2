#!/bin/bash

# Deploy VPS Updates for ISP Forwarded Ports
# This script updates your VPS with the new port configuration

set -e

# Configuration
VPS_HOST="kloudykare.com"
VPS_USER="kloudykare"
VPS_PATH="/home/kloudykare"
LOCAL_IP="70.166.115.91"

echo "🚀 Updating VPS for ISP Forwarded Ports"
echo "======================================"
echo "VPS: $VPS_USER@$VPS_HOST"
echo "Local IP: $LOCAL_IP"
echo ""

# Test VPS connection
echo "📡 Testing VPS connection..."
if ! ssh -o ConnectTimeout=10 -o BatchMode=yes $VPS_USER@$VPS_HOST "echo 'VPS connection successful'"; then
    echo "❌ Cannot connect to VPS. Check SSH key and connection."
    echo "💡 Try: ssh $VPS_USER@$VPS_HOST"
    exit 1
fi
echo "✅ VPS connection successful"
echo ""

# Upload updated .htaccess
echo "📤 Uploading updated .htaccess..."
scp .htaccess $VPS_USER@$VPS_HOST:$VPS_PATH/.htaccess
echo "✅ .htaccess uploaded"
echo ""

# Upload updated nginx configuration
echo "📤 Uploading updated nginx configuration..."
scp nginx-isp-forwarded.conf $VPS_USER@$VPS_HOST:/tmp/kloudykare-nginx.conf
echo "✅ Nginx config uploaded"
echo ""

# Update VPS configuration
echo "🔧 Updating VPS configuration..."
ssh $VPS_USER@$VPS_HOST << 'EOF'
    # Backup current nginx config
    sudo cp /etc/nginx/sites-available/kloudykare.com /etc/nginx/sites-available/kloudykare.com.backup.$(date +%Y%m%d-%H%M%S)
    echo "✅ Nginx config backed up"
    
    # Install new nginx config
    sudo cp /tmp/kloudykare-nginx.conf /etc/nginx/sites-available/kloudykare.com
    echo "✅ Nginx config updated"
    
    # Test nginx configuration
    if sudo nginx -t; then
        echo "✅ Nginx configuration test passed"
        
        # Reload nginx
        sudo systemctl reload nginx
        echo "✅ Nginx reloaded successfully"
    else
        echo "❌ Nginx configuration test failed"
        echo "🔄 Restoring backup..."
        sudo cp /etc/nginx/sites-available/kloudykare.com.backup.* /etc/nginx/sites-available/kloudykare.com
        exit 1
    fi
    
    # Update firewall rules
    echo "🔥 Updating firewall rules..."
    sudo ufw allow 80/tcp comment "Kloudy User UI"
    sudo ufw allow 4430/tcp comment "Kloudy API"
    sudo ufw allow 8080/tcp comment "Kloudy Admin UI"
    echo "✅ Firewall rules updated"
    
    # Show firewall status
    echo "📊 Current firewall status:"
    sudo ufw status
    echo ""
    
    # Test local connectivity to your PC
    echo "🔍 Testing connectivity to local PC ($LOCAL_IP)..."
    
    # Test API port
    if curl -s --connect-timeout 5 http://$LOCAL_IP:4430/health >/dev/null; then
        echo "✅ API (port 4430) - accessible"
    else
        echo "❌ API (port 4430) - not accessible"
    fi
    
    # Test User UI port
    if curl -s --connect-timeout 5 http://$LOCAL_IP:80/health >/dev/null; then
        echo "✅ User UI (port 80) - accessible"
    else
        echo "❌ User UI (port 80) - not accessible"
    fi
    
    # Test Admin UI port
    if curl -s --connect-timeout 5 http://$LOCAL_IP:8080 >/dev/null; then
        echo "✅ Admin UI (port 8080) - accessible"
    else
        echo "❌ Admin UI (port 8080) - not accessible"
    fi
    
    echo ""
    echo "🎉 VPS configuration updated successfully!"
    echo ""
    echo "🌐 Test your site:"
    echo "   • Main site: https://kloudykare.com"
    echo "   • API health: https://kloudykare.com/api/health"
    echo "   • Admin panel: https://kloudykare.com/admin/"
    echo ""
EOF

echo ""
echo "🎉 VPS Update Complete!"
echo "======================"
echo ""
echo "Your VPS is now configured to use your ISP forwarded ports:"
echo "• User UI: http://$LOCAL_IP:80"
echo "• API: http://$LOCAL_IP:4430"  
echo "• Admin UI: http://$LOCAL_IP:8080"
echo ""
echo "🌐 Test your live site: https://kloudykare.com"
echo ""
