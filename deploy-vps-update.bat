@echo off
REM Deploy VPS Updates for ISP Forwarded Ports
REM This script updates your VPS with the new port configuration

echo 🚀 Updating VPS for ISP Forwarded Ports
echo ======================================
echo VPS: kloudykare@kloudykare.com
echo Local IP: 70.166.115.91
echo.

REM Test VPS connection
echo 📡 Testing VPS connection...
ssh -o ConnectTimeout=10 -o BatchMode=yes kloudykare@kloudykare.com "echo VPS connection successful"
if errorlevel 1 (
    echo ❌ Cannot connect to VPS. Check SSH key and connection.
    echo 💡 Try: ssh kloudykare@kloudykare.com
    pause
    exit /b 1
)
echo ✅ VPS connection successful
echo.

REM Upload updated .htaccess
echo 📤 Uploading updated .htaccess...
scp .htaccess kloudykare@kloudykare.com:/home/kloudykare/.htaccess
echo ✅ .htaccess uploaded
echo.

REM Upload updated nginx configuration
echo 📤 Uploading updated nginx configuration...
scp nginx-isp-forwarded.conf kloudykare@kloudykare.com:/tmp/kloudykare-nginx.conf
echo ✅ Nginx config uploaded
echo.

REM Update VPS configuration
echo 🔧 Updating VPS configuration...
ssh kloudykare@kloudykare.com "
    echo 'Backing up current nginx config...'
    sudo cp /etc/nginx/sites-available/kloudykare.com /etc/nginx/sites-available/kloudykare.com.backup.$(date +%%Y%%m%%d-%%H%%M%%S)
    echo '✅ Nginx config backed up'
    
    echo 'Installing new nginx config...'
    sudo cp /tmp/kloudykare-nginx.conf /etc/nginx/sites-available/kloudykare.com
    echo '✅ Nginx config updated'
    
    echo 'Testing nginx configuration...'
    if sudo nginx -t; then
        echo '✅ Nginx configuration test passed'
        
        echo 'Reloading nginx...'
        sudo systemctl reload nginx
        echo '✅ Nginx reloaded successfully'
    else
        echo '❌ Nginx configuration test failed'
        echo '🔄 Restoring backup...'
        sudo cp /etc/nginx/sites-available/kloudykare.com.backup.* /etc/nginx/sites-available/kloudykare.com
        exit 1
    fi
    
    echo 'Updating firewall rules...'
    sudo ufw allow 80/tcp comment 'Kloudy User UI'
    sudo ufw allow 4430/tcp comment 'Kloudy API'
    sudo ufw allow 8080/tcp comment 'Kloudy Admin UI'
    echo '✅ Firewall rules updated'
    
    echo '📊 Current firewall status:'
    sudo ufw status
    echo ''
    
    echo '🔍 Testing connectivity to local PC (70.166.115.91)...'
    
    echo 'Testing API port...'
    if curl -s --connect-timeout 5 http://70.166.115.91:4430/health >/dev/null; then
        echo '✅ API (port 4430) - accessible'
    else
        echo '❌ API (port 4430) - not accessible'
    fi
    
    echo 'Testing User UI port...'
    if curl -s --connect-timeout 5 http://70.166.115.91:80/health >/dev/null; then
        echo '✅ User UI (port 80) - accessible'
    else
        echo '❌ User UI (port 80) - not accessible'
    fi
    
    echo 'Testing Admin UI port...'
    if curl -s --connect-timeout 5 http://70.166.115.91:8080 >/dev/null; then
        echo '✅ Admin UI (port 8080) - accessible'
    else
        echo '❌ Admin UI (port 8080) - not accessible'
    fi
    
    echo ''
    echo '🎉 VPS configuration updated successfully!'
    echo ''
    echo '🌐 Test your site:'
    echo '   • Main site: https://kloudykare.com'
    echo '   • API health: https://kloudykare.com/api/health'
    echo '   • Admin panel: https://kloudykare.com/admin/'
    echo ''
"

echo.
echo 🎉 VPS Update Complete!
echo ======================
echo.
echo Your VPS is now configured to use your ISP forwarded ports:
echo • User UI: http://70.166.115.91:80
echo • API: http://70.166.115.91:4430
echo • Admin UI: http://70.166.115.91:8080
echo.
echo 🌐 Test your live site: https://kloudykare.com
echo.
pause
