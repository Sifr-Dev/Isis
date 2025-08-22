#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
echo "Building Isis Android APK (debug)..."
./gradlew assembleDebug
cp app/build/outputs/apk/debug/app-debug.apk ./Isis-debug.apk
echo "Done: ./Isis-debug.apk"
