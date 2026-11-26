# Генерирует иконки и launch-изображения MarketHub без внешних ассетов:
# тёмный фон и три «капсулы» — цвета Ozon, Wildberries и Яндекс Маркета.

Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$outDir = Join-Path $root 'Resources'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$icons = @(
    @{ Name = 'Icon-20@2x.png';   Size = 40 },
    @{ Name = 'Icon-20@3x.png';   Size = 60 },
    @{ Name = 'Icon-29@2x.png';   Size = 58 },
    @{ Name = 'Icon-29@3x.png';   Size = 87 },
    @{ Name = 'Icon-40@2x.png';   Size = 80 },
    @{ Name = 'Icon-40@3x.png';   Size = 120 },
    @{ Name = 'Icon-60@2x.png';   Size = 120 },
    @{ Name = 'Icon-60@3x.png';   Size = 180 },
    @{ Name = 'Icon-76.png';      Size = 76 },
    @{ Name = 'Icon-76@2x.png';   Size = 152 },
    @{ Name = 'Icon-83.5@2x.png'; Size = 167 },
    @{ Name = 'Icon-1024.png';    Size = 1024 }
)

$background = [System.Drawing.Color]::FromArgb(17, 19, 27)
$brands = @(
    @{ Color = [System.Drawing.Color]::FromArgb(0, 91, 255);   Height = 0.30 },
    @{ Color = [System.Drawing.Color]::FromArgb(203, 17, 171); Height = 0.42 },
    @{ Color = [System.Drawing.Color]::FromArgb(255, 204, 0);  Height = 0.34 }
)

function Add-Capsule {
    param($Graphics, [float]$X, [float]$Y, [float]$Width, [float]$Height, $Brush)

    $diameter = $Width
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddArc($X, $Y, $diameter, $diameter, 180, 180)
    $path.AddArc($X, $Y + $Height - $diameter, $diameter, $diameter, 0, 180)
    $path.CloseFigure()
    $Graphics.FillPath($Brush, $path)
    $path.Dispose()
}

function New-LogoBitmap {
    param([int]$Width, [int]$Height)

    $bitmap = New-Object System.Drawing.Bitmap($Width, $Height)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $graphics.Clear($background)

    $unit = [double]([Math]::Min($Width, $Height))
    $barWidth = $unit * 0.145
    $gap = $unit * 0.065
    $totalWidth = ($barWidth * 3) + ($gap * 2)
    $left = (($Width - $totalWidth) / 2.0)
    $baseline = ($Height / 2.0) + ($unit * 0.20)

    for ($index = 0; $index -lt 3; $index++) {
        $brand = $brands[$index]
        $barHeight = $unit * $brand.Height
        $x = [float]($left + $index * ($barWidth + $gap))
        $y = [float]($baseline - $barHeight)

        $brush = New-Object System.Drawing.SolidBrush($brand.Color)
        Add-Capsule -Graphics $graphics -X $x -Y $y -Width ([float]$barWidth) -Height ([float]$barHeight) -Brush $brush
        $brush.Dispose()
    }

    $graphics.Dispose()
    return $bitmap
}

foreach ($icon in $icons) {
    $size = [int]$icon.Size
    $bitmap = New-LogoBitmap -Width $size -Height $size
    $path = Join-Path $outDir $icon.Name
    $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bitmap.Dispose()

    Write-Output ("{0} ({1}x{1})" -f $icon.Name, $size)
}

# Launch-изображения: базовое имя = размер в точках, суффикс = масштаб.
$launchScreens = @(
    @{ Base = 'Launch-320x568';   Width = 320;  Height = 568;  Scales = @(2, 3) },
    @{ Base = 'Launch-375x667';   Width = 375;  Height = 667;  Scales = @(2, 3) },
    @{ Base = 'Launch-414x736';   Width = 414;  Height = 736;  Scales = @(2, 3) },
    @{ Base = 'Launch-375x812';   Width = 375;  Height = 812;  Scales = @(2, 3) },
    @{ Base = 'Launch-414x896';   Width = 414;  Height = 896;  Scales = @(2, 3) },
    @{ Base = 'Launch-768x1024';  Width = 768;  Height = 1024; Scales = @(2) },
    @{ Base = 'Launch-834x1112';  Width = 834;  Height = 1112; Scales = @(2) },
    @{ Base = 'Launch-834x1194';  Width = 834;  Height = 1194; Scales = @(2) },
    @{ Base = 'Launch-1024x1366'; Width = 1024; Height = 1366; Scales = @(2) }
)

foreach ($screen in $launchScreens) {
    foreach ($scale in $screen.Scales) {
        $pixelWidth = [int]$screen.Width * $scale
        $pixelHeight = [int]$screen.Height * $scale
        $bitmap = New-LogoBitmap -Width $pixelWidth -Height $pixelHeight
        $name = ('{0}@{1}x.png' -f $screen.Base, $scale)
        $path = Join-Path $outDir $name
        $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
        $bitmap.Dispose()

        Write-Output ("{0} ({1}x{2})" -f $name, $pixelWidth, $pixelHeight)
    }
}
