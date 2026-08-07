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
