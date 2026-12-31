@echo off
rem vcvars only when cl is missing (see build-udfread.cmd: repeated calls bloat
rem PATH past cmd's 8191-char line limit on the CI runner).
where cl >nul 2>&1 || for /d %%d in ("C:\Program Files\Microsoft Visual Studio\2022\*") do @if exist "%%~fd\VC\Auxiliary\Build\vcvars64.bat" call "%%~fd\VC\Auxiliary\Build\vcvars64.bat" >nul
set PATH=%ROOT%\tools;%PATH%;C:\Program Files\Git\usr\bin
cd /d %ROOT%\x264-stable
set CC=cl
"C:\Program Files\Git\bin\sh.exe" ./configure --prefix=%ROOT:\=/%/x264out --enable-static --disable-shared --disable-cli > %ROOT%\x264_cfg.log 2>&1
if errorlevel 1 ( echo X264_CFG_FAIL & powershell -NoProfile -Command "Get-Content '%ROOT%\x264_cfg.log' -Tail 30" & exit /b 1 )
make -j8 > %ROOT%\x264_build.log 2>&1
if errorlevel 1 ( echo X264_MAKE_FAIL & powershell -NoProfile -Command "Get-Content '%ROOT%\x264_build.log' -Tail 30" & exit /b 1 )
make install > %ROOT%\x264_install.log 2>&1
if errorlevel 1 ( echo X264_INSTALL_FAIL & powershell -NoProfile -Command "Get-Content '%ROOT%\x264_install.log' -Tail 30" & exit /b 1 )
echo X264_WIN_OK