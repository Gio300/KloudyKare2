@echo off
REM Start Kloudy Services with ISP Forwarded Ports
REM This script starts services on the ports configured for ISP forwarding

echo 🚀 Starting Kloudy Services with ISP Forwarded Ports
echo ===================================================

REM Check if port-config.js exists and has been configured
if not exist "port-config.js" (
    echo ❌ port-config.js not found. Please run the port configuration first.
    pause
    exit /b 1
)

REM Kill any existing processes
echo 🛑 Stopping existing services...
taskkill /f /im node.exe /t >nul 2>&1
taskkill /f /im python.exe /t >nul 2>&1

REM Get local IP address
echo 🌐 Getting local IP address...
for /f "tokens=2 delims=:" %%a in ('ipconfig ^| findstr /c:"IPv4 Address"') do (
    set LOCAL_IP=%%a
    set LOCAL_IP=!LOCAL_IP: =!
    goto :found_ip
)
:found_ip

echo Local IP: %LOCAL_IP%
echo.

REM Set environment variables for ISP forwarded ports
REM Your actual Cox Business router forwarded ports
set ISP_USER_PORT=80
set ISP_API_PORT=4430  
set ISP_ADMIN_PORT=8080

echo 📡 Starting services on ISP forwarded ports...
echo.

REM Start API Server on ISP forwarded port
echo 🚀 Starting API Server on port %ISP_API_PORT%...
start "Kloudy API" cmd /k "cd api && set PORT=%ISP_API_PORT% && set PHASE=online && node index.js"

REM Wait for API to start
timeout /t 3 /nobreak >nul

REM Start User UI on ISP forwarded port  
echo 🚀 Starting User UI on port %ISP_USER_PORT%...
start "Kloudy User UI" cmd /k "cd user-ui && set PORT=%ISP_USER_PORT% && node integrated-server.js"

REM Wait for User UI to start
timeout /t 3 /nobreak >nul

REM Start Admin UI on ISP forwarded port
echo 🚀 Starting Admin UI on port %ISP_ADMIN_PORT%...
start "Kloudy Admin UI" cmd /k "cd admin-ui && set ADMIN_PORT=%ISP_ADMIN_PORT% && node server.js"

REM Wait for Admin UI to start
timeout /t 3 /nobreak >nul

REM Start Agent UI (for local access)
echo 🚀 Starting Agent UI on port 8717...
start "Kloudy Agent UI" cmd /k "cd agent-ui && set PORT=8717 && node integrated-server.js"

REM Wait for all services to start
echo ⏳ Waiting for services to start...
timeout /t 5 /nobreak >nul

REM Test connectivity
echo 🔍 Testing service connectivity...
echo.

echo Testing API Server...
curl -s http://localhost:%ISP_API_PORT%/health >nul 2>&1
if errorlevel 1 (
    echo ❌ API Server not responding on localhost:%ISP_API_PORT%
) else (
    echo ✅ API Server responding on localhost:%ISP_API_PORT%
)

echo Testing User UI...
curl -s http://localhost:%ISP_USER_PORT% >nul 2>&1
if errorlevel 1 (
    echo ❌ User UI not responding on localhost:%ISP_USER_PORT%
) else (
    echo ✅ User UI responding on localhost:%ISP_USER_PORT%
)

echo Testing Admin UI...
curl -s http://localhost:%ISP_ADMIN_PORT% >nul 2>&1
if errorlevel 1 (
    echo ❌ Admin UI not responding on localhost:%ISP_ADMIN_PORT%
) else (
    echo ✅ Admin UI responding on localhost:%ISP_ADMIN_PORT%
)

echo Testing Agent UI...
curl -s http://localhost:8717 >nul 2>&1
if errorlevel 1 (
    echo ❌ Agent UI not responding on localhost:8717
) else (
    echo ✅ Agent UI responding on localhost:8717
)

echo Testing Ollama...
curl -s http://localhost:11434/api/tags >nul 2>&1
if errorlevel 1 (
    echo ❌ Ollama not responding on localhost:11434
) else (
    echo ✅ Ollama responding on localhost:11434
)

echo.
echo 🎉 Services started with ISP forwarded ports!
echo ============================================
echo.
echo Online Access (via ISP forwarding):
echo • User UI: http://%LOCAL_IP%:%ISP_USER_PORT%
echo • API: http://%LOCAL_IP%:%ISP_API_PORT%
echo • Admin UI: http://%LOCAL_IP%:%ISP_ADMIN_PORT%
echo.
echo Local Access:
echo • Agent UI: http://localhost:8717
echo • Ollama AI: http://localhost:11434
echo.
echo 🌐 External Access via kloudykare.com:
echo • Update VPS Nginx to proxy to these ports
echo • Ensure firewall allows ports %ISP_USER_PORT%, %ISP_API_PORT%, %ISP_ADMIN_PORT%
echo.
echo Press any key to close this window...
pause >nul
