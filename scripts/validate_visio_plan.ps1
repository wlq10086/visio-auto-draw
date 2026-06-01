param(
    [Parameter(Mandatory = $true)]
    [string]$PlanPath,

    [switch]$Strict
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $PlanPath)) {
    throw "Plan file not found: $PlanPath"
}

$issues = New-Object System.Collections.Generic.List[string]
$warnings = New-Object System.Collections.Generic.List[string]

function Add-Issue([string]$message) { $script:issues.Add($message) | Out-Null }
function Add-Warning([string]$message) { $script:warnings.Add($message) | Out-Null }

function Has-Prop($obj, [string]$name) {
    return $null -ne $obj -and $null -ne $obj.PSObject.Properties[$name]
}

function Is-Number($value) {
    if ($null -eq $value) { return $false }
    try { [double]$value | Out-Null; return $true } catch { return $false }
}

function Test-RectFields($shape, [string]$path) {
    foreach ($name in @("x1", "y1", "x2", "y2")) {
        if (-not (Has-Prop $shape $name)) {
            Add-Issue "$path missing coordinate field $name"
        } elseif (-not (Is-Number $shape.$name)) {
            Add-Issue "$path coordinate field $name is not numeric"
        }
    }

    if ((Has-Prop $shape "x1") -and (Has-Prop $shape "x2") -and (Is-Number $shape.x1) -and (Is-Number $shape.x2)) {
        if ([double]$shape.x2 -le [double]$shape.x1) { Add-Issue "$path x2 must be greater than x1" }
    }
    if ((Has-Prop $shape "y1") -and (Has-Prop $shape "y2") -and (Is-Number $shape.y1) -and (Is-Number $shape.y2)) {
        if ([double]$shape.y2 -le [double]$shape.y1) { Add-Issue "$path y2 must be greater than y1" }
    }
}

function Test-LineFields($shape, [string]$path) {
    foreach ($name in @("x1", "y1", "x2", "y2")) {
        if (-not (Has-Prop $shape $name)) {
            Add-Issue "$path missing coordinate field $name"
        } elseif (-not (Is-Number $shape.$name)) {
            Add-Issue "$path coordinate field $name is not numeric"
        }
    }
}

function Test-PointArray($points, [string]$path) {
    if ($null -eq $points -or @($points).Count -lt 2) {
        Add-Issue "$path points requires at least two points"
        return
    }

    $i = 0
    foreach ($point in @($points)) {
        $values = @($point)
        if ($values.Count -ne 2 -or -not (Is-Number $values[0]) -or -not (Is-Number $values[1])) {
            Add-Issue "$path points[$i] must be an array of two numbers"
        }
        $i++
    }
}

function Test-Style($style, [string]$path) {
    if ($null -eq $style) { return }
    foreach ($name in @("weight", "rounding", "fontSize", "textMarginPx")) {
        if ((Has-Prop $style $name) -and -not (Is-Number $style.$name)) {
            Add-Issue "$path.style.$name must be numeric"
        }
    }
    foreach ($name in @("dash", "noFill", "noLine", "bold", "italic")) {
        if ((Has-Prop $style $name) -and ($style.$name -isnot [bool])) {
            Add-Issue "$path.style.$name must be boolean"
        }
    }
    if ((Has-Prop $style "align") -and (@(0, 1, 2) -notcontains [int]$style.align)) {
        Add-Issue "$path.style.align must be 0, 1, or 2"
    }
    if ((Has-Prop $style "verticalAlign") -and (@(0, 1, 2) -notcontains [int]$style.verticalAlign)) {
        Add-Issue "$path.style.verticalAlign must be 0, 1, or 2"
    }
}

function Test-Shape($shape, [string]$path) {
    if (-not (Has-Prop $shape "type")) {
        Add-Issue "$path missing type"
        return
    }
    if (-not (Has-Prop $shape "id")) {
        Add-Warning "$path missing id; update mode will use an order-based fallback name"
    }

    $type = "$($shape.type)".ToLowerInvariant()
    $supported = @("rect", "roundedrect", "text", "oval", "image", "line", "polyline", "group")
    if ($supported -notcontains $type) {
        Add-Issue "$path unsupported shape type: $($shape.type)"
        return
    }

    if (Has-Prop $shape "style") { Test-Style $shape.style $path }

    if (@("rect", "roundedrect", "text", "oval", "image") -contains $type) {
        Test-RectFields $shape $path
    }

    if ($type -eq "image") {
        if (-not (Has-Prop $shape "path")) {
            Add-Issue "$path image missing path"
        } elseif (-not (Test-Path -LiteralPath ([string]$shape.path))) {
            Add-Warning "$path image.path does not exist: $($shape.path)"
        }
    }

    if ($type -eq "line") {
        Test-LineFields $shape $path
    }

    if ($type -eq "polyline") {
        if (-not (Has-Prop $shape "points")) { Add-Issue "$path polyline missing points" }
        else { Test-PointArray $shape.points $path }
    }

    if ((Has-Prop $shape "arrow") -and (@("none", "begin", "end", "both") -notcontains "$($shape.arrow)")) {
        Add-Issue "$path arrow must be none, begin, end, or both"
    }

    if ($type -eq "group") {
        if (-not (Has-Prop $shape "children") -or @($shape.children).Count -eq 0) {
            Add-Issue "$path group requires children"
        } else {
            $i = 0
            foreach ($child in @($shape.children)) {
                Test-Shape $child "$path.children[$i]"
                $i++
            }
        }
    }
}

try {
    $plan = Get-Content -LiteralPath $PlanPath -Raw -Encoding UTF8 | ConvertFrom-Json
} catch {
    throw "JSON parse failed: $($_.Exception.Message)"
}

if (-not (Has-Prop $plan "page")) {
    Add-Issue "missing page"
} else {
    foreach ($name in @("widthPx", "heightPx")) {
        if (-not (Has-Prop $plan.page $name)) {
            Add-Issue "page missing $name"
        } elseif (-not (Is-Number $plan.page.$name)) {
            Add-Issue "page.$name must be numeric"
        } elseif ([double]$plan.page.$name -le 0) {
            Add-Issue "page.$name must be greater than 0"
        }
    }
    if ((Has-Prop $plan.page "scalePxPerInch") -and ([double]$plan.page.scalePxPerInch -le 0)) {
        Add-Issue "page.scalePxPerInch must be greater than 0"
    }
}

if (-not (Has-Prop $plan "shapes") -or @($plan.shapes).Count -eq 0) {
    Add-Issue "missing shapes or shapes is empty"
} else {
    $i = 0
    foreach ($shape in @($plan.shapes)) {
        Test-Shape $shape "shapes[$i]"
        $i++
    }
}

if ((Has-Prop $plan "referenceImage") -and $plan.referenceImage -and -not (Test-Path -LiteralPath ([string]$plan.referenceImage))) {
    Add-Warning "referenceImage does not exist: $($plan.referenceImage)"
}

$result = [ordered]@{
    valid = ($issues.Count -eq 0 -and (-not $Strict -or $warnings.Count -eq 0))
    issues = @($issues)
    warnings = @($warnings)
}

$result | ConvertTo-Json -Depth 8

if (-not $result.valid) { exit 1 }
