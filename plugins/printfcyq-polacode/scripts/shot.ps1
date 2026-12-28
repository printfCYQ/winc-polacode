# Polacode for Winc - silicon rendering inside Winc (Windows).
# Usage:
#   shot.ps1 preview <source path> <preview dir> <theme> <fixed name> <> <sel pos L1:C1:L2:C2>
#   shot.ps1 save <source path> <output dir> <theme> <> <> <sel pos L1:C1:L2:C2>
#   shot.ps1 file|selection|clipboard <source path> <output dir> <theme> <fixed name> <save-as>
# stdin carries the current selection (the caret line when nothing is selected).
# Selection position "L1:C1:L2:C2" - when start equals end on both line and column there is no real
# selection and the whole file is rendered (per the plugin schema, selection equals the caret then).
# Environment variables (expanded by Winc from plugin settings):
#   POLA_PADDING, POLA_BG, POLA_TRANSPARENT, POLA_RATIO, POLA_CONTROLS
# Called by Winc on Windows. Keep this file ASCII-only (PowerShell 5.1 reads BOM-less scripts in the system ANSI codepage).

param(
    [string]$Mode,
    [string]$Source,
    [string]$Arg3,
    [string]$Arg4,
    [string]$Arg5,
    [string]$Arg6,
    [string]$Arg7
)

$ErrorActionPreference = 'Stop'

function Fail([string]$message) {
    [Console]::Error.WriteLine($message)
    exit 1
}

function Get-LangFromPath([string]$path) {
    if (-not $path) { return '' }
    $ext = [System.IO.Path]::GetExtension($path)
    if ($ext) { return $ext.TrimStart('.').ToLowerInvariant() }
    return ''
}

function Resolve-Output([string]$dir, [string]$name, [string]$saveAs) {
    if ($saveAs) {
        $out = $saveAs
        if ([System.IO.Path]::GetExtension($out) -eq '') { $out = "$out.png" }
        return $out
    }
    if ($dir) {
        $d = $dir
    } else {
        $downloads = Join-Path $env:USERPROFILE 'Downloads'
        if (Test-Path -LiteralPath $downloads) { $d = $downloads } else { $d = $env:USERPROFILE }
    }
    try {
        New-Item -ItemType Directory -Force -Path $d -ErrorAction Stop | Out-Null
    } catch {
        $d = (Get-Location).Path
    }
    if ($name) { return (Join-Path $d $name) }
    for ($i = 1; $i -le 100; $i++) {
        $stamp = Get-Date -Format 'yyyy-MM-dd HH-mm-ss'
        if ($i -gt 1) { $stamp = "$stamp ($i)" }
        $candidate = Join-Path $d ($stamp + '.png')
        if (-not (Test-Path -LiteralPath $candidate)) { return $candidate }
    }
    Fail 'Polacode: could not generate an output file name.'
}

$transparent = ($env:POLA_TRANSPARENT -eq 'true')
$controls = ($env:POLA_CONTROLS -eq 'true')
$bgPreset = $env:POLA_BG_PRESET
$bgCustom = $env:POLA_BG_CUSTOM
if ($bgPreset -eq 'custom') {
    $bgColor = if ($bgCustom) { $bgCustom } else { '#ffffff' }
} else {
    $bgColor = $bgPreset
}
$ratio = $env:POLA_RATIO
if (-not $ratio) { $ratio = 'auto' }
$padH = $env:POLA_PADDING
if (-not ($padH -match '^\d+$')) { $padH = 80 }
$padV = $padH

$outDir = $Arg3
$theme = $Arg4
$name = $Arg5
$saveAs = $Arg6
$selPos = $Arg7

if ($Mode -in @('preview', 'save')) {
    if ($Mode -eq 'preview' -and -not $name) { Fail 'Polacode: missing preview file name.' }
    $tmp = [System.IO.Path]::GetTempFileName()
    try {
        # No real selection when start equals end on both line and column -> render the whole file.
        $parts = ($selPos -split ':')
        $useSel = $false
        if ($parts.Count -eq 4) {
            if ($parts[0] -ne $parts[2] -or $parts[1] -ne $parts[3]) { $useSel = $true }
        } else {
            $useSel = $true
        }

        if ($useSel) {
            if (-not $Source) { Fail 'Polacode: the current file is not saved yet. Save it before taking a screenshot.' }
            if (-not (Test-Path -LiteralPath $Source)) { Fail "Polacode: file not found: $Source" }
            # Extract the selected lines (whole lines, per the reported line range).
            $l1 = [int]$parts[0]
            $l2 = [int]$parts[2]
            $lines = [System.IO.File]::ReadAllLines($Source)
            if ($l1 -lt 1 -or $l2 -gt $lines.Count) { Fail 'Polacode: selection is out of the file bounds.' }
            $selected = ($lines[($l1 - 1)..($l2 - 1)] -join "`n") + "`n"
            [System.IO.File]::WriteAllText($tmp, $selected, (New-Object System.Text.UTF8Encoding($false)))
            $rSrc = $tmp
            $rLang = Get-LangFromPath $Source
            if (-not $rLang) { $rLang = 'txt' }
        } else {
            if (-not $Source) { Fail 'Polacode: the current file is not saved yet. Save it before taking a screenshot.' }
            if (-not (Test-Path -LiteralPath $Source)) { Fail "Polacode: file not found: $Source" }
            $rSrc = $Source
            $rLang = ''
        }
        $out = Resolve-Output $outDir $name $saveAs

        function Invoke-Render([int]$padHoriz, [int]$padVert) {
            $siliconArgs = @()
            if ($rLang) { $siliconArgs += @('-l', $rLang) }
            $siliconArgs += $rSrc
            if ($theme) { $siliconArgs += @('--theme', $theme) }
            $siliconArgs += @('--pad-horiz', "$padHoriz", '--pad-vert', "$padVert")
            if ($transparent) {
                $siliconArgs += @('--background', '#fff0')
            } elseif ($bgColor) {
                $siliconArgs += @('--background', $bgColor)
            }
            if ($controls) { $siliconArgs += '--no-window-controls' }
            $siliconArgs += @('-o', $out)
            & silicon @siliconArgs
            if ($LASTEXITCODE -ne 0) { Fail "Polacode: silicon failed with exit code $LASTEXITCODE." }
        }

        function Get-ImageSize([string]$path) {
            Add-Type -AssemblyName System.Drawing
            $img = [System.Drawing.Image]::FromFile($path)
            try {
                return @($img.Width, $img.Height)
            } finally {
                $img.Dispose()
            }
        }

        Invoke-Render $padH $padV

        if ($ratio -ne 'auto') {
            try {
                $size = Get-ImageSize $out
                $w = [double]$size[0]
                $h = [double]$size[1]
                $parts2 = $ratio -split ':'
                if ($parts2.Count -eq 2) {
                    $rw = [double]$parts2[0]
                    $rh = [double]$parts2[1]
                    if ($rw -gt 0 -and $rh -gt 0) {
                        $target = $rw / $rh
                        $current = $w / $h
                        $extraH = 0
                        $extraV = 0
                        if ($current -gt $target + 0.002) {
                            $newH = [math]::Ceiling($w / $target)
                            $extraV = [int]($newH - $h)
                        } elseif ($current -lt $target - 0.002) {
                            $newW = [math]::Ceiling($h * $target)
                            $extraH = [int]($newW - $w)
                        }
                        if ($extraH -gt 0 -or $extraV -gt 0) {
                            Invoke-Render ([int]($padH + ($extraH + 1) / 2)) ([int]($padV + ($extraV + 1) / 2))
                        }
                    }
                }
            } catch {
                [Console]::Error.WriteLine('Polacode: could not measure the image size; ratio adaptation skipped.')
            }
        }

        if ($Mode -eq 'preview') {
            $opened = $false
            $wincCmd = Get-Command 'winc' -ErrorAction SilentlyContinue
            if ($wincCmd) {
                try {
                    & winc $out 2>$null | Out-Null
                    if ($LASTEXITCODE -eq 0) { $opened = $true }
                } catch { }
            }
            if ($opened) {
                Write-Output "Preview opened in the Winc editor: $out"
            } else {
                try { Invoke-Item -LiteralPath $out } catch { }
                Write-Output "Preview updated: $out"
                Write-Output 'Tip: install the winc command (command palette: Shell command - Install winc command) to open previews inside the Winc editor.'
            }
        } else {
            try { Invoke-Item -LiteralPath $out } catch { }
            Write-Output "Saved: $out"
        }
    } finally {
        if ($tmp -and (Test-Path -LiteralPath $tmp)) { Remove-Item -LiteralPath $tmp -Force }
    }
    exit 0
}

# ---------------- silicon direct modes (kept for testing) ----------------
$lang = 'txt'
switch ($Mode) {
    'file' {
        if (-not $Source) { Fail 'Polacode: the current file is not saved yet.' }
        $rSrc = $Source
        $rLang = ''
    }
    'selection' {
        $tmp = [System.IO.Path]::GetTempFileName()
        $stdinText = [Console]::In.ReadToEnd()
        [System.IO.File]::WriteAllText($tmp, $stdinText, (New-Object System.Text.UTF8Encoding($false)))
        $rSrc = $tmp
        $rLang = Get-LangFromPath $Source
        if (-not $rLang) { $rLang = 'txt' }
    }
    default { Fail "Polacode: unknown mode '$Mode'." }
}

$out = Resolve-Output $outDir $name $saveAs

function Invoke-Render2([int]$padHoriz, [int]$padVert) {
    $siliconArgs = @()
    if ($rLang) { $siliconArgs += @('-l', $rLang) }
    $siliconArgs += $rSrc
    if ($theme) { $siliconArgs += @('--theme', $theme) }
    $siliconArgs += @('--pad-horiz', "$padHoriz", '--pad-vert', "$padVert")
    if ($transparent) {
        $siliconArgs += @('--background', '#fff0')
    } elseif ($bgColor) {
        $siliconArgs += @('--background', $bgColor)
    }
    if ($controls) { $siliconArgs += '--no-window-controls' }
    $siliconArgs += @('-o', $out)
    & silicon @siliconArgs
    if ($LASTEXITCODE -ne 0) { Fail "Polacode: silicon failed with exit code $LASTEXITCODE." }
}

Invoke-Render2 $padH $padV

$leaf = Split-Path -Leaf $out
if (-not $leaf.StartsWith('.')) {
    try { Invoke-Item -LiteralPath $out } catch { }
}
Write-Output "Saved: $out"
