@echo off
setlocal enabledelayedexpansion
REM Build FocusDesk Windows x64 release zip. Requires Flutter 3.24.5, Rust 1.75
REM (x86_64-pc-windows-msvc), VS 2022 C++ workload and Python 3 in PATH.
REM Generated bridge files are already committed on main; no codegen needed.

set VERSION=1.5.3
if "%VCPKG_ROOT%"=="" set "VCPKG_ROOT=C:\vcpkg"

where flutter >nul 2>&1 || (echo ERROR: flutter not in PATH & exit /b 1)
where python >nul 2>&1 || (echo ERROR: python not in PATH & exit /b 1)
where cargo >nul 2>&1 || (echo ERROR: cargo not in PATH & exit /b 1)

if not exist "%VCPKG_ROOT%\vcpkg.exe" (
  echo Installing vcpkg into %VCPKG_ROOT%
  git clone https://github.com/microsoft/vcpkg "%VCPKG_ROOT%" || exit /b 1
  git -C "%VCPKG_ROOT%" checkout 9e593bb18ea69cc5095e012465dcd675a822ed0d || exit /b 1
  call "%VCPKG_ROOT%\bootstrap-vcpkg.bat" -disableMetrics || exit /b 1
)

echo Installing pinned C++ dependencies...
"%VCPKG_ROOT%\vcpkg.exe" install --triplet x64-windows-static --x-install-root="%VCPKG_ROOT%\installed" || exit /b 1

echo Fetching Flutter packages...
pushd flutter
call flutter pub get --enforce-lockfile || (popd & exit /b 1)
popd

echo Building FocusDesk...
python build.py --flutter --skip-portable-pack --hwcodec || exit /b 1

if not exist "flutter\build\windows\x64\runner\Release\rustdesk.exe" (
  echo ERROR: rustdesk.exe was not produced
  exit /b 1
)
powershell -NoProfile -Command "Compress-Archive -Path 'flutter\build\windows\x64\runner\Release\*' -DestinationPath 'focusdesk-%VERSION%-windows-x64.zip' -Force"
echo DONE: %CD%\focusdesk-%VERSION%-windows-x64.zip
endlocal
