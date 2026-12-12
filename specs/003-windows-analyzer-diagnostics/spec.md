# Feature Specification: Windows Flutter Analyzer Resolution

**Feature Branch**: `003-windows-analyzer-diagnostics`  
**Created**: 2026-12-12  
**Status**: Proposed — diagnosis required before production changes  
**Input**: Local Windows `flutter analyze` output reported after updating to commit `c7e6a8ae373a87e8f736dab150caaf375132b299`.

## Intent

Resolve the reported Windows development-time analyzer failures without changing VetAware AI's app behavior, authentication, validation, pet collection, photo picker, navigation, or existing images.

The user requested a Spec Kit workflow. This specification treats the pasted analyzer output as the defect to isolate. It does not authorize a broad screen or application rewrite unless evidence later proves the Flutter project structure itself is defective.

## Observed Evidence

1. The user's local Windows `flutter analyze` reported 60 issues, predominantly unresolved `Offset`, `Radius`, and `Size`, plus secondary invalid-constant errors at the same usages.
2. The affected source files already import `package:flutter/material.dart`.
3. `lib/screens/add_pet_screen.dart` additionally imports `dart:ui` directly, but the pasted output still reports its `Offset`, `Radius`, and `Size` references unresolved. Therefore, adding more imports indiscriminately is not an established fix.
4. The current `assignment-3-work` revision passed the GitHub Actions Linux checks using Flutter stable 3.47.5: Dart analysis, all 25 tests, and the web release build.
5. The local checkout shows modified generated plugin registrants and `pubspec.lock` after `flutter pub get`. Those files must be preserved and inspected, not blindly discarded.

## User Stories

### US1 — Identify the actual local Flutter toolchain (P1)

As a developer, I need to know exactly which Flutter and Dart executables PowerShell is running, and whether the SDK's Flutter-specific libraries resolve.

**Acceptance Scenarios**
1. The diagnostic output identifies every Flutter and Dart executable found on PATH.
2. The output records `flutter --version`, `dart --version`, and `flutter doctor -v`.
3. The active Flutter SDK path and Dart SDK path are consistent.
4. The diagnostic captures analyzer details without deleting local files or changing dependencies.

### US2 — Compare Windows and Linux verification (P1)

As a developer, I need the same commit and Flutter version checked on both Windows and Linux so an operating-system/toolchain-specific failure can be distinguished from a project source defect.

**Acceptance Scenarios**
1. CI uses Flutter stable 3.47.5 on both operating systems.
2. Both environments run `flutter pub get`, `flutter analyze`, `flutter test --reporter expanded`, and `flutter build web --release`.
3. A failing Windows run retains the complete analyzer output for diagnosis.
4. A passing Windows run together with the user's failing local run is treated as evidence of a machine-local SDK/PATH/cache problem, not as evidence that the app needs restructuring.

## Functional Requirements

- **FR-001**: Do not change application source, navigation, authentication, validation, pet data flow, photo selection, or visual assets during the initial diagnostic phase.
- **FR-002**: Do not upgrade Flutter, Dart, or dependencies until the active toolchain and failure layer are identified.
- **FR-003**: Do not remove or overwrite the user's modified generated plugin registrants or `pubspec.lock` without reviewing their diffs.
- **FR-004**: Add a Windows CI verification path using the same Flutter version as the existing Linux job.
- **FR-005**: Compare results on the exact same commit.
- **FR-006**: Only after the root cause is established, make the smallest correction in the responsible layer (local SDK instructions, workflow configuration, or project source if proven necessary).
- **FR-007**: Keep `main` untouched. Work only on an isolated branch based on `assignment-3-work`.

## Out of Scope

- Rebuilding the UI or changing screen layouts.
- Changing authentication, form validation, navigation, pet model, in-memory collection, or photo-picker behavior.
- Adding packages or changing `pubspec.yaml` dependency constraints.
- Replacing existing photos, launcher images, or image references.
- Adding persistence, services, APIs, or Assignment 4 features.
- Discarding generated files or the lockfile merely to make Git status clean.

## Success Criteria

- **SC-001**: The Windows and Linux CI results identify whether the problem is OS-specific.
- **SC-002**: The active local SDK paths and versions are known.
- **SC-003**: The original unresolved geometry-type errors are reproduced or eliminated with an evidence-backed explanation.
- **SC-004**: No application behavior or assets are changed as part of a tooling-only correction.
- **SC-005**: Analyzer, tests, and web build pass on both CI operating systems, or any remaining machine-local issue is documented with exact repair instructions.
