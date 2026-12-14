@echo off
setlocal
cd /d "%~dp0"

title WAVEGUARD Launcher - Bengaluru 3D Urban Waterlogging Intelligence

echo ===============================================================================
echo            WAVEGUARD: 3D Urban Waterlogging ^& Safe Route Guidance
echo                    Geographical Focus: Bengaluru, India
echo ===============================================================================
echo.

:: 1. Verify Python Installation
echo [1/4] Checking Python environment...
py -3 --version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] The Python launcher could not find Python 3.11 or later.
    echo Please install a supported Python version from https://www.python.org/
    pause
    exit /b 1
)
py -3 --version

:: 2. Verify Node.js and npm
echo.
echo [2/4] Checking Node.js and npm...
node --version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Node.js is not found in system PATH.
    echo Please install Node.js from https://nodejs.org/
    pause
    exit /b 1
)
node --version
call npm --version
if errorlevel 1 (
    echo [ERROR] npm is not available.
    pause
    exit /b 1
)

:: 3. Check / Initialize Virtual Environment
echo.
echo [3/4] Preparing Python backend environment...
if not exist ".venv\Scripts\python.exe" (
    echo Creating virtual environment in .venv...
    py -3 -m venv .venv
    if errorlevel 1 (
        echo [ERROR] Could not create the Python virtual environment.
        pause
        exit /b 1
    )
) else (
    echo Virtual environment detected at .venv.
)

echo Ensuring backend dependencies are installed...
.\.venv\Scripts\python.exe -m pip install -r backend\requirements.txt
if errorlevel 1 (
    echo [ERROR] Backend dependency installation failed.
    pause
    exit /b 1
)

:: Run database initialization
echo Initializing WaveGuard SQLite database schema and Bengaluru locations...
.\.venv\Scripts\python.exe scripts\initialize_database.py
if errorlevel 1 (
    echo [ERROR] Database initialization failed.
    pause
    exit /b 1
)

:: 4. Check Frontend node_modules
echo.
echo [4/4] Checking frontend dependencies...
if not exist "frontend\node_modules" (
    echo Installing frontend packages...
    pushd frontend
    call npm install
    if errorlevel 1 (
        popd
        echo [ERROR] Frontend dependency installation failed.
        pause
        exit /b 1
    )
    popd
) else (
    echo Frontend dependencies verified.
)

echo.
echo ===============================================================================
echo                    STARTING WAVEGUARD DUAL SERVERS
echo ===============================================================================
echo Backend API URL:      http://127.0.0.1:8000
echo Swagger API Docs:     http://127.0.0.1:8000/docs
echo Frontend Web App:     http://localhost:5173
echo ===============================================================================
echo.

:: Start Backend in the project root so relative SQLite URLs resolve consistently
start "WaveGuard Backend [FastAPI:8000]" /D "%~dp0" "%~dp0.venv\Scripts\python.exe" -m uvicorn --app-dir backend app.main:app --host 127.0.0.1 --port 8000 --reload

:: Start Frontend in dedicated window
start "WaveGuard Frontend [Vite:5173]" /D "%~dp0frontend" "%ComSpec%" /c "npm run dev"

echo Both WaveGuard servers are launching in separate windows!
echo Once the Vite dev server starts, open your browser at: http://localhost:5173
echo.
echo Press any key to close this launcher window (servers will continue running)...
pause >nul
