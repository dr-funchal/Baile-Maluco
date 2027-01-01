#!/bin/bash
# Gera o APK do Baile Maluco em build/baile-maluco.apk
set -e
cd "$(dirname "$0")"
export JAVA_HOME=/usr/local/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home
export ANDROID_HOME="$HOME/Library/Android/sdk"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$HOME/.android/corrida-maluca-release.keystore"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="corridamaluca"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat "$HOME/.android/corrida-maluca.pass")"
mkdir -p build
# pasta android/ e gerada pelo Godot: na primeira vez, um pacote so para cria-la
[ -d android/build ] || /Applications/Godot.app/Contents/MacOS/Godot --headless --path . --install-android-build-template --export-release "Fire TV" build/baile-maluco.apk
python3 nativo/tv.py
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --export-release "Fire TV" build/baile-maluco.apk
ls -lh build/baile-maluco.apk
