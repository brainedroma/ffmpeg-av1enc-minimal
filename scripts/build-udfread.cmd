@echo off
rem udfread 1.1.2 built straight with cl (the cgit archive ships no configure).
rem Generates the response files in udfobjs so the script is self-contained.
rem vcvars only when cl is missing: build-windows.cmd already ran it, and each
rem extra vcvars call APPENDS the whole MSVC/SDK path set to PATH - by the 3rd
rem call on the CI runner the internal set line exceeds cmd's 8191-char limit
rem ("The input line is too long", v0.1.10 run 53003142042).
where cl >nul 2>&1 || for /d %%d in ("C:\Program Files\Microsoft Visual Studio\2022\*") do @if exist "%%~fd\VC\Auxiliary\Build\vcvars64.bat" call "%%~fd\VC\Auxiliary\Build\vcvars64.bat" >nul
if not exist "%ROOT%\udfobjs" mkdir "%ROOT%\udfobjs"
cd /d "%ROOT%\udfobjs"
> udf.rsp echo /c /O2 /MT /DWIN32 /D_CRT_SECURE_NO_WARNINGS /Dssize_t=__int64 /I"%ROOT%\udfread\src"
> udf2.rsp echo /c /O2 /MT /DWIN32 /D_CRT_SECURE_NO_WARNINGS /Dssize_t=__int64 /FI"%ROOT%\scripts\udf_compat.h" /I"%ROOT%\udfread\src"
cl @udf2.rsp /Fo"%ROOT%\udfobjs\default_blockinput.obj" "%ROOT%\udfread\src\default_blockinput.c" || echo UDF_FAIL default_blockinput
cl @udf.rsp /Fo"%ROOT%\udfobjs\ecma167.obj" "%ROOT%\udfread\src\ecma167.c" || echo UDF_FAIL ecma167
cl @udf.rsp /Fo"%ROOT%\udfobjs\udfread-version.obj" "%ROOT%\udfread\src\udfread-version.c" || echo UDF_FAIL udfread-version
cl @udf.rsp /Fo"%ROOT%\udfobjs\udfread.obj" "%ROOT%\udfread\src\udfread.c" || echo UDF_FAIL udfread
if not exist "%ROOT%\pref\lib" mkdir "%ROOT%\pref\lib"
set OBJCNT=0
for %%f in ("%ROOT%\udfobjs\*.obj") do set /a OBJCNT+=1
if %OBJCNT% LSS 4 ( echo UDFREAD_OBJ_MISSING %OBJCNT%/4 & exit /b 1 )
lib /nologo /out:"%ROOT%\pref\lib\libudfread.lib" *.obj || ( echo UDFREAD_LIB_FAIL & exit /b 1 )
echo UDFREAD_WIN_OK
