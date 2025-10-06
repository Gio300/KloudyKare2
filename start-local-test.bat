@echo off
echo 🚀 Starting Kloudy Kare - Local Test (Ports 3000 & 8913)
echo =========================================================

REM Kill any existing node processes
echo 🧹 Cleaning up existing processes...
taskkill /f /im node.exe /t >nul 2>&1

echo ✅ Starting services...

REM Start API on port 3000
echo ⚡ Starting API on port 3000...
cd api
start "Kloudy API - Port 3000" /B cmd /c "set PORT=3000&& set PHASE=testing&& set DATABASE_URL=sqlite:./kloudy_testing.db&& set LOG_LEVEL=debug&& set OLLAMA_URL=http://127.0.0.1:11434&& node index.js"
cd ..

REM Wait a moment for API to start
timeout /t 3 /nobreak >nul

REM Start User UI on port 8913
echo 🌐 Starting User UI on port 8913...
cd user-ui
start "Kloudy User UI - Port 8913" /B cmd /c "set PORT=8913&& node integrated-server.js"
cd ..

REM Wait a moment
timeout /t 2 /nobreak >nul

REM Start Agent/Rep UI on port 8080
echo 🎧 Starting Rep Assistant on port 8080...
cd agent-ui
start "Kloudy Rep Assistant - Port 8080" /B cmd /c "set PORT=8080&& node integrated-server.js"
cd ..

REM Wait for services to fully start
echo ⏳ Waiting for services to start...
timeout /t 5 /nobreak >nul

echo.
echo 🎉 All Services Started!
echo ===================
echo.
echo 🎧 Rep Assistant: http://localhost:8080/rep-assistant.html
echo 🌐 User UI:       http://localhost:8913
echo ⚡ API:           http://localhost:3000/health
echo 📊 API Root:      http://localhost:3000
echo 🤖 AI Brain:      http://localhost:11434 (if running)
echo.
echo Opening Rep Assistant in browser...
start http://localhost:8080/rep-assistant.html

echo.
echo 📝 Note: Keep this window open. Press any key to stop all services...
pause >nul

REM Stop services
echo.
echo 🛑 Stopping services...
taskkill /f /im node.exe /t >nul 2>&1
echo ✅ All services stopped
pause
