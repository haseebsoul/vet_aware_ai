# VetAware AI — Working Constitution

**Applies to:** CSC303 Assignment 3 work on the existing Flutter application.
**Status:** Working guardrails derived from the repository, Assignment 3 brief, and stated project constraints.

## Core Principles

### I. Preserve the Existing Product
Keep the existing VetAware AI screens, navigation style, cream/mint/teal visual system, assets, and reusable widgets. Do not redesign screens or replace established components unless a specific Assignment 3 requirement or verified defect requires it.

### II. Stay Within Assignment 3
Assignment 3 uses an in-memory Dart List of entity objects. Do not introduce Firebase, a database, network APIs, persistent storage, or Assignment 4 functionality.

### III. Prefer Small, Traceable Changes
Reuse the current Flutter architecture and dependencies. Avoid unrelated refactoring, new packages, changes to platform folders, and speculative features. Every code change must map to a requirement, a verified defect, or a test.

### IV. Preserve Correct Data Flow
Use the existing Pet entity. Pass the selected object to the detail screen, return a newly created object from the form, and update the visible collection through setState. Keep the collection available for the lifetime of the running app.

### V. Verify User Journeys
The list/detail/add/back flow and main section navigation must be checked with widget tests. Run static analysis, tests, and a release build. A passing CI result is evidence for those automated checks, not a replacement for checking the app on a device.

### VI. Keep the Code Understandable
Prefer clear Dart and Flutter patterns that a CSC303 student can explain in a viva. Avoid unnecessary abstractions and hidden behavior.

## Constraints

- Flutter application; retain the current SDK and dependency versions unless a verified compatibility issue requires a change.
- No external runtime dependency is needed for this Assignment 3 feature.
- Existing screen design and Assignment 2 structure are baseline assets, not disposable scaffolding.
- The main branch is the Assignment 2 baseline and must not be modified by this work.
- Implement and review changes on an isolated feature branch based on assignment-3-work.

## Governance

These guardrails apply to the Assignment 3 completion slice. If a requirement appears to conflict with an existing screen or behavior, document the conflict and choose the smallest change that satisfies the assignment without broadening scope.

**Version:** 1.0.0
**Working date:** 2026-12-12