[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$ErrorActionPreference = 'Stop'
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force

# Функция автоматического исправления кодировки UTF-8 без BOM в PowerShell 5.1
function Fix-Utf8([string]$s) {
    if ($PSVersionTable.PSVersion.Major -lt 6 -and "тест".Length -ne 4) {
        return [System.Text.Encoding]::UTF8.GetString([System.Text.Encoding]::Default.GetBytes($s))
    }
    return $s
}
$ErrorActionPreference = 'Stop'
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force

if (-not (Get-Module -ListAvailable -Name QRCodeGenerator)) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force -Scope CurrentUser | Out-Null
    Set-PSRepository -Name 'PSGallery' -InstallationPolicy Trusted
    Install-Module -Name QRCodeGenerator -Scope CurrentUser -Force -AllowClobber
}
Import-Module QRCodeGenerator

$cs = Get-CimInstance Win32_ComputerSystem
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
$gpu = Get-CimInstance Win32_VideoController | Select-Object -First 1
$bios = Get-CimInstance Win32_BIOS
$uuid = (Get-CimInstance Win32_ComputerSystemProduct).UUID
$disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
$batt = Get-CimInstance Win32_Battery | Select-Object -First 1

$model = "$($cs.Manufacturer) $($cs.Model)".Trim()
$cpuName = ($cpu.Name -replace '\(R\)|\(TM\)|CPU|@.*', '').Trim()
$cores = $cpu.NumberOfLogicalProcessors
$gpuName = $gpu.Name.Trim()
$ramGb = [math]::Round($cs.TotalPhysicalMemory / 1GB)
$diskTotal = [math]::Round($disk.Size / 1GB)
$diskFree = [math]::Round($disk.FreeSpace / 1GB)
$serial = $bios.SerialNumber.Trim()
$battInfo = if ($batt) { "$($batt.EstimatedChargeRemaining)%" } else { "Нет (стационарный ПК)" }

$qrText = "Модель: $model`nЧип: $cpuName ($cores потоков)`nГрафика: $gpuName`nОЗУ: $ramGb ГБ`nДиск: $diskTotal ГБ ($diskFree ГБ свободно)`nБатарея: $battInfo`nSerial: $serial`nUUID: $uuid"

$tempQr = Join-Path $env:TEMP "temp_qr_$(Get-Random).png"
New-QRCodeText -Text $qrText -Width 15 -OutPath $tempQr

Add-Type -AssemblyName System.Drawing
$width = 680; $height = 900
$bmp = New-Object System.Drawing.Bitmap($width, $height)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

function New-RoundedRect([System.Drawing.Rectangle]$rect, [int]$r) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $p.AddArc($rect.X, $rect.Y, $d, $d, 180, 90)
    $p.AddArc($rect.Right - $d, $rect.Y, $d, $d, 270, 90)
    $p.AddArc($rect.Right - $d, $rect.Bottom - $d, $d, $d, 0, 90)
    $p.AddArc($rect.X, $rect.Bottom - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}

$bgRect = New-Object System.Drawing.Rectangle(0, 0, $width, $height)
$bgPath = New-RoundedRect $bgRect 48
$g.SetClip($bgPath)
$bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.Point(0, 0)),
    (New-Object System.Drawing.Point($width, $height)),
    [System.Drawing.Color]::FromArgb(255, 36, 38, 48),
    [System.Drawing.Color]::FromArgb(255, 18, 20, 26)
)
$g.FillPath($bgBrush, $bgPath)
$g.DrawPath((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(30, 255, 255, 255), 3)), $bgPath)

$boxSize = 540; $boxX = ($width - $boxSize) / 2; $boxY = 185
$boxPath = New-RoundedRect (New-Object System.Drawing.Rectangle($boxX, $boxY, $boxSize, $boxSize)) 34
$g.FillPath((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(13, 255, 255, 255))), $boxPath)
$g.DrawPath((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(30, 255, 255, 255), 2)), $boxPath)

$rawQr = [System.Drawing.Bitmap]::FromFile($tempQr)
$qrDrawSize = 460
$qrX = ($width - $qrDrawSize) / 2
$qrY = $boxY + ($boxSize - $qrDrawSize) / 2

$gradBmp = New-Object System.Drawing.Bitmap($qrDrawSize, $qrDrawSize)
$gg = [System.Drawing.Graphics]::FromImage($gradBmp)
$qrBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    (New-Object System.Drawing.Rectangle(0, 0, $qrDrawSize, $qrDrawSize)),
    [System.Drawing.Color]::FromArgb(255, 89, 204, 255),
    [System.Drawing.Color]::FromArgb(255, 115, 128, 255),
    45
)
$gg.FillRectangle($qrBrush, 0, 0, $qrDrawSize, $qrDrawSize)

$scaledQr = New-Object System.Drawing.Bitmap($rawQr, $qrDrawSize, $qrDrawSize)
for ($y = 0; $y -lt $qrDrawSize; $y++) {
    for ($x = 0; $x -lt $qrDrawSize; $x++) {
        if ($scaledQr.GetPixel($x, $y).R -lt 128) {
            $bmp.SetPixel($qrX + $x, $qrY + $y, $gradBmp.GetPixel($x, $y))
        }
    }
}

$logoOuter = 104
$outerRect = New-Object System.Drawing.Rectangle(($qrX + ($qrDrawSize - $logoOuter)/2), ($qrY + ($qrDrawSize - $logoOuter)/2), $logoOuter, $logoOuter)
$g.FillPath((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 28, 31, 38))), (New-RoundedRect $outerRect 26))

$innerRect = [System.Drawing.Rectangle]::Inflate($outerRect, -8, -8)
$g.FillPath((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 0, 119, 255))), (New-RoundedRect $innerRect 20))

$state = $g.Save()
$g.TranslateTransform($innerRect.X, $innerRect.Y)
$s = $innerRect.Width / 24.0
$g.ScaleTransform($s, $s)

$vkPath = New-Object System.Drawing.Drawing2D.GraphicsPath
$vkPath.AddBezier(12.785, 17.569, 7.315, 17.569, 4.195, 13.819, 4.5, 7.25)
$vkPath.AddLine(4.5, 7.25, 7.24, 7.25)
$vkPath.AddBezier(7.24, 7.25, 7.45, 12.069, 9.575, 14.109, 11.615, 14.379)
$vkPath.AddLine(11.615, 14.379, 11.615, 7.25)
$vkPath.AddLine(11.615, 7.25, 14.195, 7.25)
$vkPath.AddLine(14.195, 7.25, 14.195, 11.319)
$vkPath.AddBezier(14.195, 11.319, 16.21, 11.102, 17.125, 9.289, 17.755, 7.25)
$vkPath.AddLine(17.755, 7.25, 20.335, 7.25)
$vkPath.AddBezier(20.335, 7.25, 19.935, 9.759, 18.085, 11.609, 17.285, 12.379)
$vkPath.AddBezier(17.285, 12.379, 18.775, 13.069, 20.085, 14.689, 20.895, 17.569)
$vkPath.AddLine(20.895, 17.569, 18.055, 17.569)
$vkPath.AddBezier(18.055, 17.569, 17.445, 15.669, 15.925, 13.849, 14.195, 13.599)
$vkPath.AddLine(14.195, 13.599, 14.195, 17.569)
$vkPath.AddLine(14.195, 17.569, 12.785, 17.569)
$vkPath.CloseFigure()
$g.FillPath([System.Drawing.Brushes]::White, $vkPath)
$g.Restore($state)

$sf = New-Object System.Drawing.StringFormat
$sf.Alignment = [System.Drawing.StringAlignment]::Center
$sf.Trimming = [System.Drawing.StringTrimming]::EllipsisCharacter

$titleFont = New-Object System.Drawing.Font("Segoe UI", 22, [System.Drawing.FontStyle]::Bold)
$subFont = New-Object System.Drawing.Font("Segoe UI", 13, [System.Drawing.FontStyle]::Regular)
$footFont = New-Object System.Drawing.Font("Consolas", 13, [System.Drawing.FontStyle]::Regular)

$g.DrawString("⊞ $model", $titleFont, [System.Drawing.Brushes]::White, (New-Object System.Drawing.RectangleF(30, 52, ($width - 60), 48)), $sf)
$g.DrawString("$cpuName • $ramGb ГБ ОЗУ", $subFont, (New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 166, 184, 217))), (New-Object System.Drawing.RectangleF(30, 105, ($width - 60), 34)), $sf)
$g.DrawString("S/N: $serial", $footFont, (New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(115, 255, 255, 255))), (New-Object System.Drawing.RectangleF(30, 785, ($width - 60), 32)), $sf)

$desktop = [Environment]::GetFolderPath("Desktop")
$outPath = Join-Path $desktop "windows_hardware_card.png"
$bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)

$rawQr.Dispose(); $scaledQr.Dispose(); $gradBmp.Dispose(); $gg.Dispose(); $g.Dispose(); $bmp.Dispose()
Remove-Item $tempQr -Force -ErrorAction SilentlyContinue

Write-Host "Карточка создана: $outPath" -ForegroundColor Green
Start-Process $outPath
