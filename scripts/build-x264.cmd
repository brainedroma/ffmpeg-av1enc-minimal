@echo off
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul
set PATH=%ROOT%\tools;C:\Program Files\Git\usr\bin;%PATH%
cd /d %ROOT%\x264-stable
set CC=cl`r`n"C:\Program Files\Git\bin\sh.exe" ./configure --prefix=%ROOT%/x264out --enable-static --disable-shared --disable-cli > %ROOT%\x264_cfg.log 2>&1
if errorlevel 1 ( echo X264_CFG_FAIL & exit /b 1 )
make -j8 > %ROOT%\x264_build.log 2>&1
if errorlevel 1 ( echo X264_MAKE_FAIL & exit /b 1 )
echo X264_WIN_OK

