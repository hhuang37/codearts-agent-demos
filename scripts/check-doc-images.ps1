#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Verifies that a translated document keeps every screenshot of its source document.

.DESCRIPTION
    Enforces CONSTITUTION.md Article 1 and Article 4:
      1. No local absolute paths (e.g. C:\Users\...\typora-user-images\...) in either document.
      2. Every referenced image file exists on disk.
      3. Both documents reference the same number of images, unless -AllowExtraInTranslation is set.
      4. Both documents reference the images in the same order.

.PARAMETER Source
    The source document (Chinese, source of truth).

.PARAMETER Translation
    The translated document that must keep the same screenshots.

.PARAMETER ImagesDir
    Directory the relative image paths of the translation are resolved against.
    Defaults to the directory of the translation.

.PARAMETER AllowExtraInTranslation
    Allows the translation to reference images the source does not have (for example a
    summary figure at the top of a published README). The source images must still all
    appear, in the same relative order.

.EXAMPLE
    powershell -File .\scripts\check-doc-images.ps1 `
      -Source "..\成品文档\SDLC_start_from_scratch_整理版.md" `
      -Translation ".\fastcrm-sdlc\README.md" -AllowExtraInTranslation
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Source,
    [Parameter(Mandatory = $true)][string]$Translation,
    [string]$ImagesDir,
    [switch]$AllowExtraInTranslation
)

$ErrorActionPreference = 'Stop'
$failures = New-Object System.Collections.Generic.List[string]

function Get-ImageRefs {
    param([string]$Path)

    if (-not (Test-Path -LiteralPath $Path)) {
        throw "Document not found: $Path"
    }

    $text = Get-Content -LiteralPath $Path -Raw -Encoding UTF8
    $pattern = '!\[[^\]]*\]\(\s*(?<target>[^)\s]+)(?:\s+"[^"]*")?\s*\)'
    $refs = New-Object System.Collections.Generic.List[string]

    foreach ($match in [regex]::Matches($text, $pattern)) {
        $refs.Add($match.Groups['target'].Value)
    }

    return $refs
}

function Get-ImageName {
    param([string]$Ref)

    $name = ($Ref -split '[\\/]')[-1]

    # Language variants of the same figure keep the same slot:
    # 00-fastcrm-req-flow.svg and 00-fastcrm-req-flow-en.svg compare as equal.
    return ($name -replace '[-_](en|zh|zh-CN|cn)(?=\.[A-Za-z0-9]+$)', '')
}

$sourceRefs = Get-ImageRefs -Path $Source
$translationRefs = Get-ImageRefs -Path $Translation
$resolvedImagesDir = if ($ImagesDir) { $ImagesDir } else { Split-Path -Parent (Resolve-Path -LiteralPath $Translation) }

Write-Host 'Documents checked'
Write-Host "  source      : $Source ($($sourceRefs.Count) images)"
Write-Host "  translation : $Translation ($($translationRefs.Count) images)"
Write-Host "  images dir  : $resolvedImagesDir"
Write-Host ''

# 1. No local absolute paths.
foreach ($pair in @(@{ Label = 'source'; Refs = $sourceRefs }, @{ Label = 'translation'; Refs = $translationRefs })) {
    foreach ($ref in $pair.Refs) {
        if ($ref -match '^[A-Za-z]:[\\/]' -or $ref -match '^\\\\\\\\' -or $ref -match 'typora-user-images') {
            $failures.Add("$($pair.Label): local absolute path reference -> $ref")
        }
    }
}

# 2. Every translated image exists next to the document.
if (-not (Test-Path -LiteralPath $resolvedImagesDir)) {
    $failures.Add("images directory not found: $resolvedImagesDir")
}
else {
    $missing = New-Object System.Collections.Generic.List[string]

    foreach ($ref in $translationRefs) {
        if ($ref -match '^https?://') {
            continue
        }

        $candidate = if ($ImagesDir) {
            Join-Path $ImagesDir (($ref -split '[\\/]')[-1])
        }
        else {
            $relative = ($ref -replace '^\./', '') -replace '/', [IO.Path]::DirectorySeparatorChar
            Join-Path (Split-Path -Parent (Resolve-Path -LiteralPath $Translation)) $relative
        }

        if (-not (Test-Path -LiteralPath $candidate)) {
            $missing.Add($ref)
        }
    }

    if ($missing.Count -eq 1) {
        $failures.Add("translation: missing image file -> $($missing[0])")
    }
    elseif ($missing.Count -gt 1) {
        $failures.Add("translation: $($missing.Count) image files missing next to the document, first -> $($missing[0])")
    }
}

# 3. Same image count.
if ($AllowExtraInTranslation) {
    if ($translationRefs.Count -lt $sourceRefs.Count) {
        $failures.Add("image count dropped: source $($sourceRefs.Count), translation $($translationRefs.Count). CONSTITUTION.md Article 1.2 forbids dropping screenshots.")
    }
}
elseif ($sourceRefs.Count -ne $translationRefs.Count) {
    $failures.Add("image count differs: source $($sourceRefs.Count), translation $($translationRefs.Count). CONSTITUTION.md Article 1.2 forbids dropping or adding screenshots.")
}

# 4. Same image order (a subsequence match when the translation may add images).
$sourceNames = @($sourceRefs | ForEach-Object { Get-ImageName $_ })
$translationNames = @($translationRefs | ForEach-Object { Get-ImageName $_ })

if ($AllowExtraInTranslation) {
    $cursor = 0
    foreach ($name in $sourceNames) {
        $found = -1
        for ($j = $cursor; $j -lt $translationNames.Count; $j++) {
            if ($translationNames[$j] -eq $name) { $found = $j; break }
        }

        if ($found -lt 0) {
            $failures.Add("image '$name' is missing from the translation, or appears in a different order.")
            break
        }

        $cursor = $found + 1
    }
}
else {
    $max = [Math]::Max($sourceNames.Count, $translationNames.Count)

    for ($i = 0; $i -lt $max; $i++) {
        $left = if ($i -lt $sourceNames.Count) { $sourceNames[$i] } else { '<none>' }
        $right = if ($i -lt $translationNames.Count) { $translationNames[$i] } else { '<none>' }

        if ($left -ne $right) {
            $failures.Add("image order differs at position $($i + 1): source '$left', translation '$right'.")
            break
        }
    }
}

if ($failures.Count -eq 0) {
    Write-Host 'PASS - every screenshot is preserved, in order, and committed.' -ForegroundColor Green
    exit 0
}

Write-Host 'FAIL' -ForegroundColor Red
foreach ($failure in $failures) {
    Write-Host "  - $failure" -ForegroundColor Red
}

exit 1
