@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo Démarrage du serveur Flask (port 5000)...
echo Laisse cette fenêtre ouverte pendant que tu utilises l'app Flutter.
echo.
if exist "Backend\venv\Scripts\python.exe" (
  "Backend\venv\Scripts\python.exe" main.py
) else (
  py main.py
)
echo.
pause
