@echo off
setlocal
echo Building Isis Android APK (v1.1.0)...
call gradle assembleDebug --no-daemon
if errorlevel 1 exit /b 1
copy /Y app\build\outputs\apk\debug\app-debug.apk Isis-v1.1.0.apk
echo Done: Isis-v1.1.0.apk
