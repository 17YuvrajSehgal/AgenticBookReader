@echo off
rem Reading Companion: start everything with a double click.
rem   1. Docker Desktop (if it is not running) and the databases (Postgres, Qdrant)
rem   2. The backend and the frontend, each in its own window (skipped if already running)
rem   3. The app in your browser, once both answer
rem To stop: close the "Reading Companion - backend" and "- frontend" windows.
rem Settings: put KEY=VALUE lines in local.env next to this file (OWNER_EMAIL, SMTP_HOST, ...).
rem local.env is not in git, so passwords in it stay on this computer.
rem Waits use "ping 127.0.0.1": unlike "timeout", it also works when the script is not run in a console.

setlocal
cd /d "%~dp0"
title Reading Companion - starting
set "PY=%~dp0.venv\Scripts\python.exe"
set "APP=http://127.0.0.1:5173"

if not exist "%PY%" (
  echo The Python environment is missing: %PY%
  echo Set it up once, from this folder:
  echo   uv venv .venv
  echo   uv pip install --python .venv\Scripts\python.exe torch --index-url https://download.pytorch.org/whl/cu128
  echo   uv pip install --python .venv\Scripts\python.exe -r backend\requirements.txt
  goto fail
)

rem ---- settings from local.env (optional) ----------------------------------
if exist local.env (
  for /f "usebackq eol=# tokens=1,* delims==" %%a in ("local.env") do set "%%a=%%b"
  echo Settings read from local.env
)

rem ---- Docker -----------------------------------------------------------------
docker info >nul 2>&1
if not errorlevel 1 goto docker_ready
echo Starting Docker Desktop...
if exist "%ProgramFiles%\Docker\Docker\Docker Desktop.exe" (
  start "" "%ProgramFiles%\Docker\Docker\Docker Desktop.exe"
) else (
  echo Docker Desktop is not installed in the usual place. Start it yourself, then run this again.
  goto fail
)
set /a tries=0
:wait_docker
ping -n 4 127.0.0.1 >nul
docker info >nul 2>&1
if not errorlevel 1 goto docker_ready
set /a tries+=1
if %tries% lss 60 goto wait_docker
echo Docker did not start within 3 minutes.
goto fail
:docker_ready

echo Starting the databases...
docker compose up -d --wait
if errorlevel 1 (
  echo The databases did not start. See the messages above.
  goto fail
)

rem ---- backend --------------------------------------------------------------------
netstat -ano | findstr /r /c:":8000 .*LISTENING" >nul
if not errorlevel 1 (
  echo The backend is already running on port 8000.
) else (
  echo Starting the backend...
  start "Reading Companion - backend" /d "%~dp0backend" cmd /k ""%PY%" -m uvicorn app:app --host 127.0.0.1 --port 8000"
)

rem ---- frontend ---------------------------------------------------------------------
netstat -ano | findstr /r /c:":5173 .*LISTENING" >nul
if not errorlevel 1 (
  echo The frontend is already running on port 5173.
) else (
  if not exist "frontend\node_modules" (
    echo Installing the frontend packages, one time only...
    pushd frontend
    call npm install
    popd
  )
  echo Starting the frontend...
  start "Reading Companion - frontend" /d "%~dp0frontend" cmd /k "npm run dev"
)

rem ---- wait until both answer, then open the app ---------------------------------------
echo Waiting for the app to be ready (the first start can take a minute)...
set /a tries=0
:wait_app
curl.exe -s -o nul http://127.0.0.1:8000/api/auth/options
if errorlevel 1 goto not_yet
curl.exe -s -o nul %APP%
if errorlevel 1 goto not_yet
goto ready
:not_yet
set /a tries+=1
if %tries% geq 90 (
  echo The app did not answer within 3 minutes. Look at the backend and frontend windows for errors.
  goto fail
)
ping -n 3 127.0.0.1 >nul
goto wait_app

:ready
echo Ready: %APP%
if not defined RC_NO_BROWSER start "" %APP%
ping -n 6 127.0.0.1 >nul
exit /b 0

:fail
echo.
pause
exit /b 1
