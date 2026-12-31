@echo off
for /d %%d in ("C:\Program Files\Microsoft Visual Studio\2022\*") do @if exist "%%~fd\VC\Auxiliary\Build\vcvars64.bat" call "%%~fd\VC\Auxiliary\Build\vcvars64.bat" >nul
if not exist "%ROOT%\blbobjs" mkdir "%ROOT%\blbobjs"
cd /d "%ROOT%\blbobjs"
> blb.rsp echo /c /O2 /MT /DWIN32 /D_CRT_SECURE_NO_WARNINGS /D_CRT_NONSTDC_NO_WARNINGS
>> blb.rsp echo /DHAVE_CONFIG_H
>> blb.rsp echo /Dssize_t=__int64
>> blb.rsp echo /I"%ROOT%\libbluray-1.3.4"
>> blb.rsp echo /I"%ROOT%\libbluray-1.3.4\src"
>> blb.rsp echo /I"%ROOT%\libbluray-1.3.4\src\libbluray"
>> blb.rsp echo /I"%ROOT%\extra_inc"
>> blb.rsp echo /I"%ROOT%\pref\include"
>> blb.rsp echo /I"%ROOT%\libbluray-1.3.4\src\util"
>> blb.rsp echo /I"%ROOT%\libbluray-1.3.4\src\file"
>> blb.rsp echo /I"%ROOT%\libbluray-1.3.4\src\libbluray\bdj"
>> blb.rsp echo /I"%ROOT%\libbluray-1.3.4\src\libbluray\bdnav"
>> blb.rsp echo /I"%ROOT%\libbluray-1.3.4\src\libbluray\decoders"
>> blb.rsp echo /I"%ROOT%\libbluray-1.3.4\src\libbluray\disc"
>> blb.rsp echo /I"%ROOT%\libbluray-1.3.4\src\libbluray\hdmv"
>> blb.rsp echo /I"%ROOT%\libbluray-1.3.4\src\libbluray\bdj\native"
>> blb.rsp echo /I"%ROOT%\libbluray-1.3.4\src\libbluray\bdj\java"
>> blb.rsp echo /I"%ROOT%\udfread"
for /d %%d in ("C:\Program Files\Microsoft Visual Studio\2022\*") do @if exist "%%~fd\VC\Auxiliary\Build\vcvars64.bat" call "%%~fd\VC\Auxiliary\Build\vcvars64.bat" >nul
cd /d %ROOT%\blbobjs
cl @blb.rsp /Fo"%ROOT%\blbobjs\bluray.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\bluray.c" || echo BLB_FAIL bluray
cl @blb.rsp /Fo"%ROOT%\blbobjs\register.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\register.c" || echo BLB_FAIL register
cl @blb.rsp /Fo"%ROOT%\blbobjs\bdj_bdj.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\bdj\bdj.c" || echo BLB_FAIL bdj_bdj
cl @blb.rsp /Fo"%ROOT%\blbobjs\bdj_bdjo_parse.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\bdj\bdjo_parse.c" || echo BLB_FAIL bdj_bdjo_parse
cl @blb.rsp /Fo"%ROOT%\blbobjs\bdj_native_bdjo.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\bdj\native\bdjo.c" || echo BLB_FAIL bdj_native_bdjo
cl @blb.rsp /Fo"%ROOT%\blbobjs\bdj_native_register_native.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\bdj\native\register_native.c" || echo BLB_FAIL bdj_native_register_native
cl @blb.rsp /Fo"%ROOT%\blbobjs\bdj_native_util.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\bdj\native\util.c" || echo BLB_FAIL bdj_native_util
cl @blb.rsp /Fo"%ROOT%\blbobjs\bdnav_bdid_parse.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\bdnav\bdid_parse.c" || echo BLB_FAIL bdnav_bdid_parse
cl @blb.rsp /Fo"%ROOT%\blbobjs\bdnav_bdmv_parse.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\bdnav\bdmv_parse.c" || echo BLB_FAIL bdnav_bdmv_parse
cl @blb.rsp /Fo"%ROOT%\blbobjs\bdnav_clpi_parse.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\bdnav\clpi_parse.c" || echo BLB_FAIL bdnav_clpi_parse
cl @blb.rsp /Fo"%ROOT%\blbobjs\bdnav_extdata_parse.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\bdnav\extdata_parse.c" || echo BLB_FAIL bdnav_extdata_parse
cl @blb.rsp /Fo"%ROOT%\blbobjs\bdnav_index_parse.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\bdnav\index_parse.c" || echo BLB_FAIL bdnav_index_parse
cl @blb.rsp /Fo"%ROOT%\blbobjs\bdnav_meta_parse.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\bdnav\meta_parse.c" || echo BLB_FAIL bdnav_meta_parse
cl @blb.rsp /Fo"%ROOT%\blbobjs\bdnav_mpls_parse.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\bdnav\mpls_parse.c" || echo BLB_FAIL bdnav_mpls_parse
cl @blb.rsp /Fo"%ROOT%\blbobjs\bdnav_navigation.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\bdnav\navigation.c" || echo BLB_FAIL bdnav_navigation
cl @blb.rsp /Fo"%ROOT%\blbobjs\bdnav_sound_parse.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\bdnav\sound_parse.c" || echo BLB_FAIL bdnav_sound_parse
cl @blb.rsp /Fo"%ROOT%\blbobjs\bdnav_uo_mask.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\bdnav\uo_mask.c" || echo BLB_FAIL bdnav_uo_mask
cl @blb.rsp /Fo"%ROOT%\blbobjs\decoders_graphics_controller.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\decoders\graphics_controller.c" || echo BLB_FAIL decoders_graphics_controller
cl @blb.rsp /Fo"%ROOT%\blbobjs\decoders_graphics_processor.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\decoders\graphics_processor.c" || echo BLB_FAIL decoders_graphics_processor
cl @blb.rsp /Fo"%ROOT%\blbobjs\decoders_ig_decode.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\decoders\ig_decode.c" || echo BLB_FAIL decoders_ig_decode
cl @blb.rsp /Fo"%ROOT%\blbobjs\decoders_m2ts_demux.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\decoders\m2ts_demux.c" || echo BLB_FAIL decoders_m2ts_demux
cl @blb.rsp /Fo"%ROOT%\blbobjs\decoders_m2ts_filter.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\decoders\m2ts_filter.c" || echo BLB_FAIL decoders_m2ts_filter
cl @blb.rsp /Fo"%ROOT%\blbobjs\decoders_pes_buffer.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\decoders\pes_buffer.c" || echo BLB_FAIL decoders_pes_buffer
cl @blb.rsp /Fo"%ROOT%\blbobjs\decoders_pg_decode.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\decoders\pg_decode.c" || echo BLB_FAIL decoders_pg_decode
cl @blb.rsp /Fo"%ROOT%\blbobjs\decoders_rle.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\decoders\rle.c" || echo BLB_FAIL decoders_rle
cl @blb.rsp /Fo"%ROOT%\blbobjs\decoders_textst_decode.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\decoders\textst_decode.c" || echo BLB_FAIL decoders_textst_decode
cl @blb.rsp /Fo"%ROOT%\blbobjs\decoders_textst_render.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\decoders\textst_render.c" || echo BLB_FAIL decoders_textst_render
cl @blb.rsp /Fo"%ROOT%\blbobjs\disc_aacs.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\disc\aacs.c" || echo BLB_FAIL disc_aacs
cl @blb.rsp /Fo"%ROOT%\blbobjs\disc_bdplus.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\disc\bdplus.c" || echo BLB_FAIL disc_bdplus
cl @blb.rsp /Fo"%ROOT%\blbobjs\disc_dec.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\disc\dec.c" || echo BLB_FAIL disc_dec
cl @blb.rsp /Fo"%ROOT%\blbobjs\disc_disc.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\disc\disc.c" || echo BLB_FAIL disc_disc
cl @blb.rsp /Fo"%ROOT%\blbobjs\disc_properties.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\disc\properties.c" || echo BLB_FAIL disc_properties
cl @blb.rsp /Fo"%ROOT%\blbobjs\disc_udf_fs.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\disc\udf_fs.c" || echo BLB_FAIL disc_udf_fs
cl @blb.rsp /Fo"%ROOT%\blbobjs\hdmv_hdmv_vm.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\hdmv\hdmv_vm.c" || echo BLB_FAIL hdmv_hdmv_vm
cl @blb.rsp /Fo"%ROOT%\blbobjs\hdmv_mobj_parse.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\hdmv\mobj_parse.c" || echo BLB_FAIL hdmv_mobj_parse
cl @blb.rsp /Fo"%ROOT%\blbobjs\hdmv_mobj_print.obj" "%ROOT%\libbluray-1.3.4\src\libbluray\hdmv\mobj_print.c" || echo BLB_FAIL hdmv_mobj_print
cl @blb.rsp /Fo"%ROOT%\blbobjs\stub_array.obj" "%ROOT%\libbluray-1.3.4\src\util\array.c" || echo BLB_FAIL stub_array
cl @blb.rsp /Fo"%ROOT%\blbobjs\stub_bits.obj" "%ROOT%\libbluray-1.3.4\src\util\bits.c" || echo BLB_FAIL stub_bits
cl @blb.rsp /Fo"%ROOT%\blbobjs\stub_event_queue.obj" "%ROOT%\libbluray-1.3.4\src\util\event_queue.c" || echo BLB_FAIL stub_event_queue
cl @blb.rsp /Fo"%ROOT%\blbobjs\stub_logging.obj" "%ROOT%\libbluray-1.3.4\src\util\logging.c" || echo BLB_FAIL stub_logging
cl @blb.rsp /Fo"%ROOT%\blbobjs\stub_mutex.obj" "%ROOT%\libbluray-1.3.4\src\util\mutex.c" || echo BLB_FAIL stub_mutex
cl @blb.rsp /Fo"%ROOT%\blbobjs\stub_refcnt.obj" "%ROOT%\libbluray-1.3.4\src\util\refcnt.c" || echo BLB_FAIL stub_refcnt
cl @blb.rsp /Fo"%ROOT%\blbobjs\stub_strutl.obj" "%ROOT%\libbluray-1.3.4\src\util\strutl.c" || echo BLB_FAIL stub_strutl
cl @blb.rsp /Fo"%ROOT%\blbobjs\stub_time.obj" "%ROOT%\libbluray-1.3.4\src\util\time.c" || echo BLB_FAIL stub_time
cl @blb.rsp /Fo"%ROOT%\blbobjs\stub_dir_win32.obj" "%ROOT%\libbluray-1.3.4\src\file\dir_win32.c" || echo BLB_FAIL stub_dir_win32
cl @blb.rsp /Fo"%ROOT%\blbobjs\stub_dirs_win32.obj" "%ROOT%\libbluray-1.3.4\src\file\dirs_win32.c" || echo BLB_FAIL stub_dirs_win32
cl @blb.rsp /Fo"%ROOT%\blbobjs\stub_dl_win32.obj" "%ROOT%\libbluray-1.3.4\src\file\dl_win32.c" || echo BLB_FAIL stub_dl_win32
cl @blb.rsp /Fo"%ROOT%\blbobjs\stub_file_win32.obj" "%ROOT%\libbluray-1.3.4\src\file\file_win32.c" || echo BLB_FAIL stub_file_win32
cl @blb.rsp /Fo"%ROOT%\blbobjs\stub_file.obj" "%ROOT%\libbluray-1.3.4\src\file\file.c" || echo BLB_FAIL stub_file
cl @blb.rsp /Fo"%ROOT%\blbobjs\stub_filesystem.obj" "%ROOT%\libbluray-1.3.4\src\file\filesystem.c" || echo BLB_FAIL stub_filesystem
cl @blb.rsp /Fo"%ROOT%\blbobjs\stub_mount.obj" "%ROOT%\libbluray-1.3.4\src\file\mount.c" || echo BLB_FAIL stub_mount
cl @blb.rsp /Fo"%ROOT%\blbobjs\stub_jni_stubs.obj" "%ROOT%\extra_inc\jni_stubs.c" || echo BLB_FAIL stub_jni_stubs
set OBJCNT=0
for %%f in ("%ROOT%\blbobjs\*.obj") do set /a OBJCNT+=1
rem 52 sources: libbluray's cl-built tree (bluray.c .. jni_stubs.c).
if %OBJCNT% LSS 52 ( echo BLB_OBJ_MISSING %OBJCNT%/52 & exit /b 1 )
lib /nologo /out:"%ROOT%\pref\lib\libbluray.lib" *.obj || ( echo BLB_LIB_FAIL & exit /b 1 )
echo LIBBLURAY_WIN_OK
