# Research: Windows Flutter Analyzer Resolution

## Environment Evidence Supplied by User

Captured from PowerShell inside `D:\vet_aware_ai_A3_clean`:

- Exactly one Flutter SDK was found: `D:\flutter_windows_3.47.5-stable\flutter\bin\flutter.bat`.
- Exactly one Dart executable was found: `D:\flutter_windows_3.47.5-stable\flutter\bin\dart.bat`.
- Flutter: `3.47.5`, stable, framework revision `6a19cca564`.
- Dart: `3.13.4`, stable, Windows x64.
- Flutter doctor confirms the same SDK at `D:\flutter_windows_3.47.5-stable\flutter`.
- Chrome is detected and web is enabled.
- Android doctor warning: missing Android SDK command-line tools.
- Visual Studio doctor warning: Visual Studio/C++ workload not installed.
- These last two warnings concern Android and Windows desktop toolchains; they do not explain unresolved Flutter UI geometry symbols when analyzing/building the web app.

## Existing Project Facts

- Flutter project; `pubspec.yaml` constrains Dart to `^3.13.4`.
- CI pins Flutter stable `3.47.5`.
- CI previously passed on Linux for commit `c7e6a8ae373a87e8f736dab150caaf375132b299`: analyzer, all 25 tests, and web release build.
- The local checkout showed modified generated plugin registrants for Linux/macOS/Windows and a modified `pubspec.lock` after package resolution. They must remain preserved until their diff is understood.
- The user reported 60 local diagnostics, predominantly undefined `Offset`, `Radius`, and `Size`, plus cascading `invalid_constant` messages.

## Source Inspection

The affected application files already import `package:flutter/material.dart`. `lib/screens/add_pet_screen.dart` additionally imports `dart:ui` directly. The same symbols are used across screen animations, shadows, borders and theme button dimensions.

The Flutter 3.47.5 source repository confirms that Flutter's painting/basic-types layer publicly re-exports `Offset`, `Radius`, and `Size` from `dart:ui`. These are standard framework types, not application-specific types that should be recreated or replaced. See Flutter's pinned source:
- `packages/flutter/lib/src/painting/basic_types.dart` at tag `3.47.5`.
- `packages/flutter/lib/material.dart` at tag `3.47.5`.

## Updated Hypotheses

Because the user has one consistent Flutter/Dart installation and the versions match CI, the earlier PATH-mismatch hypothesis is no longer supported.

Remaining hypotheses:
1. The local `.dart_tool/package_config.json` resolves Flutter's framework package or SDK library mapping incorrectly.
2. The local Dart/Flutter analyzer context or SDK platform artifacts are incomplete/inconsistent.
3. A Windows-specific behavior occurs in the Flutter 3.47.5 toolchain.
4. A discrepancy exists between local Windows package resolution and the clean CI checkout.

The generated plugin registrant and lockfile modifications are recorded but are not yet shown to cause the specific geometry-type diagnostics.

## Diagnostic Order

1. Capture the Flutter SDK root and relevant package roots from `.dart_tool/package_config.json`.
2. Preserve and inspect the generated-file and lockfile diffs.
3. Run the exact same Flutter 3.47.5 analyze/test/web-build sequence on both `ubuntu-latest` and `windows-latest`.
4. Compare the same commit SHA and runner logs.
5. Make a minimal correction only after the failing layer is identified.

## Design Decision

No application restructuring or blanket import rewrite is justified by current evidence. If Windows CI passes, focus on local SDK package resolution/artifact state. If Windows CI fails identically, investigate the Flutter 3.47.5 Windows runner/toolchain or framework integration before changing app source.
