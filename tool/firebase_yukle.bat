@echo off
setlocal
chcp 65001 >nul
cd /d "%~dp0.."
echo Bu islem guvenlik kurallarini ve dizinleri "nobet-devri" Firebase projesine yukler.
echo Tarayici acilirsa Firebase projesini olusturdugun Google hesabiyla giris yap.
echo.
where npx >nul 2>nul
if errorlevel 1 (
  echo Node.js bulunamadi.
  pause
  exit /b 1
)
call npx --yes firebase-tools@latest login
if errorlevel 1 goto hata
call npx --yes firebase-tools@latest deploy --only firestore --project nobet-devri
if errorlevel 1 goto hata
echo.
echo Tamam. Kurallar ve dizinler yuklendi. Dizinlerin hazir olmasi birkac dakika surebilir.
pause
exit /b 0
:hata
echo.
echo Yukleme tamamlanmadi. Yukaridaki mesaji kopyalayip Claude'a gonder.
pause
exit /b 1
