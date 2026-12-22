@echo off
setlocal
chcp 65001 >nul
cd /d "%~dp0.."

where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter bulunamadi. Flutter kurulu ve PATH icinde olmali.
  pause
  exit /b 1
)
if not exist android\app\google-services.json (
  echo android\app\google-services.json yok. README icindeki kurulum adimlarina bak.
  pause
  exit /b 1
)
if not exist raporlar mkdir raporlar

rem Proje yolunda Turkce karakter var. Derleme, Turkce karaktersiz gecici bir
rem baglanti uzerinden yapilir; dosyalar ayni dosyalardir.
set "KOPRU=%TEMP%\nobet_devri_kopru"
if exist "%KOPRU%" rmdir "%KOPRU%"
mklink /J "%KOPRU%" "%CD%" >nul
if not exist "%KOPRU%\pubspec.yaml" (
  echo Gecici baglanti kurulamadi.
  pause
  exit /b 1
)
set "RAPOR=%CD%\raporlar\derleme.txt"
pushd "%KOPRU%"
call flutter pub get
call flutter devices
echo.
echo Uygulama derleniyor. Ilk derleme 5-10 dakika surebilir.
call flutter build apk --debug > "%RAPOR%" 2>&1
if errorlevel 1 (
  echo DERLEME BASARISIZ. Ayrintilar: raporlar\derleme.txt
  type "%RAPOR%"
  popd
  pause
  exit /b 1
)
echo Derleme tamam. Uygulama telefona ya da emulatore kuruluyor.
call flutter run --debug
popd
pause
