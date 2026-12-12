# Research: Windows Flutter Analyzer Resolution

## Executive Finding

The repository's Flutter source is not reproducing the reported geometry-symbol errors. A clean Windows runner using the exact Flutter framework, engine, and Dart revisions reported by the user passes analysis, all 25 tests, and the Web release build. Ubuntu passes the same checks.

The local environment's PATH, Flutter/Dart version, engine revision, and Flutter/sky_engine package roots have been verified as matching/valid. The original local analyzer failure therefore remains a machine-local, unreproduced condition. The exact failing local process or SDK artifact is not available through the remote repository and has not been conclusively identified.

**Decision:** do not change Dart imports, replace geometry types, or restructure screens. There is no source-level defect established by the evidence.

## Local Environment Evidence Supplied by User

Captured from PowerShell inside `D:\vet_aware_ai_A3_clean`:

- Exactly one Flutter SDK was found: `D:\flutter_windows_3.47.5-stable\flutter\bin\flutter.bat`.
- Exactly one Dart executable was found: `D:\flutter_windows_3.47.5-stable\flutter\bin\dart.bat`.
- Flutter: 3.47.5, stable.
- Framework revision: `6a19cca56475dbfba1478ee68d7bd0c2ef891da1`.
- Engine revision: `af7e796e161ae0bb1ff0758c71a7105418bd9ded`.
- Dart: 3.13.4, stable, Windows x64.
- Flutter doctor confirms the same SDK path and Chrome/web support.
- Android command-line tools and Visual Studio C++ workload are missing; those warnings affect Android/Windows-desktop tooling, not the Web analysis/build checked here.

## Local Package Resolution Evidence

The user's `.dart_tool/package_config.json` output resolves:

- `flutter` → `file:///D:/flutter_windows_3.47.5-stable/flutter/packages/flutter`
- `flutter_test` → `file:///D:/flutter_windows_3.47.5-stable/flutter/packages/flutter_test`
- `sky_engine` → `file:///D:/flutter_windows_3.47.5-stable/flutter/bin/cache/pkg/sky_engine`

The user also verified that `bin/cache/pkg/sky_engine/lib/ui` exists and contains `geometry.dart` and `ui.dart`, among the other UI library files.

This rules out a missing Flutter/Flutter Test/sky_engine package root and a missing sky_engine geometry source file. It does not independently prove that the Dart analyzer process is loading all local SDK platform artifacts successfully.

## Cross-Platform CI Results

Workflow run: [49034083249](https://github.com/haseebsoul/vet_aware_ai/actions/runs/49034083249)  
PR head commit: `ce323b3eecfcd9f7393e1d4354e62fd302b4e29b)  
Application base commit: `c7e6a8ae373a87e8f736dab150caaf375132b299)

Both jobs ran Flutter stable 3.47.5 / Dart 3.13.4 on the same application source:

| Check | Windows | Ubuntu |
|---|---|---|
| `flutter pub get` | Passed | Passed |
| `flutter analyze` | Passed — no issues found | Passed |
| `flutter test --reporter expanded` | Passed — all 25 tests | Passed — all 25 tests |
| `flutter build web --release` | Passed | Passed |

The Windows runner recorded:
- Framework revision: `6a19cca56475dbfba1478ee68d7bd0c2ef891da1`
- Engine revision: `af7e796e161ae0bb1ff0758c71a7105418bd9ded`
- Dart SDK: `3.13.4`

These exactly match the user's local output.

### CI Bootstrap Correction

The first Windows matrix run failed before analysis because the hosted Windows image did not provide `unzip`, which the Flutter setup action expected. The workflow now installs a pinned Info-ZIP package before the Flutter action. The subsequent Windows job completed successfully. This was a CI bootstrap issue, not the original local analyzer error.

## Source Inspection

- The affected application Dart files import `package:flutter/material.dart`.
- `lib/screens/add_pet_screen.dart` also imports `dart:ui` directly.
- The app uses `Offset`, `Radius`, and `Size` for ordinary Flutter animation, geometry, border, and theme values.
- Flutter 3.47.5 publicly exposes these geometry types through its framework and `dart:ui`; they must not be reimplemented in application code.
- The source commit that introduced the oat/emerald UI palette change is the exact application base checked by the matrix; the matrix does not expose a project-level unresolved-geometry failure.

## What Is Ruled Out

1. **PATH pointing at a different Flutter/Dart install:** ruled out by the user's executable-path output.
2. **Flutter/Dart version mismatch:** ruled out; versions match CI.
3. **Framework/engine revision mismatch:** ruled out; both revisions match CI exactly.
4. **Missing Flutter/Flutter Test/sky_engine package roots:** ruled out by package_config output.
5. **Missing sky_engine geometry source:** ruled out by the directory listing.
6. **Missing Material import in affected Dart files:** ruled out by repository inspection; Add Pet also imports dart:ui.
7. **A general Windows incompatibility in this repository:** not supported; clean Windows CI passes the full verification suite.

## What Remains Unresolved

The remote repository cannot inspect the user's uncommitted local generated-file diffs or the actual state of their local analyzer process/platform artifacts. The remaining explanations are limited to a local SDK cache/platform-artifact inconsistency, stale IDE analysis-server state, or a local working-tree difference not represented by the tested commit. The evidence does not distinguish those possibilities, so none is recorded as the confirmed root cause.

Local generated registrant and lockfile modifications reported after `flutter pub get` remain the user's local files. They were not changed by this investigation.

## Final Engineering Decision

- No Dart source changes.
- No dependency changes.
- No changes to auth, validation, navigation, Pet data flow, image picker, or image assets.
- No broad UI or architecture rewrite as a workaround for unresolved Flutter SDK geometry symbols.
- Keep the Windows + Ubuntu CI matrix as the repository-level regression guard.
- Treat the user's local analyzer problem as a separate local-tooling issue until a local platform artifact or analyzer process is positively identified.
