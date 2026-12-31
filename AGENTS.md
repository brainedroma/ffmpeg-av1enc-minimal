# ffmpeg-av1enc-minimal — AGENTS.md

Minimal static FFmpeg builds (Linux + Windows) for ChunkEncoder. CI publishes
`ffmpeg-linux.zip` / `ffmpeg-windows.zip` as GitHub releases; chunk-encoder's
ci.yml is planned to download a pinned tag into `vendor/` (the "2-line switch"
from generic FFmpeg-Builds, see chunkencoder AGENTS.md "ffmpeg bundled" section).
Repo: github.com/brainedroma/ffmpeg-av1enc-minimal.

# LANGUAGE RULE (permanent, user-set 2026-12-29)
**Always respond strictly in English.** Never use Italian or Chinese characters
in replies to the user. This file may stay mixed; user-facing output is English.

# Operating rules (inherited from chunkencoder AGENTS.md)

1. **Push / tag / release only on the user's explicit words in that turn**
   ("pusha", "tagga", ...). Local commits are fine; anything landing on GitHub
   waits for a dedicated phrase. Ask first, always.
2. **Explain code changes before making them** (params, constants, "small"
   refactors included) unless the user already approved them in this or an
   earlier turn.
3. **Scratch inside the project** (`src/_*`, `target/scratch`-style), never the
   system `%TEMP%`; the user's PC gets reinstalled periodically and only project
   folders survive. Portable, self-contained tooling preferred.
4. **Short reasoning, filtered output:** keep PowerShell one-liners small, pipe
   everything through `Select-Object -First N` / `Select-String`, don't loop on
   theories — apply the practical alternative next turn.
5. **Same error twice with different local attempts → web-search before a third
   attempt.**

# Build architecture

## Linux — `build-linux.sh` (runs on ubuntu-24.04 CI; locally via WSL Debian)
- Everything static into `prefix/` (NOT `pref/` — that's the Windows tree).
- Chain: freetype, fribidi, libunibreak, harfbuzz, libass (no fontconfig,
  platform font provider), bzip2, libpng, aom v3.9.1, dav1d 1.5.1, svt-av1
  v4.3.0, x264 stable, zimg master (+ graphengine submodule fetched separately),
  libvmaf master, udfread 1.1.2, libxml2, expat, fontconfig, libbluray 1.3.4,
  then FFmpeg master.
- `fetch()` curls with `-fSL --retry 3`; some tarballs sha256-pinned, most not.
- **FFmpeg master and vmaf are fetched UNPINNED** → binaries drift between
  builds (Dec 30 vs Dec 31 snapshots differ ~2.5% in size). dav1d/aom/svt/
  x264/libbluray/udfread are effectively pinned by URL/tag.
- pkg-config trick: folds `Requires.private` static closures into `Libs:` so
  ffmpeg's configure link checks pass.
- **libbluray `dec_init` rename** (`sed` → `bd_dec_init`): libbluray's private
  `dec_init` collides with ffmpeg's `fftools/ffmpeg_dec.o` at static link
  (LNK2005/multiple definition). Windows does the same rename via pwsh.
- ffmpeg configure: `--disable-everything` + curated enable lists; binary ends
  up ~37 MB. Builds in `src/FFmpeg-master` directly (case-variant rename
  collides on DrvFs /mnt/g mounts).
- Build time on CI: ~12 min total (apt included). Linux job has been green
  since v0.1.7.

## Windows — `build-windows.cmd` (MSVC, windows-2022 CI; works locally too)
- Everything static into `pref/`; vcpkg triplet `x64-windows-static-md` for the
  libass chain (freetype harfbuzz fribidi libunibreak libass). vcpkg is cloned
  from **master every run** (unpinned ports; harfbuzz 15.1.0 as of Dec 2026);
  the "vcpkg root mismatch" warning vs VS's bundled vcpkg is harmless.
- meson/ninja via `py -m pip install --user`; user Scripts dir added to PATH
  through `sysconfig.get_path('scripts','nt_user')`. **Runner now ships Python
  3.15** — meson 1.13.1 + ninja 1.13.2 verified working on it.
- zimg: msbuild on `_msvc` projects (no CMakeLists in repo); libvmaf: meson
  (bundled pthread-win32 subproject by default); aom/svt: cmake; x264:
  autotools via Git sh + cl (`scripts/build-x264.cmd`, output in `x264out/`,
  then xcopy into `pref/`); udfread + libbluray: hand-rolled cl builds
  (`scripts/build-udfread.cmd`, `scripts/build-libbluray.cmd`, rsp files in
  `udfobjs/`/`blbobjs/`); pthreads: `scripts/libpthreadVC3.a` copied to
  `pref/lib/` (static, avoids pthreadVC2.dll dependency).
- ffmpeg configure runs under Git sh with `--pkg-config=<root>/pc.cmd` →
  `pc.ps1` shim returning fixed flags per package (SvtAv1Enc, dav1d, libvmaf,
  zimg, x264, libbluray, aom, libass, zlib). libass flags point at vcpkg's
  installed libs incl. its zlib (libzs) for libpng16.
- CRT mismatch is known and tolerated: vcpkg static-md libs are /MD, ffmpeg
  cl default is /MT → LNK4098 warnings, links fine.
- Output: `dist/ffmpeg.exe` + `dist/ffprobe.exe`; final marker `WINDOWS_BUILD_OK`.
- Stage markers `=== STAGE: ... ===` echo around every meson/ninja/cmake/cl
  stage — keep them; they saved the day on 2026-12-31.

# CI pipeline (.github/workflows/build.yml)

- **Triggers: `v*` tags + workflow_dispatch ONLY.** Pushing to main runs
  nothing. To test CI: push commit, tag `vX.Y.Z`, push tag.
- Matrix: ubuntu-24.04 (`build-linux.sh`) + windows-2022 (`build-windows.cmd`),
  `fail-fast: false`. Windows step = `choco install -y nasm make git curl`
  then `call build-windows.cmd` (shell: cmd).
- Artifact upload keeps **workspace-relative paths** inside the artifact;
  download-artifact `merge-multiple` keeps them too → after download into
  `dist/`, linux binary is at `dist/src/FFmpeg-master/ffmpeg`, windows at
  `dist/dist/ffmpeg.exe`. Release job zips via `find`-based paths.
- Linux upload globs must use **capital F**: `src/FFmpeg-master/ffmpeg`
  (Linux FS is case-sensitive; lowercase glob = zero files = failed step).
- Release job (tag runs only): zips + `gh release create` with GITHUB_TOKEN.
- Actions versions current as of Dec 2026: checkout@v5, upload-artifact@v7,
  download-artifact@v8.
- **No caching**: every run rebuilds everything from scratch (~25-40 min
  Windows, ~12 min Linux). Runner VMs are ephemeral; only the repo persists.
  The committed `blbobjs/*.obj` (53 files) are effectively dead weight —
  build-libbluray.cmd recompiles all 52 sources anyway.
- Local dev trees (`src/`, `vcpkg/`, `pref/`, `prefix/`, `x264-stable/`,
  `FFmpeg-master/`, `dist/`, ...) are **gitignored** — CI never sees them.
  To simulate a fresh CI checkout locally: delete the extracted trees +
  tarballs, then run the script.

# Hard-won lessons (2026-12-31 debugging session, v0.1.6 → v0.1.9)

1. **bsdtar on the GH windows runner**: `C:\Windows\System32\tar.exe` is
   bsdtar — NO `--force-local` (that's GNU tar). Worse: its `-j` filter
   (spawning external `bzip2 -d`) **deadlocks** on windows-2022 (44-min hang
   right after the dav1d download, run 52984791326). Fix in place:
   `USE7Z` detection + **two-pass 7-Zip extraction** (7z peels one layer per
   call: `.tar.bz2` → `.tar` → tree), `C:\Program Files\7-Zip\7z.exe` (present
   on runners and dev boxes), tar kept as fallback.
2. **Guards belong AFTER the copy that creates the file.** v0.1.8 failed with
   `X264_LIB_MISSING` because the `pref\lib\libx264.lib` check ran before the
   xcopy from `x264out\lib\`. Passed locally only because pref/ had the lib
   from earlier runs. Same trap applies to any `if not exist` freshness check.
3. **Local success ≠ CI success when dirs pre-exist.** `if not exist <dir>`
   guards skip downloads/extractions locally; CI always runs them. Always
   re-verify with the trees deleted.
4. **Job logs via API** (no gh CLI on this machine): classic PAT with `repo`
   scope. `/actions/jobs/{id}/logs` → 403 "Must have admin rights" without
   token; **BlobNotFound while a run is in progress**; `/actions/runs/{id}/logs`
   works once the run finishes OR is cancelled (cancel via
   `POST /actions/runs/{id}/cancel`). Anonymous API works for run/job/step
   status. The user supplied a classic `repo`-scope PAT in chat (ghp_... —
   literal kept out of the repo by push protection; see chat history) —
   revoke when done.
5. **udfread cgit archive** ships `udfread-version.h.in` only (configure
   generates the .h); the Windows cl build substitutes 1.1.2 into the template.
   Linux runs autoreconf instead.
6. **dav1d flakiness is real**: code.videolan.org has served empty/broken
   archives before; the script downloads + retries once if `meson.build` is
   missing, and now exits loudly (`DAV1D_SRC_MISSING`) instead of cascading.
7. **curl `-sL` without `-f`** writes HTTP error bodies into tarballs and
   exits 0. All downloads now `-fSL --retry 3`.
8. **ffmpeg version stamp quirk**: on CI, configure runs inside the repo
   checkout, so ffmpeg embeds OUR git metadata: `FFmpeg version
   git-2026-12-31-2ca1abf`. Cosmetic; locally (WSL, git not visible) it shows
   `9.1.git`.
9. **Windows ffmpeg configure drift vs Linux** (partially fixed d6f5636):
   `libaom_av1` decoder was missing on Windows (added). Remaining minor drift:
   Windows has `concat` filter + `ac3` encoder, Linux doesn't.
10. **vcpkg master drift**: unpinned clone means a future port change can break
    the libass chain with no warning. Pin the clone (commit or tag) if that bites.
11. **choco `make` = GnuWin32 3.81** on the runner; local runs used a newer
    make from chunkencoder's winbuild tools. Works, but it's a difference.
12. **Repeated vcvars64 calls** (build-windows.cmd + each sub-script) inflate
    PATH each time; suspected contributor to a past "The input line is too
    long" cascade. Harmless so far; don't add more vcvars calls.
13. **`move src/X → target` NESTS when target already exists.** v0.1.9 died
    with UDFREAD_SRC_MISSING because a partial libudfread tree (15 files:
    headers + autotools, no .c sources) was accidentally committed under
    `udfread/` — CI checkout had it, so `move src\libudfread-1.1.2 udfread`
    landed the extraction at `udfread\libudfread-1.1.2\...` instead of
    renaming. Locally it worked because the sim had deleted udfread/ first.
    Fixed: `udfread/` untracked + gitignored, and the script now `rmdir`s the
    target before moving. Audit other `move`-based staging the same way
    (libbluray/x264/FFmpeg targets are gitignored, so they're safe).

# VMAF / models (verified in shipped binaries, 2026-12-31)

- Both local (Dec 30) and CI v0.1.6+ Linux binaries embed the full model set,
  compiled in (JSON payloads + zlib-compressed blobs; `score_transform` ×63):
  `vmaf_v0.6.1` (+neg), `vmaf_4k_v0.6.1` (+neg), `vmaf_b_v0.6.3`,
  **`vmaf_v1.0.16` family** (8 variants: 1d5h/3d0h/5d0h ± hfr, ±2160) and
  **`hdr_vmaf_v1.1.8` family** (same 8 variants).
- ChunkEncoder relies on these being embedded ("libvmaf default (v0.6.1)",
  "v1.1.8 HDR models compiled into libvmaf"); user's "vmaf 1.0.6" = the
  v1.0.16 family. No external model files needed.
- libvmaf needs zimg linked for HDR (ICtCp conversion) — both builds link it.
- The Dec-30 local binary LACKS fontconfig (added to build-linux.sh Dec 31
  03:10, after that build); the CI binary has it. CI binaries are the superset.

# Current state (2026-12-31 ~17:55 local)

- main @ udfread-untrack commit; tags v0.1.6 → v0.1.10 pushed.
- Run history: v0.1.6 = both failed (artifact globs); v0.1.7 = linux green,
  windows hung at tar (cancelled); v0.1.8 = windows died at false
  X264_LIB_MISSING (guard ordering); v0.1.9 = linux green, windows died at
  UDFREAD_SRC_MISSING (tracked udfread/ tree broke the move); v0.1.10 =
  pending (udfread untracked + rmdir-before-move hardening).
- v0.1.9 windows log confirmed the whole 7-Zip chain works on CI: dav1d,
  libvmaf, aom, svt, x264 all passed; only udfread tripped.
- Local Windows chain verified end-to-end on fresh trees (sim6): all stages
  OK, fresh `dist\ffmpeg.exe`+`ffprobe.exe` (~44.4 MB / ~44.1 MB).

# Known gaps / TODO

- No CI caching (actions/cache for vcpkg installed tree + pref/prefix +
  sources would cut Windows to ~10 min) — offered, not yet requested.
- Pin FFmpeg + vmaf + zimg revisions for reproducible builds — offered.
- Silence the CI version-stamp quirk (build ffmpeg outside the git tree or
  pass explicit --version) if it ever matters.
- blbobjs committed objs are dead weight; could be gitignored.
- Windows runner toolchain differences (GnuWin32 make, Python 3.15) only
  verified once each — watch future runs.