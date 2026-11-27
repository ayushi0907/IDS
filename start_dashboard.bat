@echo off
REM =============================================
REM FortressX IDPS — Quick Start Script
REM Starts both backend (FastAPI) and frontend (React)
REM Run this as Administrator for IPS mode
REM =============================================

title FortressX IDPS Launcher

echo.
echo  ========================================
echo   FortressX IDPS v3.0.0
echo   Intrusion Detection ^& Prevention System
echo  ========================================
echo.

REM Check for admin privileges
net session >nul 2>&1
if %errorLevel% == 0 (
    echo  [OK] Running as Administrator - IPS mode (active blocking)
) else (
    echo  [!!] Not running as Administrator - IDS mode (detection only)
    echo       Right-click this script and "Run as administrator" for IPS mode.
)
echo.

REM Check Python
python --version >nul 2>&1
if %errorLevel% neq 0 (
    echo  [ERROR] Python not found. Install Python 3.10+ first.
    pause
    exit /b 1
)

REM Check Node.js
node --version >nul 2>&1
if %errorLevel% neq 0 (
    echo  [ERROR] Node.js not found. Install Node.js 18+ first.
    pause
    exit /b 1
)

REM Check .env
if not exist ".env" (
    echo  [WARNING] No .env file found. Copying .env.example...
    if exist ".env.example" (
        copy .env.example .env >nul
        echo  [OK] Created .env from .env.example — edit it with your settings.
    ) else (
        echo  [ERROR] No .env.example found either. Create .env manually.
    )
)

echo  Starting FortressX Backend (FastAPI on port 8080)...
start "FortressX Backend" cmd /k "cd /d %~dp0 && python -m api.server"

REM Wait for backend to start
timeout /t 3 /nobreak >nul

echo  Starting FortressX Frontend (React on port 5173)...
start "FortressX Frontend" cmd /k "cd /d %~dp0\web && npm run dev"

echo.
echo  ========================================
echo   FortressX is starting up!
echo.
echo   Backend API:  http://localhost:8080
echo   Dashboard:    http://localhost:5173
echo   API Docs:     http://localhost:8080/docs
echo.
echo   Default login: admin / admin123
echo   (Change in .env for production!)
echo  ========================================
echo.
echo  Press any key to close this launcher (servers keep running)...
pause >nul
