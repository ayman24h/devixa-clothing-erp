@echo off
chcp 65001 > nul
echo ========================================================
echo       Devixa ERP System - Installer Build Script
echo ========================================================
echo.

echo [1/4] Building Flutter Windows in Release Mode...
call flutter build windows --release
if %errorlevel% neq 0 (
    echo [ERROR] Flutter build failed!
    pause
    exit /b %errorlevel%
)

echo [2/4] Syncing Build Files to installer/App...
xcopy /E /I /Y "build\windows\x64\runner\Release\*" "installer\App\"

echo [3/4] Copying native dependencies (sqlite3.dll)...
if exist "installer\Dependencies\sqlite3.dll" (
    copy /Y "installer\Dependencies\sqlite3.dll" "installer\App\sqlite3.dll"
)

echo [4/4] Compiling Inno Setup Installer...
set "ISCC_PATH=C:\Program Files (x86)\Inno Setup 6\ISCC.exe"
if not exist "%ISCC_PATH%" (
    set "ISCC_PATH=C:\Program Files\Inno Setup 6\ISCC.exe"
)

if exist "%ISCC_PATH%" (
    "%ISCC_PATH%" "installer\Install.iss"
    if %errorlevel% equ 0 (
        echo.
        echo ========================================================
        echo  SUCCESS: Installer created in installer\Output\
        echo ========================================================
    ) else (
        echo [ERROR] Inno Setup compilation failed!
    )
) else (
    echo [WARNING] Inno Setup compiler (ISCC.exe) not found. Please compile installer\Install.iss manually.
)

echo.
pause
