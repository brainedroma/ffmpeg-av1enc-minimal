# pkg-config shim per il configure di ffmpeg (Windows, nessuna install vera).
# Restituisce flag fissi per i pacchetti richiesti dal configure minimal.
# Works both in scripts/ (parent = repo root) and as the repo-root copy that
# build-windows.cmd stages next to pc.cmd (there $PSScriptRoot IS the root).
$root = $PSScriptRoot
if (-not (Test-Path (Join-Path $root "pref"))) { $root = Split-Path $root -Parent }
$pref = (Join-Path $root "pref") -replace '\\', '/'
$vc = Join-Path $root "vcpkg\installed\x64-windows-static-md"
$args = $args | Where-Object { $_ -ne "" }
if ($args -contains "--exists" -or $args -contains "--print-errors" -or $args -contains "--modversion" -or $args -contains "--version") {
    exit 0
}
$pkg = $args[-1]
switch ($pkg) {
    "SvtAv1Enc" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include/svt-av1" }
        elseif ($args -contains "--libs") { Write-Output "$pref/lib/SvtAv1Enc.lib msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/include" }
    }
    "dav1d" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include" }
        elseif ($args -contains "--libs") { Write-Output "$pref/lib/dav1d.lib msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/include" }
    }
    "libvmaf" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include/libvmaf" }
        elseif ($args -contains "--libs") { Write-Output "$pref/lib/libvmaf.lib $pref/lib/zimg.lib $pref/lib/libpthreadVC3.a msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/include" }
    }
    "zimg" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include" }
        elseif ($args -contains "--libs") { Write-Output "$pref/lib/zimg.lib msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/include" }
    }
    "x264" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include" }
        elseif ($args -contains "--libs") { Write-Output "$pref/lib/libx264.lib msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/include" }
    }
    "libbluray" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include" }
        elseif ($args -contains "--libs") { Write-Output "$pref/lib/libbluray.lib $pref/lib/libudfread.lib advapi32.lib shell32.lib msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/include" }
    }
    "aom" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include" }
        elseif ($args -contains "--libs") { Write-Output "$pref/lib/aom.lib msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/include" }
    }
    "libass" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include -I$pref/../vcpkg/installed/x64-windows-static-md/include -I$pref/../vcpkg/installed/x64-windows-static-md/include/harfbuzz -I$pref/../vcpkg/installed/x64-windows-static-md/include/freetype2" }
        elseif ($args -contains "--libs") { Write-Output "$pref/../vcpkg/installed/x64-windows-static-md/lib/ass.lib $pref/../vcpkg/installed/x64-windows-static-md/lib/harfbuzz.lib $pref/../vcpkg/installed/x64-windows-static-md/lib/freetype.lib $pref/../vcpkg/installed/x64-windows-static-md/lib/fribidi.lib $pref/../vcpkg/installed/x64-windows-static-md/lib/unibreak.lib $pref/../vcpkg/installed/x64-windows-static-md/lib/brotlicommon.lib $pref/../vcpkg/installed/x64-windows-static-md/lib/brotlidec.lib $pref/../vcpkg/installed/x64-windows-static-md/lib/libpng16.lib $pref/../vcpkg/installed/x64-windows-static-md/lib/libzs.lib $pref/../vcpkg/installed/x64-windows-static-md/lib/bz2.lib gdi32.lib user32.lib shell32.lib msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/../vcpkg/installed/x64-windows-static-md/include" }
    }
    "zlib" {
        if ($args -contains "--cflags") { Write-Output "-I$pref/include" }
        elseif ($args -contains "--libs") { Write-Output "$pref/lib/zlib.lib msvcrt.lib" }
        elseif ($args -join " " -match "includedir") { Write-Output "$pref/include" }
    }
    default { exit 1 }
}
exit 0