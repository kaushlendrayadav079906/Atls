@echo off
:: ================================================================
::  ATLAS Backend Startup Script
::  Starts FastAPI (Uvicorn) on 127.0.0.1:8000
::  Run this from the backend directory (C:\ATLAS\backend\)
:: ================================================================

cd /d "%~dp0"

:: Check .env exists
if not exist ".env" (
    echo ERROR: .env file not found!
    echo Please copy .env.template to .env and fill in your credentials.
    pause
    exit /b 1
)

:: Activate virtual environment
if exist "venv\Scripts\activate.bat" (
    call venv\Scripts\activate.bat
) else (
    echo ERROR: Python venv not found at venv\Scripts\activate.bat
    echo Please run: python -m venv venv  then  pip install -r requirements.txt
    pause
    exit /b 1
)

echo.
echo ============================================================
echo   ATLAS Backend starting on http://127.0.0.1:8000
echo   Press Ctrl+C to stop
echo ============================================================
echo.

uvicorn app.main:app --host 127.0.0.1 --port 8000 --workers 2 --log-level info

pause
