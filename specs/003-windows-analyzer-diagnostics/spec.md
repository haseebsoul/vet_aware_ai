# Feature Specification: Windows Flutter Analyzer Resolution

**Feature Branch**: `003-windows-analyzer-diagnostics`  
**Created**: 2026-12-12  
**Status**: Diagnosis complete — cross-platform CI passes; local-only failure not reproduced  
**Input**: Local Windows `flutter analyze` output reported after updating to commit `c7e6a8ae373a87e8f736dab150caaf375132b299`.

## Intent

Determine whether the reported Windows analyzer failures are caused by VetAware AI source code, Flutter/Dart version mismatch, package resolution, or a local SDK/analyzer state. Keep app behavior and visual assets unchanged unless a reproducible repository defect is demonstrated.

The user requested a Spec Kit workflow. The observed diagnostics are not authorization for a broad screen rewrite: `Offset`, `Radius`, and `Size` are standard Flutter geometry types, and replacing them in application code would mask rather than correct an SDK-resolution failure.

## Observed Evidence

1. The user's local Windows `flutter analyze` reported 60 issues, predominantly unresolved `Offset`, `Radius`, and `Size`, plus cascading `invalid_constant` messages.
2. The affected source files import `package:flutter/material.dart`; `lib/screens/add_pet_screen.dart` also imports `dart:ui`.
3. The local Flutter executable is `D:\flutter_windows_3.47.5-stable\flutter\bin\flutter.bat`; Dart comes from the same SDK.
4. The local toolchain exactly matches CI: Flutter 3.47.5 stable, framework revision `6a19cca56475dbfba1478ee68d7bd0c2ef891da1`, engine revision `af7e796e161ae0bb1ff0758c71a7105418bd9ded`, and Dart 3.13.4.
5. The local `.dart_tool/package_config.json` maps `flutter`, `flutter_test`, and `sky_engine` to the expected SDK directories. The resolved `sky_engine/lib/ui` directory exists and contains `geometry.dart` and `ui.dart`.
6. The exact application source in the PR base commit passes on a clean Windows runner and a clean Ubuntu runner. Both run Flutter analyze, all 25 tests, and the Web release build successfully.
7. The initial Windows CI failure was an action bootstrap issue (`unzip` missing), fixed in the PR workflow before Flutter setup. It was not an app analyzer failure.
8. The local checkout had modified generated registrants and `pubspec.lock`; their local diffs are not present in the GitHub repository and have not been overwritten.

## User Stories

### US1 — Verify the local and CI toolchain (P1)

As a developer, I need to establish whether the local tools and package metadata match a known-good environment.

**Acceptance Scenarios**
1. Flutter and Dart executable paths and versions are captured.
2. Flutter framework and engine revisions match the clean Windows CI runner.
3. The local package configuration resolves Flutter, Flutter Test, and sky_engine to the expected SDK folders.
4. The sky_engine UI source folder and geometry library are present.

### US2 — Verify the project on Windows and Linux (P1)

As a developer, I need the same application revision checked on both operating systems.

**Acceptance Scenarios**
1. CI uses Flutter stable 3.47.5 on both operating systems.
2. Both environments run `flutter pub get`, `flutter analyze`, `flutter test --reporter expanded`, and `flutter build web --release`.
3. Both operating systems complete all four steps successfully on the same PR head commit.
4. A clean Windows pass means the unresolved local diagnostics are not reproduced by the repository on Windows; it does not justify a source rewrite.

## Functional Requirements

- **FR-001**: Do not change application source, navigation, authentication, validation, pet data flow, photo selection, or visual assets to work around unresolved SDK geometry symbols.
- **FR-002**: Keep Flutter/Dart versions and dependency constraints unchanged.
- **FR-003**: Do not remove or overwrite local generated plugin registrants or `pubspec.lock` without reviewing their diffs.
- **FR-004**: Keep Windows and Ubuntu CI verification using Flutter stable 3.47.5.
- **FR-005**: Record the exact CI commit and toolchain revisions.
- **FR-006**: Do not label a suspected local cache/analyzer issue as a confirmed root cause until the specific local artifact or process is identified.
- **FR-007**: Keep `main` untouched. Work only on the isolated diagnostic branch based on `assignment-3-work`.

## Out of Scope

- Rebuilding screen layouts or changing the app's visual design.
- Changing authentication, form validation, navigation, the Pet model, in-memory collection, or photo-picker behavior.
- Adding packages or changing `pubspec.yaml` dependency constraints.
- Replacing existing photos, launcher images, or image references.
- Adding persistence, services, APIs, or Assignment 4 features.
- Discarding generated files or the lockfile to make Git status clean.

## Success Criteria

- **SC-001**: Local Flutter/Dart versions and revisions match the known-good Windows CI toolchain.
- **SC-002**: Local package mappings and the sky_engine geometry source directory are present.
- **SC-003**: Windows and Ubuntu CI complete analysis, all 25 tests, and the Web release build successfully.
- **SC-004**: No app behavior, source files, dependencies, or assets are changed for an error that CI cannot reproduce.
- **SC-005**: The remaining machine-local analyzer issue is accurately documented as unresolved rather than attributed to an unverified root cause.
