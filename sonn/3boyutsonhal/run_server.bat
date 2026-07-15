@echo off
echo Sunucu baslatiliyor (Port 8080)...
.\makeup_env\Scripts\uvicorn.exe server:app --host 0.0.0.0 --port 8080
pause
