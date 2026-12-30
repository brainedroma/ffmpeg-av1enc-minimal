call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul
cd /d %ROOT%\udfobjs
cl @udf2.rsp /Fo"%ROOT%\udfobjs\default_blockinput.obj" "%ROOT%\udfread\default_blockinput.c" || echo UDF_FAIL default_blockinput
cl @udf.rsp /Fo"%ROOT%\udfobjs\ecma167.obj" "%ROOT%\udfread\ecma167.c" || echo UDF_FAIL ecma167
cl @udf.rsp /Fo"%ROOT%\udfobjs\udfread-version.obj" "%ROOT%\udfread\udfread-version.c" || echo UDF_FAIL udfread-version
cl @udf.rsp /Fo"%ROOT%\udfobjs\udfread.obj" "%ROOT%\udfread\udfread.c" || echo UDF_FAIL udfread
lib /nologo /out:"%ROOT%\pref\lib\libudfread.lib" *.obj

