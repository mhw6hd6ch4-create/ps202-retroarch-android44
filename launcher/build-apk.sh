#!/bin/bash
# Builds launcher.apk inside a throwaway Docker container (downloads the Android
# command-line tools + build-tools 34 + platform 19 into the "ps202-sdk" volume).
# A signing key (release.jks) is generated on first run: keep it to sign updates.
set -e
cd "$(dirname "$0")"
KS_PASS="${KS_PASS:-changeit}"
docker run --rm -e KS_PASS="$KS_PASS" -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" \
  -v "$PWD":/w -v ps202-sdk:/sdk ubuntu:24.04 bash -c '
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq && apt-get install -y -qq openjdk-17-jdk-headless wget unzip zip >/dev/null
if [ ! -x /sdk/build-tools/34.0.0/aapt2 ]; then
  wget -q https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip -O /tmp/c.zip
  mkdir -p /sdk/cmdline-tools && unzip -q /tmp/c.zip -d /sdk/cmdline-tools && mv /sdk/cmdline-tools/cmdline-tools /sdk/cmdline-tools/latest
  yes | /sdk/cmdline-tools/latest/bin/sdkmanager --sdk_root=/sdk --licenses >/dev/null
  /sdk/cmdline-tools/latest/bin/sdkmanager --sdk_root=/sdk "build-tools;34.0.0" "platforms;android-19" >/dev/null
fi
BT=/sdk/build-tools/34.0.0; JAR=/sdk/platforms/android-19/android.jar
cd /tmp && rm -rf b && mkdir -p b/classes b/dex && cd b
$BT/aapt2 link --manifest /w/AndroidManifest.xml -I $JAR -o base.apk
javac -nowarn -source 8 -target 8 -bootclasspath $JAR -d classes $(find /w/src -name "*.java")
$BT/d8 --min-api 16 --lib $JAR --output dex $(find classes -name "*.class")
(cd dex && zip -q ../base.apk classes.dex)
$BT/zipalign -f -p 4 base.apk aligned.apk
[ -f /w/release.jks ] || keytool -genkeypair -keystore /w/release.jks -storepass "$KS_PASS" -keypass "$KS_PASS" \
  -alias launcher -keyalg RSA -keysize 2048 -validity 20000 -dname "CN=PS202 RetroArch Boot" >/dev/null 2>&1
$BT/apksigner sign --ks /w/release.jks --ks-pass pass:"$KS_PASS" --out /w/launcher.apk aligned.apk
chown "$HOST_UID:$HOST_GID" /w/launcher.apk /w/release.jks
echo DONE: launcher.apk
'
