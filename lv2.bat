@echo off
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul
cd /d G:\Strata\ffmpeg-av1enc-minimal\FFmpeg-master
cl -I. -I./ -D_ISOC11_SOURCE -D_FILE_OFFSET_BITS=64 -D_LARGEFILE_SOURCE -DWIN32_LEAN_AND_MEAN -D_USE_MATH_DEFINES -D_CRT_SECURE_NO_WARNINGS -D_CRT_NONSTDC_NO_WARNINGS -I./compat/atomics -I./compat/atomics/win32 -I./compat/stdbit -DHAVE_AV_CONFIG_H -nologo -options:strict /std:c17 -IG:\Strata\ffmpeg-av1enc-minimal\pref/include -IG:\Strata\ffmpeg-av1enc-minimal\pref/include/libvmaf -c -Folv2.obj libavfilter/vf_libvmaf.c
