# Tasks: Windows Flutter Analyzer Resolution

**Input**: `spec.md`, `research.md`, `plan.md`  
**Branch**: `003-windows-analyzer-diagnostics`

## Phase 1 — Local evidence

- [x] T001 Capture all Flutter/Dart executable paths with `Get-Command` and `where.exe`.
- [x] T002 Capture Flutter/Dart versions and `flutter doctor -v`.
- [ ] T003 Inspect `.dart_tool/package_config.json` and record the package roots for Flutter's framework and test libraries.
- [ ] T004 Preserve and inspect diffs for `pubspec.lock` and generated plugin registrants; do not reset or discard them.

## Phase 2 — Cross-platform CI parity

- [x] T005 Extend `.github/workflows/flutter-ci.yml` with Ubuntu and Windows runners using Flutter stable 3.47.5.
- [x] T006 Add a pinned Windows `unzip` bootstrap before `subosito/flutter-action@v2` after the first CI run exposed the GitHub runner image change.
- [ ] T007 Run dependency installation, analyzer, tests and web release build on both runners.
- [ ] T008 Record the exact CI commit SHA and compare Windows versus Linux outcomes.

## Phase 3 — Evidence-backed correction

- [ ] T009 State the confirmed root cause for the user's local analyzer failure in `research.md`.
- [ ] T010 Apply only the minimal correction to the proven layer; keep app logic and existing photo paths unchanged.
- [ ] T011 Re-run the complete Windows and Linux verification set.
- [ ] T012 Update this task file with results and any remaining local-only steps.

## Review Focus

- [ ] Ensure no auth, validation, navigation, model, photo-picker, pet-list, or image-asset changes enter this diagnostic feature.
- [ ] Ensure the user's local generated-file changes are not silently overwritten.
- [ ] Ensure `main` remains unchanged.