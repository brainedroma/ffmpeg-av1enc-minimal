#!/bin/bash
# Static Linux build of the ChunkEncoder minimal ffmpeg.
# Chain: freetype -> fribidi -> libunibreak -> harfbuzz -> libass -> ffmpeg.
# Everything static into ./prefix; ffmpeg links it all statically.
set -e
ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
PFX="$ROOT/prefix"
SRC="$ROOT/src"
mkdir -p "$SRC" "$PFX"
export PKG_CONFIG_PATH="$PFX/lib/pkgconfig:$PFX/lib/x86_64-linux-gnu/pkgconfig"
JOBS=$(nproc)

fetch() { # fetch <url> <sha256-or-> <file>
  local url="$1" sha="$2" out="$SRC/$3"
  if [ ! -f "$out" ]; then curl -sL -o "$out" "$url"; fi
  if [ "$sha" != "-" ]; then echo "$sha  $out" | sha256sum -c - >/dev/null; fi
}

# --- freetype (cmake, static) ---
fetch "https://download.savannah.gnu.org/releases/freetype/freetype-2.13.3.tar.xz" "-" "freetype.tar.xz"
[ -d "$SRC/freetype-2.13.3" ] || tar -xJf "$SRC/freetype.tar.xz" -C "$SRC"
cmake -S "$SRC/freetype-2.13.3" -B "$SRC/freetype-build" -DCMAKE_INSTALL_PREFIX="$PFX" \
  -DBUILD_SHARED_LIBS=OFF -DFT_WITH_ZLIB=OFF -DFT_WITH_PNG=OFF -DCMAKE_BUILD_TYPE=Release >/dev/null
cmake --build "$SRC/freetype-build" --parallel "$JOBS" >/dev/null
cmake --install "$SRC/freetype-build" >/dev/null

# --- fribidi (autotools) ---
fetch "https://github.com/fribidi/fribidi/releases/download/v1.0.16/fribidi-1.0.16.tar.xz" \
  "1b1cde5b235d40479e91be2f0e88a309e3214c8ab470ec8a2744d82a5a9ea05c" "fribidi.tar.xz"
[ -d "$SRC/fribidi-1.0.16" ] || tar -xJf "$SRC/fribidi.tar.xz" -C "$SRC"
( cd "$SRC/fribidi-1.0.16" && ./configure --prefix="$PFX" --disable-shared --enable-static --without-glib CFLAGS="-O2" >/dev/null && make -j"$JOBS" >/dev/null && make install >/dev/null )

# --- libunibreak (autotools release tarball) ---
fetch "https://download.savannah.nongnu.org/releases/libunibreak/libunibreak-7.0.tar.gz" \
  "8c9a6e121736cd0d5c890ae3ae96f3f4010a19aa040f1dbded833a62a87717d3" "libunibreak.tar.gz"
[ -d "$SRC/libunibreak-7.0" ] || tar -xzf "$SRC/libunibreak.tar.gz" -C "$SRC"
( cd "$SRC/libunibreak-7.0" && ./configure --prefix="$PFX" --disable-shared --enable-static >/dev/null && make -j"$JOBS" >/dev/null && make install >/dev/null )

# --- harfbuzz (meson) ---
fetch "https://github.com/harfbuzz/harfbuzz/archive/refs/tags/11.2.1.tar.gz" \
  "057d5754c3ac0c499bbf4d729d52acf134c7bb4ba8868ba22e84ae96bc272816" "harfbuzz.tar.gz"
[ -d "$SRC/harfbuzz-11.2.1" ] || tar -xzf "$SRC/harfbuzz.tar.gz" -C "$SRC"
if ! command -v meson >/dev/null; then
  fetch "https://github.com/mesonbuild/meson/releases/download/1.6.1/meson-1.6.1.tar.gz" \
    "1eca49eb6c26d58bbee67fd3337d8ef557c0804e30a6d16bfdf269db997464de" "meson.tar.gz"
  [ -d "$SRC/meson-1.6.1" ] || tar -xzf "$SRC/meson.tar.gz" -C "$SRC"
  mkdir -p "$ROOT/tools_bin"
  printf '#!/bin/bash\nexec python3 %s/src/meson-1.6.1/meson.py "$@"\n' "$ROOT" > "$ROOT/tools_bin/meson"
  chmod +x "$ROOT/tools_bin/meson"
  export PATH="$ROOT/tools_bin:$PATH"
fi
( cd "$SRC/harfbuzz-11.2.1" && meson setup build --prefix="$PFX" --default-library=static >/dev/null && ninja -C build >/dev/null && ninja -C build install >/dev/null )

# --- libass (meson, no fontconfig: DirectWrite/CoreText/fallback per platform) ---
fetch "https://github.com/libass/libass/archive/refs/heads/master.tar.gz" \
  "967032f213608ea856901f53341d79666651aff1ae9ad9a047c73fccfff79018" "libass.tar.gz"
[ -d "$SRC/libass-master" ] || tar -xzf "$SRC/libass.tar.gz" -C "$SRC"
( cd "$SRC/libass-master" && meson setup build --prefix="$PFX" --default-library=static -Dfontconfig=disabled -Drequire-system-font-provider=false >/dev/null && ninja -C build >/dev/null && ninja -C build install >/dev/null )

# --- remaining deps: aom, dav1d, svt-av1, x264, vmaf, zimg, libbluray, libudfread ---
# Built by the CI workflow (build.yml) with the pinned versions in versions.txt;
# locally run the same commands as .github/workflows/build.yml, linux job.

# --- ffmpeg ---
fetch "https://github.com/FFmpeg/FFmpeg/archive/refs/heads/master.tar.gz" \
  "07804bd79e538bbf6f128ae7c2c09d61a884cb2c13ee9a4bd97baf1c8ab0c1c3" "ffmpeg-master.tar.gz"
[ -d "$SRC/ffmpeg-master" ] || tar -xzf "$SRC/ffmpeg-master.tar.gz" -C "$SRC" && mv "$SRC/FFmpeg-master" "$SRC/ffmpeg-master" 2>/dev/null || true
cd "$SRC/ffmpeg-master"
./configure --prefix="$PFX" --disable-shared --enable-static --disable-doc --disable-network \
  --enable-gpl --enable-libvmaf --enable-libdav1d --enable-libsvtav1 --enable-libx264 \
  --enable-libaom --enable-libbluray --enable-libass --disable-x86asm --disable-everything \
  --enable-decoder=rawvideo,yuv4mpegpipe,wrapped_avframe,libdav1d,libaom_av1,hevc,h264,mpeg4,vp9,opus,truehd,ac3,eac3,dca,flac,pcm_s16le,pcm_s24le,pcm_s16be,pcm_s24be,png,mjpeg,subrip,dvdsub,hdmv_pgs_subtitle,ass,av1,aac,mp1,mp2,mp3,amrnb,amrwb,wma,wmv1,wmv2,vorbis,theora,alac,ape,wv \
  --enable-parser=h264,hevc,vp9,mpeg4video,mpeg2video \
  --enable-encoder=libsvtav1,libaom_av1,wrapped_avframe,rawvideo,ffv1,flac,pcm_s16le,pcm_s24le,png,srt,ass,opus,aac,ac3,libx264 \
  --enable-indev=lavfi \
  --enable-demuxer=ivf,matroska,mov,mp4,bluray,concat,ffmetadata,image2,image2pipe,srt,matroska_audio,rawvideo,yuv4mpegpipe,lavfi,avi,mpegts,mpegps,ogg,asf,vob,flv,wav,amr,dts \
  --enable-muxer=matroska,mp4,ipod,ivf,rawvideo,yuv4mpegpipe,srt,null,matroska_audio,avi,wav,mpegts,asf,webm,image2 \
  --enable-filter=scale,format,gblur,ssim,signalstats,tblend,select,split,metadata,nullsink,setpts,fps,hqdn3d,aresample,aformat,anull,atrim,afade,volumedetect,astats,overlay,libvmaf,subtitles,testsrc2,testsrc,smptebars,color,sine,scdet,showinfo,psnr \
  --enable-bsf=setts,extract_extradata \
  --enable-protocol=file,pipe,bluray,data \
  --extra-cflags=-I"$PFX/include" \
  --extra-ldflags="-L$PFX/lib -L$PFX/lib/x86_64-linux-gnu -lzimg -lstdc++ -pthread" \
  --extra-libs="-lass -lharfbuzz -lfribidi -lunibreak -lfreetype -lpng16 -lz -lbz2 -lstdc++ -lgcc"
make -j"$JOBS"
echo "BUILD_OK: $SRC/ffmpeg-master/ffmpeg"