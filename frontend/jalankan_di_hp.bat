@echo off
chcp 65001 >nul
echo ============================================================
echo  Bakso Cahbumen - Jalankan di HP Fisik
echo ============================================================
echo  Pastikan:
echo   1. Backend jalan: cd backend ^&^& npm run dev
echo   2. HP ^& laptop satu WiFi
echo   3. IP laptop bisa dilihat pakai: ipconfig
echo ============================================================
echo.
set /p IP=Masukkan IP laptop (contoh 192.168.1.5): 

if "%IP%"=="" (
  echo IP tidak boleh kosong.
  pause
  exit /b
)

echo.
echo Menjalankan Flutter ke http://%IP%:5000/api ...
echo.
flutter run --dart-define=API_BASE_URL=http://%IP%:5000/api --dart-define=IMAGE_BASE_URL=http://%IP%:5000/uploads

pause
