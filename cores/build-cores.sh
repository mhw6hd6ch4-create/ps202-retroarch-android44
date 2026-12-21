#!/bin/bash
# Builds libretro cores that load on Android 4.4 (API 16, armeabi-v7a), inside a
# throwaway Ubuntu container. Output: ./out/<core>_libretro_android.so
#
# Why: the cores from RetroArch's Core Downloader target Android 5+ (API 21) and
# fail on 4.4 with "Failed to open libretro core" (missing libc symbols such as
# getauxval, posix_fadvise, __strncpy_chk2...).
#
# Needs: docker, and android-ndk-r23c-linux.zip next to this script
# (https://dl.google.com/android/repository/android-ndk-r23c-linux.zip).
set -eu
cd "$(dirname "$0")"
[ -f android-ndk-r23c-linux.zip ] || { echo "Download android-ndk-r23c-linux.zip here first"; exit 1; }
mkdir -p out src
docker run --rm -v "$PWD:/work" -w /work -e HOST_ID="$(id -u):$(id -g)" ubuntu:24.04 bash -c '
set -u
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq && apt-get install -y -qq git make unzip python3 ca-certificates >/dev/null
unzip -q android-ndk-r23c-linux.zip -d /opt && mv /opt/android-ndk-r23c /opt/ndk
build() { # name  repo  commit  jni-dir  [patch]  [extra make args...]
  local n=$1 repo=$2 commit=$3 jni=$4 patch=${5:-}; shift 5 || shift $#
  echo "=== $n"
  if [ ! -d src/$n ]; then
    git clone -q --recurse-submodules https://github.com/libretro/$repo src/$n
    git -C src/$n checkout -q $commit && git -C src/$n submodule update -q --init --recursive
    [ -n "$patch" ] && git -C src/$n apply /work/patches/$patch
  fi
  ( cd src/$n/$jni && /opt/ndk/ndk-build -j"$(nproc)" APP_PLATFORM=android-16 APP_ABI=armeabi-v7a "$@" > /work/out/$n.log 2>&1 )
  f=$(find src/$n -path "*libs/armeabi-v7a/*.so" | head -n 1)
  if [ -n "$f" ]; then cp "$f" out/${n}_libretro_android.so; echo "OK $n"; else echo "FAILED $n (see out/$n.log)"; fi
}
# Commits used for the release binaries (newer ones will probably work too)
build pcsx_rearmed pcsx_rearmed       e18c574 jni ""
build fceumm       libretro-fceumm    fb919fb jni ""
build desmume2015  desmume2015        422b688 desmume/src/libretro/jni ""
build snes9x       snes9x             af870e0 libretro/jni snes9x-posix-stubs.patch
build fbneo        FBNeo              b59dfea src/burner/libretro/jni fbneo-getauxval.patch
chown -R "$HOST_ID" /work/out /work/src
echo DONE
'
