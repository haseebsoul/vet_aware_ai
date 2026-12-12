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

## Cross-Platform CI Experiment

Windows runner on workflow image `20261207.335` failed before Flutter dependency install or analysis. The setup action downloaded the Flutter archive, then exited with `unzip: command not found` (exit code 127). This is an action/runner bootstrap failure, not an analyzer result.

GitHub Actions Windows runner images removed the `unzip` executable from the Git for Windows distribution. The upstream `subosito/flutter-action` repository has an open PR #409 describing the exact failure and a `tar.exe` extraction fallback. Our project CI avoids depending on that unmerged change by installing a pinned Info-ZIP `unzip` package before invoking the action.

The Linux runner on the same workflow/commit passed dependency installation, Flutter analysis, and all tests; the release web build was still in progress at the time of the log review. Windows analysis remains untested until the setup step succeeds.

## Existing Project Facts

- Flutter project; `pubspec.yaml` constrains Dart to `^3.13.4`.
- CI pins Flutter stable `3.47.5`.
- The same application revision previously passed on Linux: analyzer, all 25 tests, and the web release build.
- The local checkout showed modified generated plugin registrants for Linux/macOS/Windows and a modified `pubspec.lock` after package resolution. Preserve these until their diff is understood.
- The user reported 60 local diagnostics, predominantly undefined `Offset`, `Radius`, and `Size`, plus cascading `invalid_constant` messages.

## Source Inspection

The affected application files already import `package:flutter/material.dart`. `lib/screens/add_pet_screen.dart` additionally imports `dart:ui` directly. The same symbols are used across screen animations, shadows, borders and theme button dimensions.

The Flutter 3.47.5 source repository confirms that Flutter's painting/basic-types layer publicly re-exports `Offset`, `Radius`, and `Size` from `dart:ui`. These are standard framework types, not application-specific types that should be recreated or replaced. See Flutter's pinned source:
- `packages/flutter/lib/src/painting/basic_types.dart` at tag `3.47.5`.
- `packages/flutter/lib/material.dart` at tag `3.47.5`.

## Updated Hypotheses

The local PATH and SDK version mismatch hypothesis is ruled out by the user's executable-path and version output.

Remaining hypotheses for the user's local 60 diagnostics:
1. The local `.dart_tool/package_config.json` resolves Flutter's framework package or SDK library mapping incorrectly.
2. The local Dart/Flutter analyzer context or SDK platform artifacts are incomplete/inconsistent.
3. A Windows-specific analyzer behavior exists in Flutter 3.47.5.
4. A discrepancy exists between local Windows package resolution and the clean Windows CI checkout.

The generated plugin registrant and lockfile modifications are recorded but are not yet shown to cause the geometry-type diagnostics.

## Diagnostic Order

1. Allow the Windows CI setup bootstrap fix to run.
2. Compare analyzer/test/build results on Windows and Linux on the same commit.
3. Capture the local `.dart_tool/package_config.json` Flutter and sky_engine package roots.
4. Preserve and inspect the generated-file and lockfile diffs.
5. Make a minimal correction only after the failing layer is identified.

## Design Decision

No application restructuring or blanket import rewrite is justified by current evidence. If Windows CI passes, focus on local SDK package resolution/artifact state. If Windows CI fails identically after a successful setup, investigate the Flutter 3.47.5 Windows toolchain or framework integration before changing app source.
