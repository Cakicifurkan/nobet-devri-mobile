@echo off
setlocal
chcp 65001 >nul
cd /d "%~dp0.."
if not exist raporlar mkdir raporlar
set "OUT=raporlar\dogrulama.txt"

where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter bulunamadi. Flutter kurulu ve PATH icinde olmali.
  echo FLUTTER_YOK> "%OUT%"
  pause
  exit /b 1
)

echo [1/5] Flutter surumu
call flutter --version > "%OUT%" 2>&1

if not exist android (
  echo [2/5] Android klasoru olusturuluyor
  call flutter create --platforms=android --org com.furkancakici --project-name nobet_devri . >> "%OUT%" 2>&1
) else (
  echo [2/5] Android klasoru hazir
)

rem flutter create ornek sayac testini ekler; bizim uygulamamiza ait degil.
if exist test\widget_test.dart (
  findstr /m /c:"MyApp" test\widget_test.dart >nul 2>nul
  if not errorlevel 1 del test\widget_test.dart
)

rem Proje yolunda Turkce karakter var; Android derlemesi bu ayar olmadan durur.
if exist android\gradle.properties (
  findstr /c:"overridePathCheck" android\gradle.properties >nul 2>nul
  if errorlevel 1 (
    echo.>> android\gradle.properties
    echo android.overridePathCheck=true>> android\gradle.properties
  )
)

echo [3/5] Paketler
echo ===== PUB GET >> "%OUT%"
call flutter pub get >> "%OUT%" 2>&1

echo [4/5] Kod denetimi ve testler
echo ===== ANALYZE >> "%OUT%"
rem "flutter analyze" klasor adinda Turkce karakter olunca cokuyor.
rem Bu yuzden projeye Turkce karaktersiz gecici bir baglanti uzerinden bakar.
set "TAM=%CD%\%OUT%"
set "KOPRU=%TEMP%\nobet_devri_kopru"
if exist "%KOPRU%" rmdir "%KOPRU%"
mklink /J "%KOPRU%" "%CD%" >nul 2>nul
if exist "%KOPRU%\pubspec.yaml" (
  pushd "%KOPRU%"
  call flutter analyze >> "%TAM%" 2>&1
  call set A=%%errorlevel%%
  popd
  rmdir "%KOPRU%"
) else (
  call flutter analyze >> "%TAM%" 2>&1
  call set A=%%errorlevel%%
)
echo ===== TEST >> "%OUT%"
call flutter test --reporter expanded >> "%OUT%" 2>&1
set T=%errorlevel%

echo [5/5] Izlenebilirlik
echo ===== IZLENEBILIRLIK >> "%OUT%"
python tool\izlenebilirlik.py >> "%OUT%" 2>&1
set I=%errorlevel%

echo ===== SONUC analyze=%A% test=%T% izlenebilirlik=%I% >> "%OUT%"
echo.
echo Bitti. analyze=%A% test=%T% izlenebilirlik=%I%  (0 = sorunsuz)
echo Ayrintilar: raporlar\dogrulama.txt
pause
