#!/usr/bin/env bash
set -euo pipefail

echo "Building Isis Android APK (v1.1.0)..."
gradle assembleDebug --no-daemon
cp app/build/outputs/apk/debug/app-debug.apk ./Isis-v1.1.0.apk
echo "Done: ./Isis-v1.1.0.apk"
