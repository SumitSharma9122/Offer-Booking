@echo off
for /f "usebackq tokens=1,* delims==" %%A in ("%~dp0backend\.env") do (
  if not "%%A"=="" (
    if not "%%A:~0,1"=="#" (
      set "%%A=%%B"
    )
  )
)
set "GOOGLE_SERVER_CLIENT_ID_TO_USE=%GOOGLE_SERVER_CLIENT_ID%"
if "%GOOGLE_SERVER_CLIENT_ID_TO_USE%"=="" set "GOOGLE_SERVER_CLIENT_ID_TO_USE=%GOOGLE_WEB_CLIENT_ID%"
echo ========================================
echo   Offer Booking App - Quick Start
echo ========================================
echo.
if "%GOOGLE_WEB_CLIENT_ID%"=="" (
echo [WARN] GOOGLE_WEB_CLIENT_ID is empty.
echo [WARN] Direct Google login will not work until you add it in backend\.env and restart this script.
echo.
)
echo Starting Backend Server...
cd /d "%~dp0backend"
start "Backend Server" cmd /k "python -m uvicorn app.main:app --host 0.0.0.0 --port 8000"
timeout /t 2 /nobreak >nul
echo Backend started at http://localhost:8000
echo API Docs at http://localhost:8000/docs
echo.
echo Starting Flutter App...
cd /d "%~dp0"
start "Flutter App" cmd /k "flutter run -d chrome --web-hostname localhost --web-port 7357 --dart-define=GOOGLE_WEB_CLIENT_ID=%GOOGLE_WEB_CLIENT_ID% --dart-define=GOOGLE_SERVER_CLIENT_ID=%GOOGLE_SERVER_CLIENT_ID_TO_USE%"
echo.
echo ========================================
echo   Both apps are starting!
echo   Backend: http://localhost:8000
echo   Flutter: http://localhost:7357
echo ========================================
pause
