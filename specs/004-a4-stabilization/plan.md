# Implementation Plan: Assignment 4 Stabilization and Verification

**Branch**: \`assignment-4-work\` | **Date**: 2026-12-13 | **Spec**: [spec.md](./spec.md)

## Summary

Repair the two concrete failures reported after pulling A4: the image package import uses an incomplete package URI, and the pet-flow test file contains a test declaration inside a widget State class. Add focused regression coverage, rerun Flutter tests and the web build, and then complete live Firebase CRUD verification. Preserve all existing Assignment 3 screens and do not change authentication or storage architecture unless test evidence requires it.

## Technical Context

**Language/Version**: Dart 3.13.4, Flutter 3.47.5

**Primary Dependencies**: \`firebase_core 5.2.0\`, \`firebase_auth 7.1.0\`, \`cloud_firestore 7.2.0\`, \`shared_preferences 2.5.6\`, \`image_picker 1.2.4\`, \`image 4.13.1\`

**Storage**: Cloud Firestore default database in \`asia-south1\`; photos compressed and Base64-encoded in each pet document; Firebase Storage is not used.

**Testing**: Flutter widget/unit tests; debug web build; manual Firebase Auth and Firestore CRUD smoke test.

**Target Platform**: Android and Web.

**Project Type**: Flutter mobile/web application.

**Performance Goals**: Pet photos compressed to no more than 560 KiB before Base64 encoding; pet list uses a real-time Firestore stream.

**Constraints**:
- Do not change \`main\` or \`assignment-3-work\`.
- Preserve Assignment 3 UI and route structure.
- Do not commit \`lib/firebase_options.dart\` or \`android/app/google-services.json\`.
- Do not enable Firebase Storage or require Blaze billing.
- Do not force-push or rewrite branch history.
- Treat analyzer output separately from compiler/test output; capture the exact result of each check.

**Scale/Scope**: Single-user pet records per Firebase UID, one pet collection per account, standard coursework workload.

## Constitution Check

- Existing screen/layout preservation: PASS — fixes are limited to package import, tests, and verification.
- User data isolation: PASS in design — repository scopes data by Firebase UID and deployed rules enforce ownership.
- Single persistent source of truth: PASS in implementation review — production pet lists read through PetRepository rather than a demo list.
- Test evidence: PENDING — latest local test run failed; rerun after fixes.
- Proportionate changes: PASS — no Storage/API redesign or dependency architecture replacement.

## Research Findings

See [research.md](./research.md). The two failure causes are source-level defects, not a failed dependency installation:
1. \`import 'package:image'\` is not a library URI; the valid import is \`package:image/image.dart\`.
2. The edit-mode widget test was appended inside \`_PetFormHarnessState\`, causing the parser to interpret \`testWidgets\` as a State member.

## Implementation Approach

1. Correct the image library import and add a focused compression test using the image package.
2. Replace the malformed pet-flow test with properly scoped tests for add validation, returned entity values, and edit prefill.
3. Run dependency resolution, all tests, static analysis, and a debug web build.
4. Fix any new compiler/test failures discovered; do not suppress unrelated analyzer issues without understanding them.
5. Verify Firebase account creation/sign-in, Firestore CRUD, image persistence, search preference restoration, and per-user rules in the actual configured project.
6. Move the \`A4\` tag only after final automated and manual verification.

## Project Structure

\`\`\`text
lib/
├── main.dart
├── models/pet.dart
├── screens/
│   ├── add_pet_screen.dart
│   ├── home_screen.dart
│   ├── my_pets_screen.dart
│   └── pet_detail_screen.dart
└── services/
    ├── app_preferences.dart
    ├── firebase_auth_service.dart
    ├── pet_image_service.dart
    └── pet_repository.dart

test/
├── auth_guard_test.dart
├── auth_validation_test.dart
├── navigation_flow_test.dart
├── pet_flow_test.dart
├── pet_model_test.dart
└── pet_photo_test.dart

specs/004-a4-stabilization/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
└── tasks.md
\`\`\`

**Structure Decision**: Keep the existing Flutter single-project structure. No new app modules or backend project are needed.

## Risks and Mitigations

- **Image payload too large**: resize and encode before saving; rule validation rejects oversized strings.
- **Firebase config missing on teammate's machine**: keep generated config ignored and document the FlutterFire configure command.
- **Tests assume Firebase initialization**: keep pure model/image tests independent from Firebase; only live Firebase smoke tests require configured services.
- **A4 tag predates final repairs**: do not move it until all verification gates pass.
