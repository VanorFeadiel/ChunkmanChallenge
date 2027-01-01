# Makes the mod's pictures: challenge.png (512x256) and preview.png (1440x494) for the Challenge menu, poster.png (512x512) for the mod list.
#   -capture  a screenshot of the game (png or jpg). Without it a simple drawing of the chunks is used.
#   -menu -large -poster  what to show in each: left, top and width in the screenshot, in pixels (the height follows). Without: the middle.
#   -out      another folder for a trial: nothing in the mod is changed then. Otherwise run tools\pack.py afterwards.
param([string]$capture, [double[]]$menu, [double[]]$large, [double[]]$poster, [string]$out)
$ErrorActionPreference = 'Stop'; Add-Type -AssemblyName System.Drawing
$source = Join-Path (Split-Path $PSScriptRoot) 'source'
function New-Sharp($image) { $g = [Drawing.Graphics]::FromImage($image); $g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.PixelOffsetMode = 'HighQuality'; $g.TextRenderingHint = 'AntiAliasGridFit'; $g }
function New-Drawing {                                                          # the chunks seen as in the game: blue done, yellow being played, green next
    $b = New-Object Drawing.Bitmap 1920, 1080; $g = New-Sharp $b; $g.Clear([Drawing.Color]::FromArgb(24, 28, 24)); $hw = 190; $hh = 95
    $kind = @{ '0,0' = '70,110,190'; '1,0' = '70,110,190'; '1,1' = '215,180,60'; '2,1' = '80,170,80'; '1,2' = '80,170,80' }
    foreach ($cx in -5..7) { foreach ($cy in -5..7) {
        $px = 960 + ($cx - $cy) * $hw; $py = 350 + ($cx + $cy) * $hh
        $points = [Drawing.PointF[]]@((New-Object Drawing.PointF $px, ($py - $hh)), (New-Object Drawing.PointF ($px + $hw), $py), (New-Object Drawing.PointF $px, ($py + $hh)), (New-Object Drawing.PointF ($px - $hw), $py))
        $k = $kind["$cx,$cy"]
        if ($k) { $r = [int[]]$k.Split(','); $g.FillPolygon((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(150, $r[0], $r[1], $r[2]))), $points) }
        $g.DrawPolygon((New-Object Drawing.Pen ([Drawing.Color]::FromArgb(50, 58, 50)), 2), $points) } }
    foreach ($e in @('0,0', '1,0', '1,1')) { $cx, $cy = [int[]]$e.Split(','); $px = 960 + ($cx - $cy) * $hw; $py = 350 + ($cx + $cy) * $hh
        $sides = @(@(1, 0, $hw, 0, 0, $hh), @(-1, 0, (-$hw), 0, 0, (-$hh)), @(0, 1, 0, $hh, (-$hw), 0), @(0, -1, 0, (-$hh), $hw, 0))
        foreach ($s in $sides) { $o = "$($cx + $s[0]),$($cy + $s[1])"; if ($o -in '0,0', '1,0', '1,1') { continue }
            $c = if ($o -in '2,1', '1,2') { [Drawing.Color]::FromArgb(90, 220, 90) } else { [Drawing.Color]::FromArgb(225, 50, 45) }
            $g.DrawLine((New-Object Drawing.Pen $c, 9), [single]($px + $s[2]), [single]($py + $s[3]), [single]($px + $s[4]), [single]($py + $s[5])) } }
    $g.Dispose(); $b
}
$src = if ($capture) { [Drawing.Image]::FromFile((Resolve-Path $capture).Path) } else { New-Drawing }
function Save-Picture([int]$w, [int]$h, [string]$file, [bool]$title, [double[]]$box) {
    if (-not $box) { $cw = [Math]::Min($src.Width, $src.Height * $w / $h); $box = (($src.Width - $cw) / 2), (($src.Height - $cw * $h / $w) / 2), $cw }
    $sx, $sy, $cw = $box; $ch = $cw * $h / $w
    if ($sx -lt 0 -or $sy -lt 0 -or $sx + $cw -gt $src.Width + 0.5 -or $sy + $ch -gt $src.Height + 0.5) { throw "outside the screenshot: $box" }
    $b = New-Object Drawing.Bitmap $w, $h, ([Drawing.Imaging.PixelFormat]::Format24bppRgb); $g = New-Sharp $b
    $g.DrawImage($src, (New-Object Drawing.Rectangle 0, 0, $w, $h), [single]$sx, [single]$sy, [single]$cw, [single]$ch, [Drawing.GraphicsUnit]::Pixel)
    if ($title) {
        $g.FillRectangle((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(190, 0, 0, 0))), 0, 392, 512, 120)
        $mid = New-Object Drawing.StringFormat; $mid.Alignment = 'Center'; $white = [Drawing.Brushes]::White
        $g.DrawString('THE', (New-Object Drawing.Font 'Impact', 20), $white, 256, 394, $mid)
        $g.DrawString('CHUNKMAN CHALLENGE', (New-Object Drawing.Font 'Impact', 38), (New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(235, 70, 60))), 256, 426, $mid)
    }
    $g.Dispose(); $null = New-Item -ItemType Directory -Force (Split-Path $file); $b.Save($file, [Drawing.Imaging.ImageFormat]::Png); $b.Dispose(); "$file ${w}x$h"
}
$textures = if ($out) { $out } else { "$source\media\textures\Chunkman" }; $top = if ($out) { $out } else { $source }
Save-Picture 512 256 "$textures\challenge.png" $false $menu
Save-Picture 1440 494 "$textures\preview.png" $false $large
Save-Picture 512 512 "$top\poster.png" $true $poster
$src.Dispose()
