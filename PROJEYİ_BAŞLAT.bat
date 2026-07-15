@echo off
echo ==========================================
echo    MAKYAJ UYGULAMASI BASLATILIYOR
echo ==========================================

echo [1/2] Arka Plan Sunucusu (Backend) Baslatiliyor...
start cmd /k "cd sonn\3boyutsonhal && run_server.bat"

echo [2/2] Mobil Uygulama (Flutter) Baslatiliyor...
cd sonn\mobiluygulama
flutter run -d windows

pause
