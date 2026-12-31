# pkg-config shim per il configure di ffmpeg (Windows, nessuna install vera).
# Restituisce flag fissi per i pacchetti richiesti dal configure minimal.
# Works both in scripts/ (parent = repo root) and as the repo-root copy that
# build-windows.cmd stages next to pc.cmd (there $PSScriptRoot IS the root).
$root = $PSScriptRoot
if (-not (Test-Path (Join-Path $root "pref"))) { $root = Split-Path $root -Parent }
$pref = Join-Path $root "pref"
$vc = Join-Path $root "vcpkg\installed\x64-windows-static"
$args = $args | Where-Object { $_ -ne "" }
if ($args -contains "--exists" -or $args -contains "--print-errors" -or $args -contains "--modversion" -or $args -contains "--version") {
    exit 0
}
$pkg = $args[-1]
switch ($pkg) {
    "SvtAv1Enc" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include/svt-av1" }
        elseif ($args -contains "--libs") { Write-Output "$($Matches[1]) msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/include" }
    }
    "dav1d" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include" }
        elseif ($args -contains "--libs") { Write-Output "$($Matches[1]) msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/include" }
    }
    "libvmaf" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include/libvmaf" }
        elseif ($args -contains "--libs") { Write-Output "$($Matches[1]) msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/include" }
    }
    "zimg" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include" }
        elseif ($args -contains "--libs") { Write-Output "$($Matches[1]) msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/include" }
    }
    "x264" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include" }
        elseif ($args -contains "--libs") { Write-Output "$($Matches[1]) msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/include" }
    }
    "libbluray" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include" }
        elseif ($args -contains "--libs") { Write-Output "$($Matches[1]) msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/include" }
    }
    "aom" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include" }
        elseif ($args -contains "--libs") { Write-Output "$($Matches[1]) msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/include" }
    }
    "libass" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include -I$pref/../vcpkg/installed/x64-windows-static/include -I$pref/../vcpkg/installed/x64-windows-static/include/harfbuzz -I$pref/../vcpkg/installed/x64-windows-static/include/freetype2" }
        elseif ($args -contains "--libs") { Write-Output "$($Matches[1]) msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/../vcpkg/installed/x64-windows-static/include" }
    }    "zlib" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include" }
        elseif ($args -contains "--libs") { Write-Output "$($Matches[1]) msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/include" }
    }
    default { exit 1 }
}
exit 0


