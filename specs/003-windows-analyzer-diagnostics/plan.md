# Implementation Plan: Windows Flutter Analyzer Resolution

## Summary

Use a diagnostic-first, two-layer verification pass. Keep the application unchanged while identifying whether the reported geometry-type failures come from the local Windows toolchain, package resolution, or a project-level issue.

## Technical Context

- **Language/runtime**: Flutter stable 3.47.5; Dart SDK constraint `^3.13.4`
- **Project**: Flutter/Dart only
- **Existing CI**: Ubuntu only
- **Local report**: Windows PowerShell; 60 unresolved geometry/constant diagnostics
- **Dependencies**: no dependency changes planned
- **Behavior boundary**: authentication, validation, navigation, model/data, picker and assets are frozen

## Phase 1 — Capture local environment (no project code changes)

- Record all Flutter and Dart executable paths.
- Record exact Flutter and Dart versions.
- Capture full Flutter doctor output.
- Inspect package config and generated-file diffs.
- Do not run `flutter clean`, delete caches, reset lockfiles, or discard generated files before the outputs are captured.

## Phase 2 — Add Windows CI parity

- Extend the existing workflow to run the same Flutter 3.47.5 analyzer, tests, and release web build on `windows-latest` as well as `ubuntu-latest`.
- Keep commands and dependency constraints identical across the matrix.
- Compare both results on the same branch commit.

## Phase 3 — Correct only the proven layer

- If Windows CI passes, document and correct the local SDK/PATH/cache issue with targeted PowerShell steps.
- If Windows CI fails with the same errors, isolate the first common failing import/artifact and make a minimal source or SDK configuration correction supported by the run logs.
- If local package metadata is the cause, reconcile generated registrants and lockfile changes deliberately; do not discard them blindly.
- No structural app rewrite unless a verified source-architecture defect is demonstrated.

## Verification

Run on both operating systems:
```powershell
flutter --version
dart --version
flutter pub get
flutter analyze
flutter test --reporter expanded
flutter build web --release
```

The work is complete only when the root cause is explained and all applicable checks are freshly verified.
