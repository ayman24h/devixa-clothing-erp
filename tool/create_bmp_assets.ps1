Copy-Item -Path "windows\runner\resources\app_icon.ico" -Destination "installer\Assets\icon.ico" -Force

Add-Type -AssemblyName System.Drawing

$bmpLarge = New-Object System.Drawing.Bitmap(164, 314)
$gLarge = [System.Drawing.Graphics]::FromImage($bmpLarge)
$rectLarge = New-Object System.Drawing.Rectangle(0, 0, 164, 314)
$brushLarge = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rectLarge, [System.Drawing.Color]::FromArgb(24, 28, 36), [System.Drawing.Color]::FromArgb(15, 76, 129), 90)
$gLarge.FillRectangle($brushLarge, $rectLarge)
$bmpLarge.Save("installer\Assets\wizard.bmp", [System.Drawing.Imaging.ImageFormat]::Bmp)

$bmpSmall = New-Object System.Drawing.Bitmap(55, 55)
$gSmall = [System.Drawing.Graphics]::FromImage($bmpSmall)
$rectSmall = New-Object System.Drawing.Rectangle(0, 0, 55, 55)
$brushSmall = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rectSmall, [System.Drawing.Color]::FromArgb(15, 76, 129), [System.Drawing.Color]::FromArgb(24, 28, 36), 45)
$gSmall.FillRectangle($brushSmall, $rectSmall)
$bmpSmall.Save("installer\Assets\wizard_small.bmp", [System.Drawing.Imaging.ImageFormat]::Bmp)

Write-Host "Assets created successfully in installer/Assets." -ForegroundColor Green
