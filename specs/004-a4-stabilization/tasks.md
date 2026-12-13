# Tasks: Assignment 4 Stabilization and Verification

**Input**: Design documents in \`specs/004-a4-stabilization/\`

**Prerequisites**: spec.md, plan.md, research.md, data-model.md

**Organization**: Tasks are ordered by dependency and grouped by user story.

## Phase 1: Repair the Reported Compilation Failures

**Purpose**: Remove the two concrete failures from the reported Flutter test/build run.

- [x] T001 [US1] Fix \`lib/services/pet_image_service.dart\` to import \`package:image/image.dart\`.
- [x] T002 [US1] Rewrite \`test/pet_flow_test.dart\` so all widget tests are inside \`main()\` and the helper State class is declared separately.
- [x] T003 [US1] Correct add/edit form test assertions to use expected values and verify prefilled edit fields.
- [x] T004 [US1] Add a unit test in \`test/pet_photo_test.dart\` that exercises the compression service and verifies the returned payload is decodable and within the configured binary limit.

- [x] T019 [US1] Add `assignment-4-work` to GitHub Actions and supply compile-only placeholder Firebase options in CI; live Firebase configuration remains untracked.

**Checkpoint**: Source corrections are committed to the feature branch. Automated verification is still pending.

## Phase 2: Automated Verification

**Purpose**: Confirm the corrected source compiles and the repository test suite passes.

- [ ] T005 [US1] Run \`flutter pub get\` on the updated A4 branch and retain the resulting \`pubspec.lock\`.
- [ ] T006 [US1] Run \`flutter test\`; fix any remaining test or compilation failures.
- [ ] T007 [US1] Run \`flutter analyze\` and classify every remaining diagnostic; do not suppress unrelated errors without evidence.
- [ ] T008 [US1] Run \`flutter build web --debug --no-wasm-dry-run\` and confirm \`build/web\` is produced.

## Phase 3: Live Firebase Acceptance

**Purpose**: Verify the implementation against the configured Firebase project, not only in unit tests.

- [x] T009 [US2] Confirm Firestore rules compile and are released to project \`vetaware-ai-a4\` (confirmed by user's Firebase CLI output).
- [ ] T010 [US2] Verify create, read, update, and delete against Firestore using a real authenticated test account.
- [ ] T011 [US2] Verify pet data and photo remain visible after a browser refresh/application restart.
- [ ] T012 [US2] Verify a second account cannot read the first account's pet collection.
- [ ] T013 [US3] Verify email/password registration, login, session restoration, and per-user search preference restoration.
- [ ] T014 [US4] Verify camera/gallery selection and photo round-trip from Firestore on Android and Web where supported.

## Phase 4: Submission Closure

**Purpose**: Produce evidence and point the required tag at the verified version.

- [ ] T015 [P] Capture a recording demonstrating create, search, edit, delete, and persistence after restart.
- [ ] T016 [P] Capture a Firestore console screenshot showing a saved pet document under the signed-in user's UID.
- [ ] T017 Prepare the required \`GroupNo_A4.zip\` with \`lib/\`, \`pubspec.yaml\`, and required assets; exclude local Firebase configuration.
- [ ] T018 Update the annotated \`A4\` tag to the final verified commit and push the tag.

## Dependencies and Execution Order

1. Phase 1 is implemented.
2. Phase 2 is the current blocking gate.
3. Phase 3 follows successful automated verification.
4. Phase 4 closes submission after the actual app has been demonstrated.

Do not mark T005–T008 or T010–T018 complete until their outputs or evidence are available.
