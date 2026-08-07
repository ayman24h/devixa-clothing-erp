# PowerShell Script to bundle Flutter Windows Release with Visual C++ Redistributable
Write-Host "=========================================================" -ForegroundColor Cyan
Write-Host " Building Devixa ERP System & Bundling VC++ Redistributable" -ForegroundColor Cyan
Write-Host "=========================================================" -ForegroundColor Cyan

# 1. Flutter release build
Write-Host "[1/3] Building Flutter Release..." -ForegroundColor Yellow
flutter build windows --release

$releasePath = "build\windows\x64\runner\Release"
$redistFile = "$releasePath\vc_redist.x64.exe"
$batFile = "$releasePath\Install_VC_Redist.bat"

# 2. Download vc_redist.x64.exe & Bundle d3dcompiler_47.dll if not present
if (-Not (Test-Path $redistFile)) {
    Write-Host "[2/4] Downloading Visual C++ Redistributable (x64)..." -ForegroundColor Yellow
    Invoke-WebRequest -Uri "https://aka.ms/vs/17/release/vc_redist.x64.exe" -OutFile $redistFile
    Write-Host "Downloaded vc_redist.x64.exe successfully." -ForegroundColor Green
} else {
    Write-Host "[2/4] vc_redist.x64.exe already exists in Release." -ForegroundColor Green
}

$d3dFile = "$releasePath\d3dcompiler_47.dll"
if (-Not (Test-Path $d3dFile)) {
    if (Test-Path "C:\Windows\System32\d3dcompiler_47.dll") {
        Write-Host "Copying d3dcompiler_47.dll for Win7 DirectX compatibility..." -ForegroundColor Yellow
        Copy-Item "C:\Windows\System32\d3dcompiler_47.dll" -Destination $d3dFile
    }
}

# 3. Create Install_VC_Redist.bat script
Write-Host "[3/3] Generating Installation Helper Script..." -ForegroundColor Yellow
$batContent = @"
@echo off
chcp 65001 > nul
echo =========================================================
echo  Devixa ERP System - تثبيت مكتبات Microsoft Visual C++
echo =========================================================
echo.
echo جاري تثبيت حزمة Microsoft Visual C++ Redistributable (x64)...
echo يرجى الانتظار حتى اكتمال التثبيت...
echo.

if exist "%~dp0vc_redist.x64.exe" (
    "%~dp0vc_redist.x64.exe" /passive /norestart
    echo.
    echo =========================================================
    echo تم تثبيت المكتبات بنجاح! يمكنك الآن تشغيل التطبيق.
    echo =========================================================
) else (
    echo [خطأ] لم يتم العثور على الملف vc_redist.x64.exe في نفس المجلد.
)

pause
"@

[System.IO.File]::WriteAllText($batFile, $batContent, [System.Text.Encoding]::UTF8)

Write-Host "=========================================================" -ForegroundColor Cyan
Write-Host " Done! Release folder is ready with VC++ Redistributable." -ForegroundColor Green
Write-Host " Location: $releasePath" -ForegroundColor Green
Write-Host "=========================================================" -ForegroundColor Cyan
