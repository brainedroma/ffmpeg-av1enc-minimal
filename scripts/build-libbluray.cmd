@echo off
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul
set "PATH=%ROOT%\tools;%PATH%;C:\Program Files\Git\usr\bin"
cd /d %ROOT%\libbluray-1.3.4
set "CC=cl"
sh ./configure --prefix=%ROOT%/blupref --enable-static --disable-shared --disable-examples --disable-bdjava --disable-bdjava-jar --disable-doxygen --without-libxml2 --without-fontconfig > %ROOT%\blb_cfg.log 2>&1
echo CFG_RC=%errorlevel%
if not "%errorlevel%"=="0" exit /b 1
make -j8 install > %ROOT%\blb_install.log 2>&1
if not "%errorlevel%"=="0" exit /b 1
make -j8 > %ROOT%\blb_build.log 2>&1
echo MAKE_RC=%errorlevel%
dir /b /s *.lib 2>nul
