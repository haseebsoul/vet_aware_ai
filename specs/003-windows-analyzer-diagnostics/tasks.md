# Tasks: Windows Flutter Analyzer Resolution

**Input**: `spec.md`, `research.md`, `plan.md`  
**Branch**: `003-windows-analyzer-diagnostics`

## Phase 1 — Local evidence

- [x] T001 Capture all Flutter/Dart executable paths with PowerShell and `where.exe`.
- [x] T002 Capture Flutter/Dart versions, `flutter doctor -v`, framework revision, and engine revision.
- [x] T003 Inspect `.dart_tool/package_config.json` and confirm Flutter, Flutter Test, and sky_engine package roots.
- [ ] T004 Inspect the user's modified `pubspec.lock` and generated plugin registrant diffs. **Deferred:** these uncommitted files exist only in the user's local working tree and are not visible in the remote repository; they were preserved and not overwritten.

## Phase 2 — Cross-platform CI parity

- [x] T005 Extend `.github/workflows/flutter-ci.yml` with Ubuntu and Windows runners using Flutter stable 3.47.5.
- [x] T006 Add the pinned Windows `unzip` bootstrap required by `subosito/flutter-action@v2` on the hosted runner image.
- [x] T007 Run `flutter pub get`, `flutter analyze`, all tests, and `flutter build web --release` on both runners.
- [x] T008 Record the exact PR head commit and compare Windows and Ubuntu outcomes, including framework/engine/Dart revisions.

## Phase 3 — Evidence-based conclusion

- [x] T009 Document the verified findings and clearly separate ruled-out causes from the unresolved local-only condition.
- [x] T010 Review whether a production correction is justified. **Not applicable:** no repository source defect was reproduced; no Dart change is warranted.
- [x] T011 Re-run the complete Windows and Ubuntu verification set; both jobs passed.
- [x] T012 Update the specification, research, plan, and this task file with the final evidence and remaining limitation.

## Review Focus

- [x] No auth, validation, navigation, Pet model/data, photo-picker, pet-list, or image-asset changes entered this diagnostic feature.
- [x] Local generated-file changes and `pubspec.lock` were not overwritten.
- [x] `main` remains unchanged.
- [x] Flutter and Dart dependencies were not upgraded.
- [x] The geometry symbols were not copied, aliased, or reimplemented in application code.

## Final Status

The repository-level diagnosis and cross-platform verification are complete. The original local analyzer error is **not reproduced** by a clean Windows runner using the exact same Flutter framework revision, engine revision, and Dart version. The local package roots and sky_engine geometry files are also present. Its precise remaining local cause cannot be established from remote repository data alone.

The CI workflow enhancement is ready for review. Keep the PR on `assignment-3-work`; do not merge into `main`.
