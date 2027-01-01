#!/bin/bash
# Static Linux build of the ChunkEncoder minimal ffmpeg.
# Full chain into ./prefix: freetype, fribidi, libunibreak, harfbuzz, libass,
# aom, dav1d, svt-av1, x264, zimg, libvmaf, udfread, libbluray, then ffmpeg.
set -e
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
PFX="$ROOT/prefix"
SRC="$ROOT/src"
mkdir -p "$SRC" "$PFX"
export PKG_CONFIG_PATH="$PFX/lib/pkgconfig:$PFX/lib/x86_64-linux-gnu/pkgconfig"
JOBS=$(nproc)

fetch() { # fetch <url> <sha256-or--> <file>
  local url="$1" sha="$2" out="$SRC/$3"
  if [ ! -f "$out" ]; then curl -fSL --retry 3 -o "$out" "$url"; fi
  if [ "$sha" != "-" ]; then echo "$sha  $out" | sha256sum -c - >/dev/null; fi
}

# Extract a tarball into $SRC and echo the resulting source directory.
# Top-level directory names differ per host (github archives use repo-branch or
# repo-tag, gitlab uses project-tag, googlesource +archive has NO top dir, release
# tarballs use project-version), so the directory is glob-detected instead of assumed.
extract() { # extract <tarball-in-src> <glob>
  local t="$SRC/$1" pat="$2" d
  d=$(find "$SRC" -maxdepth 1 -type d -name "$pat" -not -name "*-build" | head -1)
  if [ -z "$d" ]; then
    tar -xf "$t" -C "$SRC"
    d=$(find "$SRC" -maxdepth 1 -type d -name "$pat" -not -name "*-build" | head -1)
  fi
  if [ -z "$d" ]; then echo "extract: no dir matching $pat in $SRC" >&2; exit 1; fi
  echo "$d"
}

# Run a build stage with full output capture. v0.1.12 lesson: under set -e a
# stage that exits 1 with its stdout on /dev/null kills the run with ZERO
# diagnostic (CI linux run 53010030328 died right after the fribidi warning
# with no error anywhere). Every stage now logs to src/stage-<name>.log and
# prints a named marker: OK, or FAILED + the last 40 lines.
run_stage() { # run_stage <name> <command...>
  local name="$1"; shift
  local log="$ROOT/src/stage-$name.log"
  if ( "$@" ) >"$log" 2>&1; then
    echo "=== STAGE OK: $name ==="
  else
    echo "=== STAGE FAILED: $name (last 40 lines of $log) ==="
    tail -40 "$log"
    exit 1
  fi
}

# --- freetype (cmake, static) ---
fetch "https://download.savannah.gnu.org/releases/freetype/freetype-2.13.3.tar.xz" "-" "freetype.tar.xz"
FT_DIR=$(extract "freetype.tar.xz" "freetype-2.13.3")
run_stage freetype-configure cmake -S "$FT_DIR" -B "$SRC/freetype-build" -DCMAKE_INSTALL_PREFIX="$PFX" \
  -DBUILD_SHARED_LIBS=OFF -DFT_DISABLE_ZLIB=ON -DFT_DISABLE_PNG=ON -DFT_DISABLE_BZIP2=ON -DCMAKE_BUILD_TYPE=Release
run_stage freetype-build cmake --build "$SRC/freetype-build" --parallel "$JOBS"
run_stage freetype-install cmake --install "$SRC/freetype-build"

# --- fribidi (autotools) ---
fetch "https://github.com/fribidi/fribidi/releases/download/v1.0.16/fribidi-1.0.16.tar.xz" \
  "1b1cde5b235d40479e91be2f0e88a309e3214c8ab470ec8a2744d82a5a9ea05c" "fribidi.tar.xz"
FR_DIR=$(extract "fribidi.tar.xz" "fribidi-1.0.16")
run_stage fribidi bash -c "cd '$FR_DIR' && ./configure --prefix='$PFX' --disable-shared --enable-static CFLAGS='-O2' && make -j$JOBS && make install"

# --- libunibreak (autotools release tarball; savannah 404s, macports mirror serves it) ---
fetch "https://distfiles.macports.org/libunibreak/libunibreak-7.0.tar.gz" \
  "8c9a6e121736cd0d5c890ae3ae96f3f4010a19aa040f1dbded833a62a87717d3" "libunibreak.tar.gz"
LU_DIR=$(extract "libunibreak.tar.gz" "libunibreak-7.0")
run_stage libunibreak bash -c "cd '$LU_DIR' && ./configure --prefix='$PFX' --disable-shared --enable-static && make -j$JOBS && make install"

# --- harfbuzz (meson) ---
fetch "https://github.com/harfbuzz/harfbuzz/archive/refs/tags/11.2.1.tar.gz" \
  "057d5754c3ac0c499bbf4d729d52acf134c7bb4ba8868ba22e84ae96bc272816" "harfbuzz.tar.gz"
HB_DIR=$(extract "harfbuzz.tar.gz" "harfbuzz-11.2.1")
if ! command -v meson >/dev/null; then
  fetch "https://github.com/mesonbuild/meson/releases/download/1.6.1/meson-1.6.1.tar.gz" \
    "1eca49eb6c26d58bbee67fd3337d8ef557c0804e30a6d16bfdf269db997464de" "meson.tar.gz"
  extract "meson.tar.gz" "meson-1.6.1" >/dev/null
  mkdir -p "$ROOT/tools_bin"
  printf '#!/bin/bash\nexec python3 %s/src/meson-1.6.1/meson.py "$@"\n' "$ROOT" > "$ROOT/tools_bin/meson"
  chmod +x "$ROOT/tools_bin/meson"
  export PATH="$ROOT/tools_bin:$PATH"
fi
# A build dir configured by a DIFFERENT meson version makes `meson setup` fail
# ("build.dat references functions or classes that don't exist") - and with the
# old >/dev/null hiding that killed the run with zero output (v0.1.12). Stamp
# the meson version and wipe the meson build dirs whenever it changes.
MESON_VER=$(meson --version 2>/dev/null || echo unknown)
if [ "$(cat "$SRC/.meson-version" 2>/dev/null)" != "$MESON_VER" ]; then
  echo "meson version changed -> $(cat "$SRC/.meson-version" 2>/dev/null || echo none) to $MESON_VER, wiping meson build dirs"
  rm -rf "$SRC"/harfbuzz-*/build "$SRC"/libass-*/build "$SRC"/dav1d-*/build "$SRC"/vmaf-*/libvmaf/build
  echo "$MESON_VER" > "$SRC/.meson-version"
fi
run_stage harfbuzz bash -c "cd '$HB_DIR' && meson setup build --prefix='$PFX' --default-library=static && ninja -C build && ninja -C build install"

# --- libass (meson, no fontconfig: platform font provider) ---
fetch "https://github.com/libass/libass/archive/refs/heads/master.tar.gz" \
  "967032f213608ea856901f53341d79666651aff1ae9ad9a047c73fccfff79018" "libass.tar.gz"
LA_DIR=$(extract "libass.tar.gz" "libass-*")
run_stage libass bash -c "cd '$LA_DIR' && meson setup build --prefix='$PFX' --default-library=static -Dfontconfig=disabled -Drequire-system-font-provider=false && ninja -C build && ninja -C build install"

# --- bzip2 (Makefile-only build, static lib into prefix) ---
fetch "https://sourceware.org/pub/bzip2/bzip2-1.0.8.tar.gz" "-" "bzip2.tar.gz"
BZ_DIR=$(extract "bzip2.tar.gz" "bzip2-1.0.8")
run_stage bzip2 bash -c "cd '$BZ_DIR' && make -j$JOBS libbz2.a && install -m 644 libbz2.a '$PFX/lib/' && install -Dm 644 bzlib.h '$PFX/include/bzlib.h'"

# --- libpng (autotools, static; libass embeds PNG glyphs) ---
fetch "https://download.sourceforge.net/libpng/libpng-1.6.44.tar.xz" "-" "libpng.tar.xz"
LP_DIR=$(extract "libpng.tar.xz" "libpng-1.6.44")
run_stage libpng bash -c "cd '$LP_DIR' && ./configure --prefix='$PFX' --disable-shared --enable-static && make -j$JOBS && make install"

# --- aom v3.9.1 (cmake; googlesource +archive has NO top-level dir) ---
fetch "https://aomedia.googlesource.com/aom/+archive/v3.9.1.tar.gz" "-" "aom.tar.gz"
if [ ! -f "$SRC/aom-3.9.1/CMakeLists.txt" ]; then
  rm -rf "$SRC/aom-3.9.1"; mkdir -p "$SRC/aom-3.9.1"; tar -xf "$SRC/aom.tar.gz" -C "$SRC/aom-3.9.1"
fi
AO_DIR="$SRC/aom-3.9.1"
run_stage aom-configure cmake -S "$AO_DIR" -B "$SRC/aom-build" -DCMAKE_INSTALL_PREFIX="$PFX" \
  -DBUILD_SHARED_LIBS=OFF -DENABLE_TESTS=OFF -DENABLE_TOOLS=OFF -DENABLE_EXAMPLES=OFF -DCMAKE_BUILD_TYPE=Release
run_stage aom-build cmake --build "$SRC/aom-build" --parallel "$JOBS"
run_stage aom-install cmake --install "$SRC/aom-build"

# --- dav1d 1.5.1 (meson) ---
fetch "https://code.videolan.org/videolan/dav1d/-/archive/1.5.1/dav1d-1.5.1.tar.bz2" "-" "dav1d.tar.bz2"
DV_DIR=$(extract "dav1d.tar.bz2" "dav1d-1.5.1")
run_stage dav1d bash -c "cd '$DV_DIR' && meson setup build --prefix='$PFX' --default-library=static && ninja -C build && ninja -C build install"

# --- svt-av1 v4.3.0 (cmake) ---
fetch "https://gitlab.com/AOMediaCodec/SVT-AV1/-/archive/v4.3.0/SVT-AV1-v4.3.0.tar.gz" "-" "svt.tar.gz"
SV_DIR=$(extract "svt.tar.gz" "SVT-AV1-*")
# v4.3.0 puts the cmake entry at the repo ROOT (Build/ holds only helper
# cmake modules and platform scripts), so configure from the root.
run_stage svt-configure cmake -S "$SV_DIR" -B "$SRC/svt-build" -DCMAKE_INSTALL_PREFIX="$PFX" \
  -DBUILD_SHARED_LIBS=OFF -DCMAKE_BUILD_TYPE=Release
run_stage svt-build cmake --build "$SRC/svt-build" --parallel "$JOBS"
run_stage svt-install cmake --install "$SRC/svt-build"

# --- x264 stable (autotools via sh) ---
fetch "https://code.videolan.org/videolan/x264/-/archive/stable/x264-stable.tar.bz2" \
  "740126cb48549ca4e2f09b4ae13beed592d5b54744044e38f28662fd96d0ba56" "x264.tar.bz2"
X2_DIR=$(extract "x264.tar.bz2" "x264-*")
run_stage x264 bash -c "cd '$X2_DIR' && ./configure --prefix='$PFX' --disable-shared --enable-static --enable-pic && make -j$JOBS && make install"

# --- zimg (cmake) ---
fetch "https://github.com/sekrit-twc/zimg/archive/refs/heads/master.tar.gz" "-" "zimg.tar.gz"
ZI_DIR=$(extract "zimg.tar.gz" "zimg-*")
# zimg master is autotools (configure.ac + autogen.sh), there is no CMakeLists.txt.
# Its graphengine lives in a git submodule that GitHub tarballs ship empty;
# fetch it into the submodule path so Makefile.am's sources exist.
if [ ! -f "$ZI_DIR/graphengine/graphengine/cpuinfo.cpp" ]; then
  fetch "https://github.com/sekrit-twc/graphengine/archive/refs/heads/master.tar.gz" "-" "graphengine.tar.gz"
  tar -xf "$SRC/graphengine.tar.gz" -C "$ZI_DIR/graphengine" --strip-components=1
fi
run_stage zimg bash -c "cd '$ZI_DIR' && ./autogen.sh && ./configure --prefix='$PFX' --disable-shared --enable-static && make -j$JOBS && make install"

# --- libvmaf (meson; needs zimg installed first) ---
fetch "https://github.com/Netflix/vmaf/archive/refs/heads/master.tar.gz" "-" "vmaf.tar.gz"
VM_DIR=$(extract "vmaf.tar.gz" "vmaf-*")
run_stage libvmaf bash -c "cd '$VM_DIR/libvmaf' && meson setup build --prefix='$PFX' --default-library=static && ninja -C build && ninja -C build install"

# --- udfread 1.1.2 + libbluray 1.3.4 (autotools) ---
fetch "https://code.videolan.org/videolan/libudfread/-/archive/1.1.2/libudfread-1.1.2.tar.bz2" "-" "udfread.tar.bz2"
UD_DIR=$(extract "udfread.tar.bz2" "libudfread-*")
run_stage udfread bash -c "cd '$UD_DIR' && if [ ! -f configure ]; then if [ -f autogen.sh ]; then ./autogen.sh; else autoreconf -i; fi; fi && ./configure --prefix='$PFX' --disable-shared --enable-static && make -j$JOBS && make install"
# --- libxml2 (libbluray needs it for BDMV XML; static into prefix) ---
fetch "https://download.gnome.org/sources/libxml2/2.12/libxml2-2.12.10.tar.xz" "-" "libxml2.tar.xz"
LX_DIR=$(extract "libxml2.tar.xz" "libxml2-2.12.10")
run_stage libxml2 bash -c "cd '$LX_DIR' && ./configure --prefix='$PFX' --disable-shared --enable-static --without-python --with-zlib && make -j$JOBS && make install"

# --- expat (fontconfig dependency; static) ---
fetch "https://github.com/libexpat/libexpat/releases/download/R_2_6_4/expat-2.6.4.tar.xz" "-" "expat.tar.xz"
EX_DIR=$(extract "expat.tar.xz" "expat-2.6.4")
run_stage expat bash -c "cd '$EX_DIR' && ./configure --prefix='$PFX' --disable-shared --enable-static && make -j$JOBS && make install"

# --- fontconfig (libbluray.a references Fc* symbols and its .pc requires it; static) ---
fetch "https://freedesktop.org/software/fontconfig/release/fontconfig-2.15.0.tar.xz" "-" "fontconfig.tar.xz"
FC_DIR=$(extract "fontconfig.tar.xz" "fontconfig-2.15.0")
run_stage fontconfig bash -c "cd '$FC_DIR' && ./configure --prefix='$PFX' --disable-shared --enable-static && make -j$JOBS && make install"

fetch "https://download.videolan.org/pub/videolan/libbluray/1.3.4/libbluray-1.3.4.tar.bz2" "-" "libbluray.tar.bz2"
LB_DIR=$(extract "libbluray.tar.bz2" "libbluray-1.3.4")
# libbluray's internal global dec_init collides with ffmpeg's own fftools/ffmpeg_dec.o
# dec_init at the static link (multiple definition). The symbol is private to
# libbluray (declared in its dec.h, called only inside the lib), so rename it
# across the lib sources before building.
sed -i 's/\bdec_init\b/bd_dec_init/g' $(find "$LB_DIR/src" -name '*.c' -o -name '*.h')
run_stage libbluray bash -c "cd '$LB_DIR' && ./configure --prefix='$PFX' --disable-shared --enable-static --disable-examples --disable-bdjava-jar && make -j$JOBS && make install"

# ffmpeg's configure link tests use the non-static pkg-config --libs, so every
# Requires.private dependency (udfread, fontconfig, harfbuzz, freetype, xml2 for
# libbluray; the libass chain; zimg for libvmaf) shows up as undefined symbols and
# the check reports the package "not found". Fold the static closure into Libs and
# empty Requires.private so both the checks and the final link see everything.
for pc in "$PFX"/lib/pkgconfig/*.pc "$PFX"/lib/x86_64-linux-gnu/pkgconfig/*.pc; do
  [ -f "$pc" ] || continue
  reqs=$(sed -n 's/^Requires.private:[ \t]*//p' "$pc")
  [ -n "$reqs" ] || continue
  name=$(basename "$pc" .pc)
  extra=$(pkg-config --libs --static "$name" 2>/dev/null)
  [ -n "$extra" ] || continue
  sed -i "s|^Libs: \(.*\)|Libs: \1 $extra|" "$pc"
  sed -i 's|^Requires.private:.*|Requires.private:|' "$pc"
done

# --- ffmpeg ---
# Master tarball as of 2026-12-27 (the tree ChunkEncoder ships); live master drifts,
# so no sha pin here - re-pin versions.txt after the first clean rebuild.
fetch "https://github.com/FFmpeg/FFmpeg/archive/refs/heads/master.tar.gz" "-" "ffmpeg-master.tar.gz"
# Build in FFmpeg-master directly: on case-insensitive mounts (DrvFs /mnt/g)
# renaming FFmpeg-master to ffmpeg-master collides with itself.
if [ ! -f "$SRC/FFmpeg-master/configure" ]; then
  rm -rf "$SRC/FFmpeg-master"
  tar -xf "$SRC/ffmpeg-master.tar.gz" -C "$SRC"
fi
# CPU targeting: NO --cpu (it sets -march=<cpu> for the C code: with
# skylake-avx512 gcc emits EVEX in C loops -> SIGILL on pre-AVX512 CPUs).
# --enable-avx2/--enable-avx512 compile the full asm ladder regardless of
# the build runner; runtime-cpudetect (default) dispatches per CPU, and the
# C baseline stays x86-64/SSE2 so the binary runs on any x86-64.
run_stage ffmpeg-configure bash -c "cd '$SRC/FFmpeg-master' && ./configure --prefix='$PFX' --disable-shared --enable-static --disable-doc --disable-network \
  --enable-gpl --enable-libvmaf --enable-libdav1d --enable-libsvtav1 --enable-libx264 \
  --enable-libaom --enable-libbluray --enable-libass --enable-avx2 --enable-avx512 --disable-everything \
  --enable-decoder=rawvideo,yuv4mpegpipe,wrapped_avframe,libdav1d,libaom_av1,hevc,h264,mpeg4,vp9,opus,truehd,ac3,eac3,dca,flac,pcm_s16le,pcm_s24le,pcm_s16be,pcm_s24be,png,mjpeg,subrip,dvdsub,hdmv_pgs_subtitle,ass,av1,aac,mp1,mp2,mp3,amrnb,amrwb,wma,wmv1,wmv2,vorbis,theora,alac,ape,wv \
  --enable-parser=h264,hevc,vp9,mpeg4video,mpeg2video \
  --enable-encoder=libsvtav1,libaom_av1,wrapped_avframe,rawvideo,ffv1,flac,pcm_s16le,pcm_s24le,png,srt,ass,opus,aac,ac3,libx264 \
  --enable-indev=lavfi \
  --enable-demuxer=ivf,matroska,mov,mp4,bluray,concat,ffmetadata,image2,image2pipe,srt,matroska_audio,rawvideo,yuv4mpegpipe,lavfi,avi,mpegts,mpegps,ogg,asf,vob,flv,wav,amr,dts \
  --enable-muxer=matroska,mp4,ipod,ivf,rawvideo,yuv4mpegpipe,srt,null,matroska_audio,avi,wav,mpegts,asf,webm,image2 \
  --enable-filter=scale,format,gblur,ssim,signalstats,tblend,select,split,metadata,nullsink,setpts,fps,hqdn3d,aresample,aformat,anull,atrim,afade,volumedetect,astats,overlay,libvmaf,subtitles,testsrc2,testsrc,smptebars,color,sine,scdet,showinfo,psnr \
  --enable-bsf=setts,extract_extradata \
  --enable-protocol=file,pipe,bluray,data \
  --extra-cflags=-I'$PFX/include' \
  --extra-ldflags='-L$PFX/lib -L$PFX/lib/x86_64-linux-gnu -lzimg -lstdc++ -pthread' \
  --extra-libs='-lass -lharfbuzz -lfribidi -lunibreak -lfreetype -lpng16 -lz -lbz2 -lstdc++ -lgcc'"
run_stage ffmpeg-make bash -c "cd '$SRC/FFmpeg-master' && make -j$JOBS"
echo "BUILD_OK: $SRC/FFmpeg-master/ffmpeg"