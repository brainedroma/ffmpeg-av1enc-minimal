@echo off
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul
cd /d G:\Strata\ffmpeg-av1enc-minimal
> lt.c echo #include <dav1d/dav1d.h>
>> lt.c echo int main(void){return dav1d_version()?0:1;}
cl /Ipref\include lt.c pref\lib\dav1d.lib /Fe:lt.exe /link /SUBSYSTEM:CONSOLE > lt.log 2>&1
type lt.log
