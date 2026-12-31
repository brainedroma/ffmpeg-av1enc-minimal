@echo off
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul
cd /d G:\Strata\ffmpeg-av1enc-minimal\FFmpeg-master
ffbuild\mscl.exe cl.exe -IG:\Strata\ffmpeg-av1enc-minimal\pref/include/libvmaf -c ..\lvprobe.c /Fo:..\lv3.obj
echo MSCL_RC=%errorlevel%
