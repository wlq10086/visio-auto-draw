param(
    [Parameter(Mandatory = $true)]
    [string]$PlanPath,

    [Parameter(Mandatory = $true)]
    [string]$OutVsdx,

    [string]$OutEmf = "",
    [switch]$Visible,
    [switch]$KeepVisioOpen,
    [switch]$CloseWhenDone,
    [switch]$UpdateExisting,
    [switch]$DeleteMissing
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $PlanPath)) {
    throw "Plan file not found: $PlanPath"
}

$planFullPath = [System.IO.Path]::GetFullPath((Resolve-Path -LiteralPath $PlanPath).Path)
$script:planDir = Split-Path -Parent $planFullPath
$outFullPath = [System.IO.Path]::GetFullPath($OutVsdx)
$outDir = Split-Path -Parent $outFullPath
if ($outDir) { New-Item -ItemType Directory -Force -Path $outDir | Out-Null }

$emfFullPath = ""
if ($OutEmf) {
    $emfFullPath = [System.IO.Path]::GetFullPath($OutEmf)
    $emfDir = Split-Path -Parent $emfFullPath
    if ($emfDir) { New-Item -ItemType Directory -Force -Path $emfDir | Out-Null }
}

function Resolve-PlanRelativePath([string]$path) {
    if ([string]::IsNullOrWhiteSpace($path)) { return $path }
    if ([System.IO.Path]::IsPathRooted($path)) { return [System.IO.Path]::GetFullPath($path) }
    return [System.IO.Path]::GetFullPath((Join-Path $script:planDir $path))
}

function Test-OutputWritable([string]$path) {
    if ([string]::IsNullOrWhiteSpace($path)) { return }
    $dir = Split-Path -Parent $path
    if ($dir -and -not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }
    if (Test-Path -LiteralPath $path) {
        $stream = $null
        try {
            $stream = [System.IO.File]::Open($path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
        } catch {
            throw "Output file is locked or not writable before Visio starts: $path. Close the file in Visio or choose a new output path."
        } finally {
            if ($stream -ne $null) { $stream.Dispose() }
        }
    } else {
        $probe = Join-Path $dir (".write-test-" + [System.Guid]::NewGuid().ToString("N") + ".tmp")
        try {
            [System.IO.File]::WriteAllText($probe, "ok")
        } catch {
            throw "Output directory is not writable before Visio starts: $dir"
        } finally {
            if (Test-Path -LiteralPath $probe) { Remove-Item -LiteralPath $probe -Force }
        }
    }
}

$plan = Get-Content -LiteralPath $planFullPath -Raw -Encoding UTF8 | ConvertFrom-Json
$mutexName = "Local\codex-visio-replica-" + ([Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($outFullPath))).TrimEnd("=").Replace("/", "_").Replace("+", "-")
$script:mutex = New-Object System.Threading.Mutex($false, $mutexName)
if (-not $script:mutex.WaitOne(0)) {
    throw "Another Visio generation is already running for this output file: $outFullPath"
}
Test-OutputWritable $outFullPath
if ($emfFullPath) { Test-OutputWritable $emfFullPath }

$script:page = $null
$script:pageHeightPx = [double]($plan.page.heightPx)
$script:scale = if ($plan.page.scalePxPerInch) { [double]$plan.page.scalePxPerInch } else { 100.0 }
$script:touchedShapeNames = @{}

function X([double]$px) { $px / $script:scale }
function Y([double]$py) { ($script:pageHeightPx - $py) / $script:scale }
function Cell($shape, [string]$cell, [string]$formula) { try { $shape.CellsU($cell).FormulaU = $formula } catch { } }

function Get-PlanShapeName([string]$id) {
    if ([string]::IsNullOrWhiteSpace($id)) { throw "Shape id is required for update-safe generation." }
    $safe = [regex]::Replace($id, "[^A-Za-z0-9_]", "_")
    if ($safe.Length -gt 90) { $safe = $safe.Substring(0, 90) }
    return "plan_$safe"
}

function Mark-Shape($shape, [string]$name) {
    if ($null -eq $shape -or [string]::IsNullOrWhiteSpace($name)) { return }
    try { $shape.NameU = $name } catch { try { $shape.Name = $name } catch { } }
    $script:touchedShapeNames[$name] = $true
}

function Find-ShapeByName([string]$name) {
    if ([string]::IsNullOrWhiteSpace($name) -or $null -eq $script:page) { return $null }
    foreach ($shape in @($script:page.Shapes)) {
        try {
            if ($shape.NameU -eq $name -or $shape.Name -eq $name) { return $shape }
        } catch { }
    }
    return $null
}

function Find-PageByName($doc, [string]$name) {
    if ($null -eq $doc -or [string]::IsNullOrWhiteSpace($name)) { return $null }
    foreach ($page in @($doc.Pages)) {
        try {
            if ($page.Name -eq $name -or $page.NameU -eq $name) { return $page }
        } catch { }
    }
    return $null
}

function Set-RectGeometry($shape, $item) {
    $width = ([double]$item.x2 - [double]$item.x1) / $script:scale
    $height = ([double]$item.y2 - [double]$item.y1) / $script:scale
    $pinX = ([double]$item.x1 / $script:scale) + ($width / 2)
    $pinY = (Y $item.y2) + ($height / 2)
    Cell $shape "PinX" "$pinX in"
    Cell $shape "PinY" "$pinY in"
    Cell $shape "Width" "$width in"
    Cell $shape "Height" "$height in"
}

function Set-LineGeometry($shape, [double]$x1, [double]$y1, [double]$x2, [double]$y2) {
    Cell $shape "BeginX" "$(X $x1) in"
    Cell $shape "BeginY" "$(Y $y1) in"
    Cell $shape "EndX" "$(X $x2) in"
    Cell $shape "EndY" "$(Y $y2) in"
}

function Style-Shape($shape, $style) {
    if ($null -eq $style) { $style = [pscustomobject]@{} }

    $fill = if ($style.fill) { $style.fill } else { "RGB(255,255,255)" }
    $line = if ($style.line) { $style.line } else { "RGB(35,35,35)" }
    $weight = if ($style.weight) { [double]$style.weight } else { 1.0 }
    $dash = [bool]$style.dash
    $noFill = [bool]$style.noFill
    $noLine = [bool]$style.noLine

    if ($noFill) {
        Cell $shape "FillPattern" "0"
    } else {
        Cell $shape "FillPattern" "1"
        Cell $shape "FillForegnd" $fill
    }

    if ($noLine) {
        Cell $shape "LinePattern" "0"
    } else {
        Cell $shape "LinePattern" $(if ($dash) { "2" } else { "1" })
        Cell $shape "LineColor" $line
        Cell $shape "LineWeight" "$weight pt"
    }

    if ($style.rounding) { Cell $shape "Rounding" "$([double]$style.rounding) in" }
}

function Style-Text($shape, $style) {
    if ($null -eq $style) { $style = [pscustomobject]@{} }

    $font = if ($style.fontSize) { [double]$style.fontSize } else { 8.0 }
    $color = if ($style.textColor) { $style.textColor } else { "RGB(40,40,40)" }
    $bold = [bool]$style.bold
    $italic = [bool]$style.italic
    $align = if ($null -ne $style.align) { [int]$style.align } else { 1 }
    $verticalAlign = if ($null -ne $style.verticalAlign) { [int]$style.verticalAlign } else { 1 }
    $margin = if ($style.textMarginPx) { [double]$style.textMarginPx / $script:scale } else { 0.03 }

    Cell $shape "Char.Size" "$font pt"
    Cell $shape "Char.Color" $color
    Cell $shape "Char.Style" $(if ($bold) { "1" } elseif ($italic) { "2" } else { "0" })
    if ($style.fontFace) { Cell $shape "Char.Font" "`"$($style.fontFace)`"" }
    Cell $shape "Para.HorzAlign" "$align"
    Cell $shape "VerticalAlign" "$verticalAlign"
    Cell $shape "TxtWidth" "Width-$($margin * 2) in"
    Cell $shape "TxtHeight" "Height-$($margin * 2) in"
    Cell $shape "LeftMargin" "$margin in"
    Cell $shape "RightMargin" "$margin in"
    Cell $shape "TopMargin" "$margin in"
    Cell $shape "BottomMargin" "$margin in"
}

function Set-Arrow($shape, $arrow) {
    $value = if ($arrow) { "$arrow" } else { "end" }
    if ($value -eq "none") { return }
    if ($value -eq "end" -or $value -eq "both") { Cell $shape "EndArrow" "13" }
    if ($value -eq "begin" -or $value -eq "both") { Cell $shape "BeginArrow" "13" }
}

function Add-NoFillNoLine($style) {
    if ($null -eq $style) { $style = [pscustomobject]@{} }
    $style | Add-Member -NotePropertyName noFill -NotePropertyValue $true -Force
    $style | Add-Member -NotePropertyName noLine -NotePropertyValue $true -Force
    return $style
}

function Draw-Box($item, [bool]$TextOnly, [string]$shapeName) {
    $style = if ($item.style) { $item.style } else { [pscustomobject]@{} }
    if ($TextOnly) { $style = Add-NoFillNoLine $style }

    $shape = if ($UpdateExisting) { Find-ShapeByName $shapeName } else { $null }
    if ($null -eq $shape) {
        $shape = $script:page.DrawRectangle((X $item.x1), (Y $item.y2), (X $item.x2), (Y $item.y1))
    } else {
        Set-RectGeometry $shape $item
    }
    Mark-Shape $shape $shapeName
    Style-Shape $shape $style
    $shape.Text = if ($null -ne $item.text) { [string]$item.text } else { "" }
    Style-Text $shape $style
}

function Draw-Image($item, [string]$shapeName) {
    $path = Resolve-PlanRelativePath ([string]$item.path)
    if (-not (Test-Path -LiteralPath $path)) {
        throw "image file not found: $path"
    }

    $shape = if ($UpdateExisting) { Find-ShapeByName $shapeName } else { $null }
    if ($null -eq $shape) { $shape = $script:page.Import($path) }
    Mark-Shape $shape $shapeName
    Set-RectGeometry $shape $item
}

function Draw-Shape($item, [string]$fallbackId) {
    $type = "$($item.type)".ToLowerInvariant()
    $style = if ($item.style) { $item.style } else { [pscustomobject]@{} }
    $text = if ($null -ne $item.text) { [string]$item.text } else { "" }
    $shapeId = if ($item.id) { [string]$item.id } else { $fallbackId }
    $shapeName = Get-PlanShapeName $shapeId

    if ($type -eq "group") {
        $i = 0
        foreach ($child in @($item.children)) {
            Draw-Shape $child "$shapeId`_child_$i"
            $i++
        }
        return
    }

    if ($type -eq "rect") {
        Draw-Box $item $false $shapeName
        return
    }

    if ($type -eq "roundedrect") {
        if (-not $style.rounding) { $style | Add-Member -NotePropertyName rounding -NotePropertyValue 0.06 -Force }
        Draw-Box $item $false $shapeName
        return
    }

    if ($type -eq "text") {
        Draw-Box $item $true $shapeName
        return
    }

    if ($type -eq "oval") {
        $shape = if ($UpdateExisting) { Find-ShapeByName $shapeName } else { $null }
        if ($null -eq $shape) {
            $shape = $script:page.DrawOval((X $item.x1), (Y $item.y2), (X $item.x2), (Y $item.y1))
        } else {
            Set-RectGeometry $shape $item
        }
        Mark-Shape $shape $shapeName
        Style-Shape $shape $style
        $shape.Text = $text
        Style-Text $shape $style
        return
    }

    if ($type -eq "image") {
        Draw-Image $item $shapeName
        return
    }

    if ($type -eq "line") {
        $style = Add-NoFillNoLine $style
        $shape = if ($UpdateExisting) { Find-ShapeByName $shapeName } else { $null }
        if ($null -eq $shape) {
            $shape = $script:page.DrawLine((X $item.x1), (Y $item.y1), (X $item.x2), (Y $item.y2))
        } else {
            Set-LineGeometry $shape ([double]$item.x1) ([double]$item.y1) ([double]$item.x2) ([double]$item.y2)
        }
        Mark-Shape $shape $shapeName
        $style.noLine = $false
        Style-Shape $shape $style
        Set-Arrow $shape $item.arrow
        return
    }

    if ($type -eq "polyline") {
        $points = @($item.points)
        for ($i = 0; $i -lt ($points.Count - 1); $i++) {
            $p1 = $points[$i]
            $p2 = $points[$i + 1]
            $lineStyle = Add-NoFillNoLine $style
            $segmentName = Get-PlanShapeName "$shapeId`_seg_$i"
            $shape = if ($UpdateExisting) { Find-ShapeByName $segmentName } else { $null }
            if ($null -eq $shape) {
                $shape = $script:page.DrawLine((X $p1[0]), (Y $p1[1]), (X $p2[0]), (Y $p2[1]))
            } else {
                Set-LineGeometry $shape ([double]$p1[0]) ([double]$p1[1]) ([double]$p2[0]) ([double]$p2[1])
            }
            Mark-Shape $shape $segmentName
            $lineStyle.noLine = $false
            Style-Shape $shape $lineStyle
            if ($i -eq ($points.Count - 2)) { Set-Arrow $shape $item.arrow }
        }
        return
    }

    throw "Unsupported shape type: $type"
}

function Invoke-ComRetry([scriptblock]$Action, [int]$Attempts = 10, [int]$BaseDelayMs = 500) {
    for ($i = 1; $i -le $Attempts; $i++) {
        try { return & $Action } catch {
            if ($i -eq $Attempts) { throw }
            Start-Sleep -Milliseconds ($BaseDelayMs * $i)
        }
    }
}

function New-VisioApplication {
    for ($i = 1; $i -le 5; $i++) {
        $app = $null
        try {
            $app = New-Object -ComObject Visio.Application
            Start-Sleep -Seconds 4
            return $app
        } catch {
            if ($app -ne $null) { try { $app.Quit() } catch { } }
            if ($i -eq 5) {
                throw "Unable to start Visio through COM automation. Close blank Visio windows, wait a few seconds, and retry. Original error: $($_.Exception.Message)"
            }
            Start-Sleep -Seconds (2 * $i)
        }
    }
}

function Remove-MissingPlanShapes {
    if (-not $DeleteMissing) { return }
    $toDelete = @()
    foreach ($shape in @($script:page.Shapes)) {
        try {
            if ($shape.NameU -like "plan_*" -and -not $script:touchedShapeNames.ContainsKey($shape.NameU)) {
                $toDelete += $shape
            }
        } catch { }
    }
    foreach ($shape in $toDelete) {
        try { $shape.Delete() } catch { }
    }
}

$script:visio = $null
$doc = $null
$shouldKeepVisioOpen = $KeepVisioOpen -or ($Visible -and -not $CloseWhenDone)
try {
    $script:visio = New-VisioApplication
    if ($Visible) { Invoke-ComRetry { $script:visio.Visible = $true } | Out-Null }
    try { Invoke-ComRetry { $script:visio.AlertResponse = 7 } | Out-Null } catch { }

    if ($UpdateExisting -and (Test-Path -LiteralPath $outFullPath)) {
        $doc = Invoke-ComRetry { $script:visio.Documents.Open($outFullPath) }
    } else {
        $doc = Invoke-ComRetry { $script:visio.Documents.Add("") }
    }

    $targetPageName = if ($plan.page.name) { [string]$plan.page.name } else { "Visio Replica" }
    if ($UpdateExisting) {
        $script:page = Find-PageByName $doc $targetPageName
        if ($null -eq $script:page) { $script:page = $doc.Pages.Item(1) }
    } else {
        $script:page = $script:visio.ActivePage
    }
    $script:page.Name = $targetPageName
    $script:page.PageSheet.CellsU("PageWidth").FormulaU = "$([double]$plan.page.widthPx / $script:scale) in"
    $script:page.PageSheet.CellsU("PageHeight").FormulaU = "$([double]$plan.page.heightPx / $script:scale) in"

    $shapeIndex = 0
    foreach ($shape in @($plan.shapes)) {
        Draw-Shape $shape "shape_$shapeIndex"
        $shapeIndex++
    }
    Remove-MissingPlanShapes

    if ($plan.referenceImage) {
        $refPath = Resolve-PlanRelativePath ([string]$plan.referenceImage)
        if (Test-Path -LiteralPath $refPath) {
            $refPage = Find-PageByName $doc "Reference"
            if ($null -eq $refPage) {
                $refPage = $doc.Pages.Add()
                $refPage.Name = "Reference"
                $refPage.PageSheet.CellsU("PageWidth").FormulaU = "$([double]$plan.page.widthPx / $script:scale) in"
                $refPage.PageSheet.CellsU("PageHeight").FormulaU = "$([double]$plan.page.heightPx / $script:scale) in"
                $pic = $refPage.Import($refPath)
                $pic.CellsU("PinX").FormulaU = "$([double]$plan.page.widthPx / $script:scale / 2) in"
                $pic.CellsU("PinY").FormulaU = "$([double]$plan.page.heightPx / $script:scale / 2) in"
                $pic.CellsU("Width").FormulaU = "$([double]$plan.page.widthPx / $script:scale) in"
                $pic.CellsU("Height").FormulaU = "$([double]$plan.page.heightPx / $script:scale) in"
            }
        }
    }

    $doc.SaveAs($outFullPath)
    if ($emfFullPath) { $script:page.Export($emfFullPath) }
    [pscustomobject]@{
        vsdx = $outFullPath
        emf = $emfFullPath
        pages = $doc.Pages.Count
        updateExisting = [bool]$UpdateExisting
    } | ConvertTo-Json -Depth 3
}
finally {
    if ($doc -ne $null) { try { $doc.Saved = $true } catch { } }
    if ($script:visio -ne $null -and -not $shouldKeepVisioOpen) { try { $script:visio.Quit() } catch { } }
    if ($script:mutex -ne $null) {
        try { $script:mutex.ReleaseMutex() } catch { }
        try { $script:mutex.Dispose() } catch { }
    }
}
