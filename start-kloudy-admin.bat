@echo off
echo ========================================
echo    Kloudy Kare Admin Panel Launcher
echo ========================================
echo.
echo This script will start:
echo 1. Main API Server (Port 7010)
echo 2. Admin Panel (Port 8914)
echo.
echo Admin Panel URL: http://localhost:8914
echo Default Admin Login (from this launcher):
echo   Username: johnny@alorosai.com
echo   Password: @Waken19142025
echo.
echo Press any key to start both services...
pause >nul

echo.
echo Starting Main API Server...
start "Kloudy API Server" cmd /k "cd /d api && npm start"

echo Waiting for API server to initialize...
timeout /t 5 /nobreak >nul

echo.
echo Starting Admin Panel...
set DEFAULT_ADMIN_USERNAME=johnny@alorosai.com
set DEFAULT_ADMIN_EMAIL=johnny@alorosai.com
set DEFAULT_ADMIN_PASSWORD=@Waken19142025
set DEFAULT_ADMIN_FULLNAME=Johnny Admin
set DEFAULT_ADMIN_LEVEL=super_admin
start "Kloudy Admin Panel" cmd /k "cd /d admin-ui && set DEFAULT_ADMIN_USERNAME=%DEFAULT_ADMIN_USERNAME% && set DEFAULT_ADMIN_EMAIL=%DEFAULT_ADMIN_EMAIL% && set DEFAULT_ADMIN_PASSWORD=%DEFAULT_ADMIN_PASSWORD% && set DEFAULT_ADMIN_FULLNAME=%DEFAULT_ADMIN_FULLNAME% && set DEFAULT_ADMIN_LEVEL=%DEFAULT_ADMIN_LEVEL% && npm start"

echo.
echo ========================================
echo    Services Starting...
echo ========================================
echo.
echo Main API Server: http://localhost:7010
echo Admin Panel: http://localhost:8914
echo.
echo Both windows will remain open.
echo Close them individually to stop services.
echo.
echo Press any key to exit this launcher...
pause >nul
