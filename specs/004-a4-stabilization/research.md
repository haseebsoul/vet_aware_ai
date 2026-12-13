# Research: Assignment 4 Stabilization

**Date**: 2026-12-13

## Evidence from the reported local run

- \`flutter pub get\` completed and resolved \`image 4.13.1\`, Firebase Core/Auth/Firestore, and SharedPreferences.
- \`flutter test\` failed to compile because the source imported \`package:image\` without the package library path.
- The compiler explicitly suggested that package URIs must continue with a slash after the package name.
- \`test/pet_flow_test.dart\` failed to parse because an edit-mode \`testWidgets\` declaration was placed within \`_AddPetHarnessState\`.
- \`flutter build web --debug\` failed for the same image import error. Its WebAssembly dry-run also emitted a separate URI summarizer error; use \`--no-wasm-dry-run\` to isolate the standard JavaScript web build during verification.
- \`firebase deploy --only firestore:rules --project vetaware-ai-a4\` succeeded and reported that the rules compiled and were released.
- The user created and pushed an annotated tag named \`A4\` before the stabilization fixes. The tag must be updated only after the final verified commit.

## Root Cause and Decision

### Image package URI

**Observed source**: \`lib/services/pet_image_service.dart\`

**Defect**: \`import 'package:image' as img;\`

**Correction**: Import the image package library using \`import 'package:image/image.dart' as img;\`. The dependency itself was already resolved by \`flutter pub get\`; no package replacement is required.

### Pet flow test structure

**Observed source**: \`test/pet_flow_test.dart\`

**Defect**: a test declaration was inserted before the widget State class was closed. Dart therefore treated the test declaration as an invalid State member.

**Correction**: Rewrite the test file with all \`testWidgets\` cases directly inside \`main()\`, and keep the helper State class below the closing brace of \`main()\`. Assertions use concrete expected values rather than references to a local variable outside the test.

### WebAssembly dry-run failure

The output contains an independent WebAssembly dry-run summarizer exception. The regular JavaScript compiler then failed on the unresolved image import. After correcting that import, verify with \`flutter build web --debug --no-wasm-dry-run\` to assess the actual debug web build without making the optional Wasm dry run a blocker.

## Live Firebase Status

The user-provided terminal output confirms the Firestore rules deployment succeeded. It does not yet confirm an end-to-end authenticated CRUD session, image round trip, or cross-user security test. Those remain manual verification tasks.
