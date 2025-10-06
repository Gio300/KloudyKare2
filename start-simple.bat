@echo off
echo 🚀 Starting Kloudy Kare - Simple Mode (No Phase Gates)
echo ======================================================

REM Kill any existing processes
taskkill /f /im python.exe /t >nul 2>&1
taskkill /f /im node.exe /t >nul 2>&1

echo ✅ Cleared existing processes

REM Start frontend from agent-ui directory
echo 🌐 Starting frontend on port 8717...
cd agent-ui
start /B python -m http.server 8717

REM Start API from api directory  
echo ⚡ Starting API on port 7010...
cd ..\api
set OLLAMA_URL=http://127.0.0.1:11434
set PHASE=testing
set PORT=7010
set DATABASE_URL=sqlite:./kloudy_testing.db
set LOG_LEVEL=debug
start /B node index.js

echo ⏳ Waiting for services to start...
timeout 5 >nul

echo.
echo 🎉 Services Started!
echo ===================
echo.
echo 🌐 Frontend: http://localhost:8717
echo ⚡ API:      http://localhost:7010/health
echo 🤖 AI Brain: Your LLaMA 3.3 on localhost:11434
echo.
echo Opening frontend...
start http://localhost:8717

echo.
echo Press any key to stop all services...
pause >nul

REM Stop services
taskkill /f /im python.exe /t >nul 2>&1
taskkill /f /im node.exe /t >nul 2>&1
echo ✅ Services stopped
