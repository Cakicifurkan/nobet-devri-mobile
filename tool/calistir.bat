@echo off
setlocal
chcp 65001 >nul
cd /d "%~dp0.."
if not exist raporlar mkdir raporlar

where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter bulunamadi. Flutter kurulu ve PATH icinde olmali.
  goto son
)
if not exist android\app\google-services.json (
  echo android\app\google-services.json yok. README icindeki kurulum adimlarina bak.
  goto son
)

set "SDK=%LOCALAPPDATA%\Android\sdk"
if not exist "%SDK%\platform-tools\adb.exe" set "SDK=%ANDROID_HOME%"
set "ADB=%SDK%\platform-tools\adb.exe"
set "EMU=%SDK%\emulator\emulator.exe"
if not exist "%ADB%" (
  echo Android SDK bulunamadi. Android Studio kurulu olmali.
  goto son
)

echo [1/3] Telefon ya da emulator araniyor
call :cihaz_bul
if defined CIHAZ goto cihaz_hazir

set "AVD="
if exist "%EMU%" for /f "tokens=1" %%i in ('"%EMU%" -list-avds 2^>nul') do call :avd_sec %%i
if not defined AVD (
  echo.
  echo Bu bilgisayarda tanimli emulator yok. Bir kez olusturman gerekiyor:
  echo   Android Studio ^> More Actions ^> Virtual Device Manager ^> Create Virtual Device
  echo Olusturunca bu dosyayi yeniden calistir.
  echo EMULATOR_YOK> raporlar\derleme.txt
  goto son
)
echo Emulator aciliyor: %AVD%
start "" "%EMU%" -avd %AVD%
set /a DENEME=0
:bekle
timeout /t 5 /nobreak >nul
set /a DENEME+=1
if %DENEME% gtr 60 (
  echo Emulator 5 dakikada acilmadi. Android Studio icinden acmayi dene,
  echo sonra bu dosyayi yeniden calistir.
  echo EMULATOR_ACILMADI> raporlar\derleme.txt
  goto son
)
call :cihaz_bul
if not defined CIHAZ goto bekle
set "HAZIR="
for /f %%i in ('"%ADB%" -s %CIHAZ% shell getprop sys.boot_completed 2^>nul') do set "HAZIR=%%i"
if not "%HAZIR%"=="1" goto bekle

:cihaz_hazir
echo Cihaz hazir: %CIHAZ%

rem Proje yolunda Turkce karakter var. Derleme, Turkce karaktersiz gecici bir
rem baglanti uzerinden yapilir; dosyalar ayni dosyalardir.
set "KOPRU=%TEMP%\nobet_devri_kopru"
if exist "%KOPRU%" rmdir "%KOPRU%"
mklink /J "%KOPRU%" "%CD%" >nul
if not exist "%KOPRU%\pubspec.yaml" (
  echo Gecici baglanti kurulamadi.
  goto son
)
set "RAPOR=%CD%\raporlar\derleme.txt"
pushd "%KOPRU%"
echo [2/3] Uygulama derleniyor. Ilk derleme uzun surebilir, pencereyi kapatma.
call flutter pub get > "%RAPOR%" 2>&1
call flutter build apk --debug >> "%RAPOR%" 2>&1
if errorlevel 1 (
  type "%RAPOR%"
  echo.
  echo DERLEME BASARISIZ. Ayrintilar raporlar\derleme.txt dosyasinda.
  popd
  goto son
)
echo DERLEME_TAMAM>> "%RAPOR%"
echo [3/3] Uygulama kuruluyor. Acildiktan sonra bu pencere acik kalsin.
call flutter run --debug -d %CIHAZ%
popd

:son
echo.
pause
exit /b

:cihaz_bul
set "CIHAZ="
for /f "skip=1 tokens=1,2" %%a in ('"%ADB%" devices 2^>nul') do if "%%b"=="device" set "CIHAZ=%%a"
exit /b

:avd_sec
rem Bazi surumler listenin basina INFO satiri yazar.
if /i "%1"=="INFO" exit /b
if not defined AVD set "AVD=%1"
exit /b
