@echo off
setlocal
cd /d "%~dp0"
echo Building Isis Android APK (debug)...
call gradlew.bat assembleDebug
if errorlevel 1 exit /b 1
copy /Y app\build\outputs\apk\debug\app-debug.apk Isis-debug.apk >nul
echo Done: Isis-debug.apk
