# ffmpeg-av1enc-minimal

Reproducible builds of the minimal FFmpeg bundled with ChunkEncoder: one
`--disable-everything` source tree, re-enabled piece by piece for exactly what
the app does (~37-45 MB per static binary vs ~180 MB for a full build).

GitHub Actions builds both platforms on tag push and publishes the binaries in
the Release page; ChunkEncoder's CI downloads a pinned tag into `vendor/`.

## What is in the build

- Encoders: libsvtav1 (main AV1), libaom (AV1 reference), libx264 (10-bit;
  lossless reference intermediates + MVC 3D stacking), srt/ass/opus/aac/ac3/flac/pcm/png/ffv1/rawvideo.
- Decoders: h264, hevc, vp9, av1 (libdav1d), mpeg4, truehd, ac3, eac3, dts,
  flac, opus, aac, mp3, mp1/2, vorbis, theora, alac, ape, wma, wmv1/2, amr,
  pcm, png, mjpeg, subrip, dvdsub, hdmv_pgs_subtitle, ass.
- Filters: the ChunkEncoder closed-loop toolkit (scdet, gblur+ssim, signalstats,
  tblend, hqdn3d, libvmaf in-process, psnr, subtitles via libass for hard-subs
  burn-in, scale/format/setpts/fps/select/split/metadata/concat/overlay, lavfi
  generators) + volumedetect/astats/aresample/aformat/anull/atrim/afade.
- Demuxers/muxers: matroska, mov/mp4, bluray (libbluray), concat, ivf,
  yuv4mpegpipe, lavfi, avi, mpegts, mpegps, ogg, asf, vob, flv, wav, amr, dts,
  srt, image2; mux matroska/mp4/ipod/webm/ivf/avi/wav/mpegts/asf/srt/null.
- BSFs: setts, extract_extradata. Protocols: file, pipe, bluray, data.

## Layout

- `build-linux.sh` — static Linux build (autotools/meson chain into `prefix/`).
- `build-windows.cmd` — MSVC build (vcpkg static for the libass chain, source
  builds for the rest), mirrors what ChunkEncoder ships today.
- `versions.txt` — pinned dependency versions + sha256 where available.
- `.github/workflows/build.yml` — tag-triggered dual-platform release.

## License

The produced ffmpeg binaries: GPL-2.0-or-later (see COPYING). The build
scripts and this repo: MIT-0 (see LICENSE).

The produced binaries are GPL-2.0+ (x264 and libbluray are in the build). The
corresponding source is this repo's build scripts plus the pinned upstream
releases listed in `versions.txt`. Scripts themselves: MIT-0.

### Source offer (GPLv2 section 3)

Every GitHub Release attaches `sources-linux.tar.gz` and `sources-windows.tar`:
the exact upstream tarballs the build fetched (FFmpeg, SVT-AV1, x264, libaom,
dav1d, libvmaf, zimg, libbluray, udfread, the libass chain, ...). Together with
the build scripts in this repo and `versions.txt` they form the complete
corresponding source for the shipped binaries. The binary zips also carry
`COPYING` and `versions.txt` inside. The Windows source archive additionally
carries the full `src/` tree and the vcpkg clone as fetched (the libass chain
comes from vcpkg master, whose commit drifts between builds — the archive
pins it per-release).

