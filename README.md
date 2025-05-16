# Isis (v1.1.0) — Bilingual Clinical Regimen & Drug Monograph Companion

Native Android application built with **Kotlin** and **Jetpack Compose** featuring:
- **Restrained Clinical UI:** Warm alabaster paper (Light) and matte charcoal graphite (Dark) with tabular numerals.
- **Full Bilingual Support (EN / العربية):** Instant runtime switching with full RTL layout mirroring.
- **Canonical Drug Search & Full Journal Reader:** Queries U.S. FDA Structured Product Labeling (OpenFDA) and NIH/NLM RxNorm in both English and Arabic, with full monograph sections and one-tap regimen scheduling.
- **Foreground Absorption Timers & Exact Alarms:** Lock-screen countdown service and persistent dose reminders.

## Compile on Your PC (Android Studio — Recommended)
1. Extract `Isis-v1.1.0.zip`.
2. Open **Android Studio** -> **Open** -> select the extracted `Isis/` folder.
3. Let Gradle sync dependencies (requires JDK 17 and Android SDK 34).
4. Click **Build -> Build Bundle(s) / APK(s) -> Build APK(s)** (or press **Run** to install directly onto a connected Android phone via USB).

## Compile on Your PC (Command Line)
- **Windows:** Double-click `build_apk.bat` or run `build_apk.bat` in Command Prompt / PowerShell.
- **macOS / Linux:** Run `chmod +x build_apk.sh && ./build_apk.sh`.
