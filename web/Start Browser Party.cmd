@echo off
setlocal
cd /d "%~dp0"
where python >nul 2>nul || goto missing
if not exist ".venv\Scripts\python.exe" python -m venv .venv
if errorlevel 1 goto missing
".venv\Scripts\python.exe" -c "import aiohttp" 2>nul
if errorlevel 1 ".venv\Scripts\python.exe" -m pip install -r requirements.txt
if errorlevel 1 goto missing
echo Share the private Wi-Fi address printed below. Keep this window open.
".venv\Scripts\python.exe" serve.py --bind wifi --port 8088
if errorlevel 1 pause
exit /b
:missing
echo Install Python 3.11 or newer and check the connection for the first setup.
pause
exit /b 1
