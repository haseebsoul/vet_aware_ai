# Tasks: Windows Flutter Analyzer Resolution

**Input**: `spec.md`, `research.md`, `plan.md`  
**Branch**: `003-windows-analyzer-diagnostics`

## Phase 1 — Local evidence

- [ ] T001 Capture all Flutter/Dart executable paths in PowerShell using `Get-Command flutter -All`, `Get-Command dart -All`, `where.exe flutter`, and `where.exe dart`.
- [ ] T002 Capture `flutter --version`, `dart --version`, and `flutter doctor -v`.
- [ ] T003 Inspect `.dart_tool/package_config.json` and record the SDK root used by the active Flutter command.
- [ ] T004 Preserve and inspect diffs for `pubspec.lock` and generated plugin registrants; do not reset or discard them.

## Phase 2 — Cross-platform CI parity

- [ ] T005 Extend `.github/workflows/flutter-ci.yml` with Ubuntu and Windows runners using Flutter stable 3.47.5.
- [ ] T006 Run the same dependency install, analyzer, test and web release build steps on both runners.
- [ ] T007 Record the exact CI commit SHA and compare Windows versus Linux outcomes.

## Phase 3 — Evidence-backed correction

- [ ] T008 State the confirmed root cause in `research.md`.
- [ ] T009 Apply only the minimal correction to the proven layer; keep app logic and existing photo paths unchanged.
- [ ] T010 Re-run the complete Windows and Linux verification set.
- [ ] T011 Update this task file with results and any remaining local-only steps.

## Review Focus

- [ ] Ensure no auth, validation, navigation, model, photo-picker, pet-list, or image-asset changes enter this diagnostic feature.
- [ ] Ensure the user's local generated-file changes are not silently overwritten.
- [ ] Ensure `main` remains unchanged.
