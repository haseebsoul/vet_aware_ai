# Research: Windows Flutter Analyzer Resolution

## Existing Project Facts

- Flutter project; `pubspec.yaml` constrains Dart to `^3.13.4`.
- Existing CI pins Flutter stable `3.47.5` and currently runs on `ubuntu-latest`.
- Existing commands: `flutter pub get`, `flutter analyze`, `flutter test --reporter expanded`, `flutter build web --release`.
- The latest redesign commit is `c7e6a8ae373a87e8f736dab150caaf375132b299`; the main branch remains separate.
- The local checkout has modified generated plugin registrants for Linux/macOS/Windows and a modified `pubspec.lock` after package resolution. Preserve these until their diffs are understood.

## Error Pattern

The analyzer output contains repeated unresolved references to `Offset`, `Radius`, and `Size`. Some `invalid_constant` errors are downstream consequences of unresolved `Radius` values inside otherwise valid constant border-radius expressions.

The source was inspected:
- Most affected screens import `package:flutter/material.dart`.
- `add_pet_screen.dart` imports both `dart:ui` and `package:flutter/material.dart`, but still appears in the unresolved-type list.
- No evidence presently supports a large screen architecture rewrite.

## Hypotheses to Test (not assumed facts)

1. Multiple Flutter/Dart installations are present on PATH; PowerShell may use a different installation from the one expected.
2. The local Flutter SDK's Dart UI platform artifacts or analyzer cache are incomplete/inconsistent.
3. Local package resolution or stale generated metadata differs from the CI checkout.
4. A Windows-specific SDK issue exists in Flutter 3.47.5.

## Diagnostic Order

1. Capture `Get-Command flutter -All`, `Get-Command dart -All`, `where.exe flutter`, and `where.exe dart`.
2. Capture Flutter/Dart versions and `flutter doctor -v`.
3. Inspect `.dart_tool/package_config.json` and the Flutter SDK path referenced by the active installation.
4. Run the same analyzer/test/build commands in Windows CI with the same Flutter version.
5. Only then choose a correction.

## Design Decision

Do not add blanket `dart:ui` imports: the already-failing `add_pet_screen.dart` imports `dart:ui` directly. Do not change the project structure until the SDK and analyzer layers have been isolated.
