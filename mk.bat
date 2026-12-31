@echo off
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul
set PATH=G:\Strata\ffmpeg-av1enc-minimal\tools;%PATH%;C:\Program Files\Git\usr\bin
cd /d G:\Strata\ffmpeg-av1enc-minimal\FFmpeg-master
make -j8 > G:\Strata\ffmpeg-av1enc-minimal\ff_build7.log 2>&1
echo MAKE_RC=%errorlevel%
