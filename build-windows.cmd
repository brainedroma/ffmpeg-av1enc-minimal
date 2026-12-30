@echo off
rem Windows build of the ChunkEncoder minimal ffmpeg (MSVC).
rem Orchestrates: vcpkg libass chain, meson deps (dav1d, vmaf), cmake deps
rem (aom, svt-av1, zimg), autotools deps via scripts/ (x264, udfread, libbluray),
rem then ffmpeg (scripts/build-ffmpeg.cmd). Outputs dist\ffmpeg.exe + dist\ffprobe.exe.
setlocal
set ROOT=%~dp0
set ROOT=%ROOT:~0,-1%
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul
if not exist "%ROOT%\tools" mkdir "%ROOT%\tools"
set PATH=%ROOT%\tools;C:\Program Files\Git\usr\bin;%PATH%

rem --- nasm + make (CI: choco; local: fall back to the chunkencoder winbuild tools) ---
where nasm >nul 2>&1 || (
  curl -sL -o "%ROOT%\tools\nasm.zip" https://www.nasm.us/pub/nasm/releasebuilds/2.16.03/win64/nasm-2.16.03-win64.zip
  powershell -NoProfile -Command "Expand-Archive '%ROOT%\tools\nasm.zip' -DestinationPath '%ROOT%\tools\nasmx' -Force"
  copy /y "%ROOT%\tools\nasmx\nasm-2.16.03\nasm.exe" "%ROOT%\tools\nasm.exe" >nul
)
where make >nul 2>&1 || (
  if exist "G:\Strata\chunkencoder\target\scratch\winbuild\tools\make.exe" copy /y "G:\Strata\chunkencoder\target\scratch\winbuild\tools\make.exe" "%ROOT%\tools\make.exe" >nul
)

rem --- vcpkg: static libass chain ---
if not exist "%ROOT%\vcpkg\vcpkg.exe" (
  git clone --depth 1 https://github.com/microsoft/vcpkg.git "%ROOT%\vcpkg"
  call "%ROOT%\vcpkg\bootstrap-vcpkg.bat" -disableMetrics
)
"%ROOT%\vcpkg\vcpkg.exe" install freetype harfbuzz fribidi libunibreak libass --triplet x64-windows-static

rem --- meson/ninja via pip ---
py -m pip install --user --quiet meson ninja
set PATH=%APPDATA%\Python\Python312\Scripts;%APPDATA%\Python\Python312;%PATH%
set PKG_CONFIG_PATH=%ROOT%\vcpkg\installed\x64-windows-static\lib\pkgconfig

rem --- dav1d (meson) ---
if not exist "%ROOT%\src" mkdir "%ROOT%\src"
if not exist "%ROOT%\src\dav1d-1.5.1" (
  curl -sL -o "%ROOT%\src\dav1d.tar.bz2" https://code.videolan.org/videolan/dav1d/-/archive/1.5.1/dav1d-1.5.1.tar.bz2
  tar -xjf "%ROOT%\src\dav1d.tar.bz2" -C "%ROOT%\src"
)
cd /d "%ROOT%\src\dav1d-1.5.1"
meson setup build --prefix="%ROOT%\pref" --default-library=static
ninja -C build && ninja -C build install

rem --- libvmaf (meson) ---
if not exist "%ROOT%\src\vmaf" (
  git clone --depth 1 https://github.com/Netflix/vmaf.git "%ROOT%\src\vmaf"
)
cd /d "%ROOT%\src\vmaf\libvmaf"
meson setup build --prefix="%ROOT%\pref" --default-library=static
ninja -C build && ninja -C build install

rem --- aom (cmake) ---
if not exist "%ROOT%\src\aom" git clone --depth 1 https://aomedia.googlesource.com/aom "%ROOT%\src\aom"
cmake -S "%ROOT%\src\aom" -B "%ROOT%\src\aombuild" -DCMAKE_INSTALL_PREFIX="%ROOT%\pref" -DBUILD_SHARED_LIBS=OFF -DENABLE_TESTS=OFF -DENABLE_TOOLS=OFF -DCMAKE_BUILD_TYPE=Release
cmake --build "%ROOT%\src\aombuild" --config Release --parallel
cmake --install "%ROOT%\src\aombuild" --config Release

rem --- svt-av1 (cmake) ---
if not exist "%ROOT%\src\svt" git clone --depth 1 --branch v4.3.0 https://gitlab.com/AOMediaCodec/SVT-AV1.git "%ROOT%\src\svt"
cmake -S "%ROOT%\src\svt\Build" -B "%ROOT%\src\svtbuild" -DCMAKE_INSTALL_PREFIX="%ROOT%\pref" -DBUILD_SHARED_LIBS=OFF -DCMAKE_BUILD_TYPE=Release
cmake --build "%ROOT%\src\svtbuild" --config Release --parallel
cmake --install "%ROOT%\src\svtbuild" --config Release

rem --- zimg (cmake) ---
if not exist "%ROOT%\src\zimg" git clone --depth 1 https://github.com/sekrit-twc/zimg.git "%ROOT%\src\zimg"
cmake -S "%ROOT%\src\zimg" -B "%ROOT%\src\zimgb" -DCMAKE_INSTALL_PREFIX="%ROOT%\pref" -DBUILD_SHARED_LIBS=OFF
cmake --build "%ROOT%\src\zimg" --config Release --parallel
cmake --install "%ROOT%\src\zimg" --config Release

rem --- x264 / udfread / libbluray (scripts) ---
set ROOT=%ROOT%
call "%ROOT%\scripts\build-x264.cmd"
call "%ROOT%\scripts\build-udfread.cmd"
call "%ROOT%\scripts\build-libbluray.cmd"

rem --- pthreads-win32 (prebuilt x64; libvmaf static links pthreadVC2) ---
if not exist "%ROOT%\prefix\lib\pthreadVC2.lib" (
  curl -sL -o "%ROOT%\tools\pthreads.zip" https://sourceware.org/pub/pthreads-win32/pthreads-w32-2-9-1-release.zip
  powershell -NoProfile -Command "Expand-Archive '%ROOT%\tools\pthreads.zip' -DestinationPath '%ROOT%\tools\pthreadsx' -Force"
  copy /y "%ROOT%\tools\pthreadsx\Pre-built.x64\pthreadVC2.lib" "%ROOT%\prefix\lib\pthreadVC2.lib" >nul
)

rem --- ffmpeg ---
if not exist "%ROOT%\FFmpeg-master" (
  curl -sL -o "%ROOT%\src\ffmpeg-master.tar.gz" https://github.com/FFmpeg/FFmpeg/archive/refs/heads/master.tar.gz
  tar -xzf "%ROOT%\src\ffmpeg-master.tar.gz" -C "%ROOT%\src"
  move "%ROOT%\src\FFmpeg-master" "%ROOT%\FFmpeg-master"
)
copy /y "%ROOT%\scripts\pc.cmd" "%ROOT%\pc.cmd" >nul
call "%ROOT%\scripts\build-ffmpeg.cmd"
if not exist "%ROOT%\dist" mkdir "%ROOT%\dist"
copy /y "%ROOT%\FFmpeg-master\ffmpeg.exe" "%ROOT%\dist\ffmpeg.exe"
copy /y "%ROOT%\FFmpeg-master\ffprobe.exe" "%ROOT%\dist\ffprobe.exe"
echo WINDOWS_BUILD_OK



