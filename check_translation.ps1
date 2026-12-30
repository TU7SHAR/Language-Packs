<#
.SYNOPSIS
  Merges and checks one language's translation (src/<code>.json).

.DESCRIPTION
  If src/<code>.part*.json files exist, they are merged, in part order, into
  src/<code>.json (keys in the English order) and deleted afterwards.
  Then the translation is checked against source-en.json and
  placeholders.json:
    - exactly the same keys, none empty;
    - balanced braces;
    - every placeholder of the English message still present;
    - plural and select messages keep their structure and an "other" branch.
  The full ICU check runs later, when the app's maintainers build the packs.
  Exit code 0 when everything passes. Works in Windows PowerShell 5.1.

.EXAMPLE
  .\check_translation.ps1 -Code ta
#>
[CmdletBinding()]
param([Parameter(Mandatory = $true)][string]$Code)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Web.Extensions
$utf8 = New-Object System.Text.UTF8Encoding($false)
$ser = New-Object System.Web.Script.Serialization.JavaScriptSerializer
$ser.MaxJsonLength = 50MB
$here = $PSScriptRoot

function Read-Json([string]$path) {
    try { return $ser.DeserializeObject([IO.File]::ReadAllText($path, $utf8)) }
    catch { throw "$(Split-Path $path -Leaf) is not valid JSON: $($_.Exception.InnerException.Message) $($_.Exception.Message)" }
}

function Esc([string]$s) {
    $sb = New-Object Text.StringBuilder
    foreach ($ch in $s.ToCharArray()) {
        $n = [int]$ch
        if ($ch -eq '"') { [void]$sb.Append('\"') }
        elseif ($ch -eq '\') { [void]$sb.Append('\\') }
        elseif ($n -eq 10) { [void]$sb.Append('\n') }
        elseif ($n -eq 13) { }
        elseif ($n -eq 9) { [void]$sb.Append('\t') }
        elseif ($n -lt 32) { [void]$sb.Append(('\u{0:x4}' -f $n)) }
        else { [void]$sb.Append($ch) }
    }
    $sb.ToString()
}

$source = Read-Json (Join-Path $here 'source-en.json')
$keys = @($source.Keys)
$placeholders = Read-Json (Join-Path $here 'placeholders.json')
$srcDir = Join-Path $here 'src'
$target = Join-Path $srcDir "$Code.json"

# 1. Merge parts.
$parts = @(Get-ChildItem $srcDir -Filter "$Code.part*.json" -ErrorAction SilentlyContinue |
        Sort-Object { [int]([regex]::Match($_.Name, 'part(\d+)').Groups[1].Value) })
if ($parts.Count -gt 0) {
    $merged = @{}
    foreach ($p in $parts) {
        $obj = Read-Json $p.FullName
        foreach ($k in $obj.Keys) {
            if ($merged.ContainsKey($k)) { throw "Key '$k' is in more than one part ($($p.Name))." }
            $merged[$k] = [string]$obj[$k]
        }
    }
    if (Test-Path $target) {
        # Parts add to, and win over, an existing file.
        $old = Read-Json $target
        foreach ($k in $old.Keys) { if (-not $merged.ContainsKey($k)) { $merged[$k] = [string]$old[$k] } }
    }
    $lines = New-Object 'System.Collections.Generic.List[string]'
    foreach ($k in $keys) { if ($merged.ContainsKey($k)) { $lines.Add('  "' + $k + '": "' + (Esc $merged[$k]) + '"') } }
    foreach ($k in $merged.Keys) { if (-not $source.ContainsKey($k)) { $lines.Add('  "' + $k + '": "' + (Esc $merged[$k]) + '"') } }
    [IO.File]::WriteAllText($target, "{`n" + ($lines -join ",`n") + "`n}`n", $utf8)
    $null = Read-Json $target
    foreach ($p in $parts) { Remove-Item $p.FullName }
    Write-Host "Merged $($parts.Count) parts into src/$Code.json"
}
if (-not (Test-Path $target)) { throw "No src/$Code.json and no parts to merge." }

# 2. Check.
$t = Read-Json $target
$problems = New-Object 'System.Collections.Generic.List[string]'
foreach ($k in $keys) {
    if (-not $t.ContainsKey($k)) { $problems.Add("missing key: $k"); continue }
    $v = [string]$t[$k]
    $e = [string]$source[$k]
    if ([string]::IsNullOrWhiteSpace($v)) { $problems.Add("empty: $k"); continue }
    $depth = 0; $bad = $false
    foreach ($ch in $v.ToCharArray()) { if ($ch -eq '{') { $depth++ } elseif ($ch -eq '}') { $depth--; if ($depth -lt 0) { $bad = $true } } }
    if ($bad -or $depth -ne 0) { $problems.Add("unbalanced braces: $k"); continue }
    if ($placeholders.ContainsKey($k)) {
        foreach ($name in $placeholders[$k]) {
            if ($v -notmatch ('\{\s*' + [regex]::Escape($name) + '\s*[,}]')) { $problems.Add("placeholder {$name} missing: $k") }
        }
    }
    foreach ($kind in 'plural', 'select') {
        if ($e -match (',\s*' + $kind + '\s*,')) {
            if ($v -notmatch (',\s*' + $kind + '\s*,')) { $problems.Add("$kind structure lost: $k") }
            elseif ($v -notmatch 'other\s*\{') { $problems.Add("no 'other' branch: $k") }
        }
    }
}
foreach ($k in $t.Keys) { if (-not $source.ContainsKey($k)) { $problems.Add("unknown key: $k") } }

if ($problems.Count -eq 0) {
    Write-Host "OK: src/$Code.json has all $($keys.Count) keys."
    exit 0
}
Write-Host "$($problems.Count) problems in src/$Code.json:"
$problems | ForEach-Object { Write-Host "  $_" }
exit 1
