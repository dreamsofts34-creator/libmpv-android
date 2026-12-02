#!/bin/bash
# Fail-if-GPL gate for the NeoPlayer LGPL fork: proves the native build is LGPL, not GPL.
# Usage: check-lgpl.sh <abi>  (run from buildscripts/, after ./build.sh --arch <arch> mpv)
# Checks FFmpeg config.h (CONFIG_GPL 0 + CONFIG_NONFREE 0) and mpv config.h (HAVE_GPL 0,
# written by meson's set10 from the -Dgpl=false option). Appends the values to
# prefix/<abi>/tools.txt, which is cached and uploaded as native-info-<abi>.
set -euo pipefail

abi=${1:?usage: check-lgpl.sh <abi>}

mapfile -t ffmpeg_configs < <(find deps/ffmpeg -maxdepth 2 -name config.h -print)
[ "${#ffmpeg_configs[@]}" -eq 1 ] || { echo "::error::expected exactly one FFmpeg config.h, got: ${ffmpeg_configs[*]:-<none>}" >&2; exit 1; }
ffmpeg_config=${ffmpeg_configs[0]}

mapfile -t mpv_configs < <(find deps/mpv -maxdepth 2 -name config.h -print)
[ "${#mpv_configs[@]}" -eq 1 ] || { echo "::error::expected exactly one mpv config.h, got: ${mpv_configs[*]:-<none>}" >&2; exit 1; }
mpv_config=${mpv_configs[0]}

fail=0
for define in CONFIG_GPL CONFIG_NONFREE; do
    value=$(grep -E "^#define $define [01]$" "$ffmpeg_config" | awk '{print $3}' || true)
    echo "FFmpeg $define = ${value:-<missing>}"
    [ "${value:-}" = 0 ] || { echo "::error::FFmpeg $define is not 0 ($ffmpeg_config)" >&2; fail=1; }
done
mpv_gpl=$(grep -E '^#define HAVE_GPL [01]$' "$mpv_config" | awk '{print $3}' || true)
echo "mpv HAVE_GPL = ${mpv_gpl:-<missing>}"
[ "${mpv_gpl:-}" = 0 ] || { echo "::error::mpv HAVE_GPL is not 0 ($mpv_config)" >&2; fail=1; }
[ "$fail" = 0 ] || exit 1

{
    echo "| FFmpeg CONFIG_GPL | 0 |"
    echo "| FFmpeg CONFIG_NONFREE | 0 |"
    echo "| mpv HAVE_GPL | 0 |"
} >> "prefix/$abi/tools.txt"
echo "LGPL gate passed for $abi (FFmpeg CONFIG_GPL 0, CONFIG_NONFREE 0; mpv HAVE_GPL 0)"
