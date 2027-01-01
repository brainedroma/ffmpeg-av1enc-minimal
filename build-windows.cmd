@echo off
rem Windows build of the ChunkEncoder minimal ffmpeg (MSVC).
rem Orchestrates: vcpkg libass chain, meson deps (dav1d, libvmaf+zimg), cmake deps
rem (aom, svt-av1), msbuild zimg (_msvc projects), autotools deps via scripts/
rem (x264), cl-built udfread, autotools libbluray, then ffmpeg (scripts/build-ffmpeg.cmd).
rem Outputs dist\ffmpeg.exe + dist\ffprobe.exe. Everything static lands in pref\.
setlocal
set ROOT=%~dp0
set ROOT=%ROOT:~0,-1%
for /d %%d in ("C:\Program Files\Microsoft Visual Studio\2022\*") do @if exist "%%~fd\VC\Auxiliary\Build\vcvars64.bat" call "%%~fd\VC\Auxiliary\Build\vcvars64.bat" >nul
if not exist "%ROOT%\tools" mkdir "%ROOT%\tools"
if not exist "%ROOT%\pref\lib" mkdir "%ROOT%\pref\lib"
if not exist "%ROOT%\pref\include" mkdir "%ROOT%\pref\include"
if not exist "%ROOT%\pref\lib\pkgconfig" mkdir "%ROOT%\pref\lib\pkgconfig"
set PATH=%ROOT%\tools;%PATH%;C:\Program Files\Git\usr\bin
rem bsdtar's -j filter (external bzip2 -d) deadlocks on the GH windows runner
rem (v0.1.7 run 52984791326: 44 min hang right after the dav1d download).
rem Both CI and local dev boxes ship 7-Zip, so prefer it for .tar.bz2/.tar.gz;
rem 7z peels one layer per pass, hence the two-pass extraction below.
set USE7Z=0
if exist "C:\Program Files\7-Zip\7z.exe" set USE7Z=1
rem cmake: CI has it preinstalled; local machines may not (winbuild fallback)
where cmake >nul 2>&1 && set HAVECMAKE=1
if not defined HAVECMAKE if not exist "%ROOT%\tools\cmake" mkdir "%ROOT%\tools\cmake"
if not defined HAVECMAKE if exist "G:\Strata\chunkencoder\target\scratch\winbuild\tools\cmake-3.31.2-windows-x86_64\bin\cmake.exe" pwsh -NoProfile -Command "Copy-Item -Recurse -Force 'G:\Strata\chunkencoder\target\scratch\winbuild\tools\cmake-3.31.2-windows-x86_64\*' 'G:\Strata\ffmpeg-av1enc-minimal\tools\cmake\'"
if not defined HAVECMAKE if exist "%ROOT%\tools\cmake\bin\cmake.exe" set PATH=%ROOT%\tools\cmake\bin;%PATH%
if not defined HAVECMAKE set PATH=%ROOT%\tools\cmake\bin;%PATH%

rem --- nasm + make (CI: choco; local: fall back to the chunkencoder winbuild tools) ---
where nasm >nul 2>&1 || (
  if exist "G:\Strata\chunkencoder\target\scratch\winbuild\tools\nasm.exe" (
    copy /y "G:\Strata\chunkencoder\target\scratch\winbuild\tools\nasm.exe" "%ROOT%\tools\nasm.exe" >nul
  ) else (
    curl -fSL --retry 3 -o "%ROOT%\tools\nasm.zip" https://www.nasm.us/pub/nasm/releasebuilds/2.16.03/win64/nasm-2.16.03-win64.zip
    if not exist "%ROOT%\tools\nasmx" mkdir "%ROOT%\tools\nasmx"
    pwsh -NoProfile -Command "Expand-Archive -LiteralPath '%ROOT%\tools\nasm.zip' -DestinationPath '%ROOT%\tools\nasmx' -Force"
    copy /y "%ROOT%\tools\nasmx\nasm-2.16.03\nasm.exe" "%ROOT%\tools\nasm.exe" >nul
  )
)
rem ffmpeg's make recipes call rm; under this shell setup they reach cmd, which
rem has no rm, so stage Git's copy next to make.
if not exist "%ROOT%\tools\rm.exe" copy /y "C:\Program Files\Git\usr\bin\rm.exe" "%ROOT%\tools\rm.exe" >nul
for %%d in (msys-2.0.dll msys-intl-8.dll msys-gmp-10.dll msys-mpfr-6.dll msys-readline8.dll) do if not exist "%ROOT%\tools\%%d" copy /y "C:\Program Files\Git\usr\bin\%%d" "%ROOT%\tools\%%d" >nul
where make >nul 2>&1 || (
  if exist "G:\Strata\chunkencoder\target\scratch\winbuild\tools\make.exe" copy /y "G:\Strata\chunkencoder\target\scratch\winbuild\tools\make.exe" "%ROOT%\tools\make.exe" >nul
)

rem --- vcpkg: static libass chain ---
rem Pinned ports tree (was master-every-run: unpinned drift, AGENTS lesson 10).
set VCPKG_PIN=a602f2aac26f11ab0dad19d1f0e506d6fdfcaaa1
if not exist "%ROOT%\vcpkg\vcpkg.exe" (
  git clone --depth 1 https://github.com/microsoft/vcpkg.git "%ROOT%\vcpkg"
  call "%ROOT%\vcpkg\bootstrap-vcpkg.bat" -disableMetrics
)
git -C "%ROOT%\vcpkg" fetch --depth 1 origin %VCPKG_PIN% || exit /b 1
git -C "%ROOT%\vcpkg" checkout --quiet %VCPKG_PIN% || exit /b 1
if not exist "%ROOT%\vcpkg\installed\x64-windows-static-md\lib\ass.lib" (
  "%ROOT%\vcpkg\vcpkg.exe" install freetype harfbuzz fribidi libunibreak libass --triplet x64-windows-static-md || exit /b 1
) else (
  echo === STAGE: vcpkg libass chain cached ===
)

rem --- meson/ninja via pip (user Scripts dir, resolved dynamically) ---
py -m pip install --user --quiet meson ninja
for /f "usebackq delims=" %%p in (`py -c "import sysconfig;print(sysconfig.get_path('scripts','nt_user'))"`) do set "PATH=%%p;%PATH%"
set PKG_CONFIG_PATH=%ROOT%\pref\lib\pkgconfig;%ROOT%\vcpkg\installed\x64-windows-static-md\lib\pkgconfig
where meson >nul 2>&1 || ( echo MESON_NOT_ON_PATH & exit /b 1 )
echo === STAGE: toolchain === & meson --version & ninja --version

if not exist "%ROOT%\src" mkdir "%ROOT%\src"

rem --- dav1d (meson) ---
if not exist "%ROOT%\src\dav1d-1.5.1" (
  curl -fSL --retry 3 -o "%ROOT%\src\dav1d.tar.bz2" https://code.videolan.org/videolan/dav1d/-/archive/1.5.1/dav1d-1.5.1.tar.bz2
  echo === STAGE: dav1d extract ===
  if "%USE7Z%"=="1" (
    "C:\Program Files\7-Zip\7z.exe" x -y "-o%ROOT%\src" "%ROOT%\src\dav1d.tar.bz2" >nul || exit /b 1
    "C:\Program Files\7-Zip\7z.exe" x -y "-o%ROOT%\src" "%ROOT%\src\dav1d.tar" >nul || exit /b 1
  ) else (
    cd /d "%ROOT%\src" && tar -xjf dav1d.tar.bz2 -C .
  )
  cd /d "%ROOT%"
)
rem The CI run once reached meson with an empty dav1d dir (tarball never
rem unpacked); retry the download+extract once if meson.build is missing.
if not exist "%ROOT%\src\dav1d-1.5.1\meson.build" (
  curl -fSL --retry 3 -o "%ROOT%\src\dav1d.tar.bz2" https://code.videolan.org/videolan/dav1d/-/archive/1.5.1/dav1d-1.5.1.tar.bz2
  if "%USE7Z%"=="1" (
    "C:\Program Files\7-Zip\7z.exe" x -y "-o%ROOT%\src" "%ROOT%\src\dav1d.tar.bz2" >nul || exit /b 1
    "C:\Program Files\7-Zip\7z.exe" x -y "-o%ROOT%\src" "%ROOT%\src\dav1d.tar" >nul || exit /b 1
  ) else (
    cd /d "%ROOT%\src" && tar -xjf dav1d.tar.bz2 -C .
  )
  cd /d "%ROOT%"
)
if not exist "%ROOT%\src\dav1d-1.5.1\meson.build" ( echo DAV1D_SRC_MISSING & exit /b 1 )
if not exist "%ROOT%\pref\lib\dav1d.lib" (
  cd /d "%ROOT%\src\dav1d-1.5.1"
  rem Drop any build dir left by a linux run: its build.ninja records /usr/bin/python3.
  if exist build rmdir /s /q build
  echo === STAGE: dav1d meson setup ===
  meson setup build --prefix="%ROOT%\pref" --default-library=static || exit /b 1
  echo === STAGE: dav1d ninja build ===
  ninja -C build || exit /b 1
  echo === STAGE: dav1d ninja install ===
  ninja -C build install || exit /b 1
  rem meson names the static lib libdav1d.a; the pc shim (and ffmpeg) want dav1d.lib.
  copy /y "%ROOT%\pref\lib\libdav1d.a" "%ROOT%\pref\lib\dav1d.lib" >nul || exit /b 1
) else (
  echo === STAGE: dav1d cached ===
)

rem --- zimg (msbuild _msvc projects; the repo has NO CMakeLists.txt) ---
if not exist "%ROOT%\src\zimg\graphengine\graphengine\cpuinfo.cpp" (
  if exist "%ROOT%\src\zimg" rmdir /s /q "%ROOT%\src\zimg"
  git clone --depth 1 --recurse-submodules https://github.com/sekrit-twc/zimg.git "%ROOT%\src\zimg"
)
if not exist "%ROOT%\pref\lib\zimg.lib" (
  msbuild "%ROOT%\src\zimg\_msvc\zimg\zimg.vcxproj" -p:Configuration=Release -p:Platform=x64 -p:PlatformToolset=v143 -m -v:m || exit /b 1
  for /f "usebackq delims=" %%f in (`dir /b /s "%ROOT%\src\zimg\_msvc\z.lib" 2^>nul`) do copy /y "%%f" "%ROOT%\pref\lib\zimg.lib" >nul
  if not exist "%ROOT%\pref\lib\zimg.lib" ( echo ZIMG_LIB_MISSING & exit /b 1 )
  xcopy /y /q /i "%ROOT%\src\zimg\src\zimg\api\*" "%ROOT%\pref\include\" >nul
) else (
  echo === STAGE: zimg cached ===
)
rem zimg.pc so libvmaf's meson picks zimg up (HDR ICtCp conversion lives in libvmaf).
> "%ROOT%\pref\lib\pkgconfig\zimg.pc" echo prefix=%ROOT:\=/%/pref
>> "%ROOT%\pref\lib\pkgconfig\zimg.pc" echo exec_prefix=${prefix}
>> "%ROOT%\pref\lib\pkgconfig\zimg.pc" echo libdir=${exec_prefix}/lib
>> "%ROOT%\pref\lib\pkgconfig\zimg.pc" echo includedir=${prefix}/include
>> "%ROOT%\pref\lib\pkgconfig\zimg.pc" echo.
>> "%ROOT%\pref\lib\pkgconfig\zimg.pc" echo Name: zimg
>> "%ROOT%\pref\lib\pkgconfig\zimg.pc" echo Description: video scaler
>> "%ROOT%\pref\lib\pkgconfig\zimg.pc" echo Version: 3.0
>> "%ROOT%\pref\lib\pkgconfig\zimg.pc" echo Libs: -L${libdir} -lzimg
>> "%ROOT%\pref\lib\pkgconfig\zimg.pc" echo Cflags: -I${includedir}

rem --- libvmaf (meson; zimg above must be installed first) ---
if not exist "%ROOT%\src\vmaf" (
  git clone --depth 1 https://github.com/Netflix/vmaf.git "%ROOT%\src\vmaf"
)
if not exist "%ROOT%\pref\lib\libvmaf.lib" (
  cd /d "%ROOT%\src\vmaf\libvmaf"
  if exist build rmdir /s /q build
  echo === STAGE: libvmaf meson setup ===
  meson setup build --prefix="%ROOT%\pref" --default-library=static || exit /b 1
  echo === STAGE: libvmaf ninja build ===
  ninja -C build || exit /b 1
  echo === STAGE: libvmaf ninja install ===
  ninja -C build install || exit /b 1
  rem meson names it vmaf.lib here; the shim (and ffmpeg) want libvmaf.lib.
  copy /y "%ROOT%\pref\lib\vmaf.lib" "%ROOT%\pref\lib\libvmaf.lib" >nul || exit /b 1
) else (
  echo === STAGE: libvmaf cached ===
)

rem --- aom (cmake; googlesource clone has files at the root) ---
if not exist "%ROOT%\src\aom\CMakeLists.txt" git clone --depth 1 https://aomedia.googlesource.com/aom "%ROOT%\src\aom"
if not exist "%ROOT%\pref\lib\aom.lib" (
  echo === STAGE: aom cmake ===
  cmake -S "%ROOT%\src\aom" -B "%ROOT%\src\aombuild" -DCMAKE_INSTALL_PREFIX="%ROOT%\pref" -DBUILD_SHARED_LIBS=OFF -DENABLE_TESTS=OFF -DENABLE_TOOLS=OFF -DCMAKE_BUILD_TYPE=Release || exit /b 1
  cmake --build "%ROOT%\src\aombuild" --config Release --parallel || exit /b 1
  cmake --install "%ROOT%\src\aombuild" --config Release || exit /b 1
) else (
  echo === STAGE: aom cached ===
)

rem --- svt-av1 (cmake; v4.3.0 puts CMakeLists.txt at the repo ROOT, Build/ has only helpers) ---
if not exist "%ROOT%\src\svt\CMakeLists.txt" git clone --depth 1 --branch v4.3.0 https://gitlab.com/AOMediaCodec/SVT-AV1.git "%ROOT%\src\svt"
if not exist "%ROOT%\pref\lib\SvtAv1Enc.lib" (
  echo === STAGE: svt-av1 cmake ===
  cmake -S "%ROOT%\src\svt" -B "%ROOT%\src\svtbuild" -DCMAKE_INSTALL_PREFIX="%ROOT%\pref" -DBUILD_SHARED_LIBS=OFF -DCMAKE_BUILD_TYPE=Release || exit /b 1
  cmake --build "%ROOT%\src\svtbuild" --config Release --parallel || exit /b 1
  cmake --install "%ROOT%\src\svtbuild" --config Release || exit /b 1
) else (
  echo === STAGE: svt-av1 cached ===
)

rem --- x264 (autotools via Git sh + cl) ---
if not exist "%ROOT%\x264-stable" (
  curl -fSL --retry 3 -o "%ROOT%\src\x264.tar.bz2" https://code.videolan.org/videolan/x264/-/archive/stable/x264-stable.tar.bz2
  echo === STAGE: x264 extract ===
  if "%USE7Z%"=="1" (
    "C:\Program Files\7-Zip\7z.exe" x -y "-o%ROOT%" "%ROOT%\src\x264.tar.bz2" >nul || exit /b 1
    "C:\Program Files\7-Zip\7z.exe" x -y "-o%ROOT%" "%ROOT%\x264.tar" >nul || exit /b 1
  ) else (
    cd /d "%ROOT%" && tar -xjf src\x264.tar.bz2 -C .
  )
  if not exist "%ROOT%\x264-stable" for /d %%d in ("%ROOT%\x264-*") do move "%%d" "%ROOT%\x264-stable" >nul
)
if not exist "%ROOT%\x264-stable\configure" ( echo X264_SRC_MISSING & exit /b 1 )
if not exist "%ROOT%\pref\lib\libx264.lib" (
  echo === STAGE: x264 configure+make logs x264_cfg.log x264_build.log ===
  call "%ROOT%\scripts\build-x264.cmd" || exit /b 1
  xcopy /y /q "%ROOT%\x264out\lib\*.lib" "%ROOT%\pref\lib\" >nul
  copy /y "%ROOT%\x264out\include\*" "%ROOT%\pref\include\" >nul
  rem guard AFTER the xcopy: on a fresh runner pref\lib is still empty here.
  if not exist "%ROOT%\pref\lib\libx264.lib" ( echo X264_LIB_MISSING & exit /b 1 )
) else (
  echo === STAGE: x264 cached ===
)

rem --- udfread (cl-built; rsp generated by the script) ---
if not exist "%ROOT%\udfread\src\udfread.c" (
  curl -fSL --retry 3 -o "%ROOT%\src\udfread.tar.bz2" https://code.videolan.org/videolan/libudfread/-/archive/1.1.2/libudfread-1.1.2.tar.bz2
  echo === STAGE: udfread extract ===
  if "%USE7Z%"=="1" (
    "C:\Program Files\7-Zip\7z.exe" x -y "-o%ROOT%\src" "%ROOT%\src\udfread.tar.bz2" >nul || exit /b 1
    "C:\Program Files\7-Zip\7z.exe" x -y "-o%ROOT%\src" "%ROOT%\src\udfread.tar" >nul || exit /b 1
  ) else (
    cd /d "%ROOT%\src" && tar -xjf udfread.tar.bz2 -C .
  )
  cd /d "%ROOT%"
  rem On CI the checkout may already contain a partial udfread/ tree; move
  rem would then NEST the extraction inside it. Clear the target first.
  if exist "%ROOT%\udfread" rmdir /s /q "%ROOT%\udfread"
  move "%ROOT%\src\libudfread-1.1.2" "%ROOT%\udfread" >nul
)
if not exist "%ROOT%\udfread\src\udfread.c" ( echo UDFREAD_SRC_MISSING & exit /b 1 )
if not exist "%ROOT%\pref\lib\libudfread.lib" (
  rem cgit archive ships udfread-version.h.in; only autotools configure would
  rem generate the .h. The tarball URL pins 1.1.2, so substitute those numbers.
  if not exist "%ROOT%\udfread\src\udfread-version.h" (
    pwsh -NoProfile -Command "(Get-Content '%ROOT%\udfread\src\udfread-version.h.in' -Raw) -replace '@UDFREAD_VERSION_MAJOR@','1' -replace '@UDFREAD_VERSION_MINOR@','1' -replace '@UDFREAD_VERSION_MICRO@','2' | Set-Content '%ROOT%\udfread\src\udfread-version.h' -NoNewline" || exit /b 1
  )
  rem bluray's udf_fs.c takes the #else branch (no HAVE_LIBUDFREAD) and includes
  rem "udfread.h"/"blockinput.h" from -I %ROOT%\udfread; the tarball keeps them in
  rem src/, so stage them flat like winbuild's tree had them.
  xcopy /y /q "%ROOT%\udfread\src\*.h" "%ROOT%\udfread\" >nul
  echo === STAGE: udfread ===
  call "%ROOT%\scripts\build-udfread.cmd" || exit /b 1
  if not exist "%ROOT%\pref\lib\libudfread.lib" ( echo UDFREAD_LIB_MISSING & exit /b 1 )
) else (
  echo === STAGE: udfread cached ===
)
copy /y "%ROOT%\udfread\udfread.h" "%ROOT%\pref\include\" >nul

rem --- libbluray (autotools via Git sh + cl, no bdjava jar, no xml2/fontconfig) ---
if not exist "%ROOT%\libbluray-1.3.4" (
  curl -fSL --retry 3 -o "%ROOT%\src\libbluray.tar.bz2" https://download.videolan.org/pub/videolan/libbluray/1.3.4/libbluray-1.3.4.tar.bz2
  echo === STAGE: libbluray extract ===
  if "%USE7Z%"=="1" (
    "C:\Program Files\7-Zip\7z.exe" x -y "-o%ROOT%\src" "%ROOT%\src\libbluray.tar.bz2" >nul || exit /b 1
    "C:\Program Files\7-Zip\7z.exe" x -y "-o%ROOT%\src" "%ROOT%\src\libbluray.tar" >nul || exit /b 1
  ) else (
    cd /d "%ROOT%\src" && tar -xjf libbluray.tar.bz2 -C .
  )
  move "%ROOT%\src\libbluray-1.3.4" "%ROOT%\libbluray-1.3.4" >nul
)
if not exist "%ROOT%\libbluray-1.3.4\configure" ( echo BLB_SRC_MISSING & exit /b 1 )
xcopy /y /q /i "%ROOT%\scripts\extra_inc\*" "%ROOT%\extra_inc\" >nul
if not exist "%ROOT%\pref\lib\libbluray.lib" (
  rem winbuild's hand-tuned config.h: HAVE_LIBXML2/HAVE_FT2/HAVE_DIRENT_H off,
  rem which is what makes the cl-built tree compile without those dependencies.
  copy /y "%ROOT%\scripts\blb_config.h" "%ROOT%\libbluray-1.3.4\config.h" >nul
  rem libbluray's private dec_init collides with ffmpeg's fftools/ffmpeg_dec.o at
  rem the static link (LNK2005). Rename it across the lib sources, same as
  rem build-linux.sh does; idempotent (bd_dec_init no longer matches \bdec_init\b).
  pwsh -NoProfile -Command "Get-ChildItem -Path '%ROOT:\=/%/libbluray-1.3.4/src' -Recurse -File | Where-Object { $_.Extension -in '.c','.h' } | ForEach-Object { $t = Get-Content -Raw $_.FullName; if ($t -match '\bdec_init\b') { $t = $t -replace '\bdec_init\b','bd_dec_init'; Set-Content -Path $_.FullName -Value $t -NoNewline } }" || exit /b 1
  echo === STAGE: libbluray ===
  call "%ROOT%\scripts\build-libbluray.cmd" || exit /b 1
  if not exist "%ROOT%\pref\lib\libbluray.lib" ( echo BLB_LIB_MISSING & exit /b 1 )
) else (
  echo === STAGE: libbluray cached ===
)
if not exist "%ROOT%\pref\include\udfread" mkdir "%ROOT%\pref\include\udfread"
copy /y "%ROOT%\udfread\src\udfread.h" "%ROOT%\pref\include\udfread\udfread.h" >nul
xcopy /y /q /i "%ROOT%\libbluray-1.3.4\src\libbluray\*.h" "%ROOT%\pref\include\libbluray\" >nul

rem --- pthreads-win32 (static libpthreadVC3.a; static libvmaf links it) ---
if not exist "%ROOT%\pref\lib\libpthreadVC3.a" (
  rem pthreads-win32 2.9.1's pthreadVC2.lib carries __imp_ import stubs bound to
rem pthreadVC2.dll; winbuild's 2.9.x static libpthreadVC3.a implements the
rem symbols outright, which is what keeps ffmpeg.exe free of a dll dependency.
copy /y "%ROOT%\scripts\libpthreadVC3.a" "%ROOT%\pref\lib\libpthreadVC3.a" >nul || exit /b 1
)

rem --- ffmpeg ---
if not exist "%ROOT%\FFmpeg-master" (
  curl -fSL --retry 3 -o "%ROOT%\src\ffmpeg-master.tar.gz" https://github.com/FFmpeg/FFmpeg/archive/refs/heads/master.tar.gz
  echo === STAGE: ffmpeg extract ===
  if "%USE7Z%"=="1" (
    "C:\Program Files\7-Zip\7z.exe" x -y "-o%ROOT%\src" "%ROOT%\src\ffmpeg-master.tar.gz" >nul || exit /b 1
    "C:\Program Files\7-Zip\7z.exe" x -y "-o%ROOT%\src" "%ROOT%\src\ffmpeg-master.tar" >nul || exit /b 1
  ) else (
    cd /d "%ROOT%\src" && tar -xzf ffmpeg-master.tar.gz -C .
  )
  move "%ROOT%\src\FFmpeg-master" "%ROOT%\FFmpeg-master"
)
if not exist "%ROOT%\FFmpeg-master\configure" ( echo FFMPEG_SRC_MISSING & exit /b 1 )
copy /y "%ROOT%\scripts\pc.cmd" "%ROOT%\pc.cmd" >nul
copy /y "%ROOT%\scripts\pc.ps1" "%ROOT%\pc.ps1" >nul
echo === STAGE: ffmpeg configure+make logs ff_cfg.log ff_build.log ===
call "%ROOT%\scripts\build-ffmpeg.cmd" || exit /b 1
if not exist "%ROOT%\FFmpeg-master\ffmpeg.exe" ( echo FFMPEG_EXE_MISSING & exit /b 1 )
if not exist "%ROOT%\dist" mkdir "%ROOT%\dist"
copy /y "%ROOT%\FFmpeg-master\ffmpeg.exe" "%ROOT%\dist\ffmpeg.exe" || exit /b 1
copy /y "%ROOT%\FFmpeg-master\ffprobe.exe" "%ROOT%\dist\ffprobe.exe" || exit /b 1
echo WINDOWS_BUILD_OK

