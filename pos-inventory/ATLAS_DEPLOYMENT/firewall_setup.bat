@echo off
:: ================================================================
::  ATLAS Firewall Setup — Opens TCP port 9091 inbound
::  Run as Administrator
:: ================================================================

echo Adding Windows Firewall rule for ATLAS POS (port 9091)...

netsh advfirewall firewall show rule name="ATLAS POS Port 9091" >nul 2>&1
if %errorlevel% == 0 (
    echo Firewall rule already exists. Skipping.
) else (
    netsh advfirewall firewall add rule name="ATLAS POS Port 9091" dir=in action=allow protocol=TCP localport=9091
    echo Firewall rule added: ATLAS POS Port 9091 (TCP inbound)
)

echo.
echo Done. Port 9091 is now open for inbound TCP connections.
pause
