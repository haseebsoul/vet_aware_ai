# VetAware AI — Working Constitution

**Applies to:** CSC303 Assignment 3 work on the existing Flutter application.
**Status:** Amended 2026-12-12 for the bounded demo-authentication and local-image-picker feature; all Assignment 3 in-memory constraints remain in force.

## Core Principles

### I. Preserve the Existing Product
Keep the existing VetAware AI screens, navigation style, cream/mint/teal visual system, assets, and reusable widgets. Do not redesign screens or replace established components unless a specific Assignment 3 requirement or verified defect requires it.

### II. Stay Within Assignment 3
Assignment 3 uses in-memory data only. Do not introduce Firebase, a database, network APIs, persistent storage, or Assignment 4 functionality. A small in-memory account registry is permitted only to demonstrate registration, credential verification, a signed-in session, and logout during one app process. It must be described as demo authentication, not production security.

### III. Prefer Small, Traceable Changes
Reuse the current Flutter architecture and dependencies. The existing `image_picker` package is permitted solely to let the user select a local image file; selected bytes remain in process memory. Avoid unrelated refactoring, new packages, changes to platform folders, and speculative features. Every code change must map to a requirement, a verified defect, or a test.

### IV. Preserve Correct Data Flow
Use the existing Pet entity. Pass the selected object to the detail screen, return a newly created object from the form, and update the visible collection through setState. Keep the collection available for the lifetime of the running app.

### V. Verify User Journeys
The list/detail/add/back flow and main section navigation must be checked with widget tests. Run static analysis, tests, and a release build. A passing CI result is evidence for those automated checks, not a replacement for checking the app on a device.

### VI. Keep the Code Understandable
Prefer clear Dart and Flutter patterns that a CSC303 student can explain in a viva. Avoid unnecessary abstractions and hidden behavior.

## Constraints

- Flutter application; retain the current SDK and dependency versions unless a verified compatibility issue requires a change.
- Reuse the existing `image_picker` dependency only for local file selection; do not add a second picker package.
- Demo credentials and selected image bytes are process-memory only; no persistence or external authentication service is allowed.
- Existing screen design and Assignment 2 structure are baseline assets, not disposable scaffolding.
- The main branch is the Assignment 2 baseline and must not be modified by this work.
- Implement and review changes on an isolated feature branch based on assignment-3-work.

## Governance

These guardrails apply to the Assignment 3 completion slice. If a requirement appears to conflict with an existing screen or behavior, document the conflict and choose the smallest change that satisfies the assignment without broadening scope.

**Version:** 1.0.0
**Working date:** 2026-12-12