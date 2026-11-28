@echo off
:: ================================================================
::  ATLAS Windows Service Installer (requires NSSM)
::  Run as Administrator
::  NSSM download: https://nssm.cc/download
:: ================================================================

setlocal

:: ── CONFIGURE THESE PATHS ────────────────────────────────────────
set INSTALL_DIR=C:\ATLAS\backend
set NSSM=C:\tools\nssm\win64\nssm.exe
set PYTHON=%INSTALL_DIR%\venv\Scripts\python.exe
set SERVICE_NAME=ATLAS-Backend
:: ─────────────────────────────────────────────────────────────────

:: Verify NSSM exists
if not exist "%NSSM%" (
    echo ERROR: NSSM not found at %NSSM%
    echo Download NSSM from https://nssm.cc/download and place nssm.exe at:
    echo   %NSSM%
    pause
    exit /b 1
)

:: Verify Python venv exists
if not exist "%PYTHON%" (
    echo ERROR: Python venv not found at %PYTHON%
    echo Please create the venv first:
    echo   cd %INSTALL_DIR%
    echo   python -m venv venv
    echo   venv\Scripts\pip install -r requirements.txt
    pause
    exit /b 1
)

:: Remove existing service if present
%NSSM% status %SERVICE_NAME% >nul 2>&1
if %errorlevel% == 0 (
    echo Removing existing service...
    %NSSM% stop %SERVICE_NAME% confirm
    %NSSM% remove %SERVICE_NAME% confirm
)

:: Install service
echo Installing ATLAS Backend as Windows Service...
%NSSM% install %SERVICE_NAME% "%PYTHON%" "-m uvicorn app.main:app --host 127.0.0.1 --port 8000 --workers 2 --log-level info"
%NSSM% set %SERVICE_NAME% AppDirectory "%INSTALL_DIR%"
%NSSM% set %SERVICE_NAME% AppEnvironmentExtra "PATH=%INSTALL_DIR%\venv\Scripts;%SystemRoot%\system32"
%NSSM% set %SERVICE_NAME% DisplayName "ATLAS POS Backend"
%NSSM% set %SERVICE_NAME% Description "ATLAS POS FastAPI backend service"
%NSSM% set %SERVICE_NAME% Start SERVICE_AUTO_START
%NSSM% set %SERVICE_NAME% AppStdout "%INSTALL_DIR%\logs\backend_stdout.log"
%NSSM% set %SERVICE_NAME% AppStderr "%INSTALL_DIR%\logs\backend_stderr.log"
%NSSM% set %SERVICE_NAME% AppRotateFiles 1
%NSSM% set %SERVICE_NAME% AppRotateSeconds 86400
%NSSM% set %SERVICE_NAME% AppRotateBytes 10485760

:: Create logs directory
if not exist "%INSTALL_DIR%\logs" mkdir "%INSTALL_DIR%\logs"

:: Start service
echo Starting service...
%NSSM% start %SERVICE_NAME%

echo.
echo ============================================================
echo  ATLAS Backend service installed and started.
echo  Service name: %SERVICE_NAME%
echo  Listening on: http://127.0.0.1:8000
echo  Logs: %INSTALL_DIR%\logs\
echo ============================================================
echo.
echo To manage: 
echo   Start:   net start %SERVICE_NAME%
echo   Stop:    net stop %SERVICE_NAME%
echo   Status:  %NSSM% status %SERVICE_NAME%
echo   Remove:  %NSSM% remove %SERVICE_NAME% confirm
echo.
pause
