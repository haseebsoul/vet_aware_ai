# VetAware AI — Working Constitution

**Applies to:** The original Assignment 3 flow and subsequent explicitly approved feature branches.
**Status:** Updated for FIELDNOTE v3 by user instruction.

## Core Principles

### I. Preserve Behavioural Contracts
Keep the Pet model, app-session collection, routes, screen class names, constructors, callbacks, validators, Hero tags, and existing tested data journeys unless a future explicit request changes them.

### II. Approved Visual Redesign
For `ui-redesign-v3`, existing screen compositions and visual styles are not protected. The approved FIELDNOTE design specification supersedes the earlier Assignment 2 visual baseline. A screen only qualifies as redesigned when its layout structure, grouping, order, or navigation placement is materially changed.

### III. Phone First and Responsive
Design for 360 dp first. Use LayoutBuilder for the 840 dp wide-screen breakpoint. Support text scale 1.3 without clipping or overflow. Keep all interactive targets at least 48 dp.

### IV. Image Safety
Use committed local images with error fallbacks or original vector/widget illustrations. Do not add unlicensed imagery. Preserve all legacy photos unchanged in assets/images_backup and document provenance accurately.

### V. Preserve Data Boundaries
Assignment 3 remains an in-memory List of Pet objects. Do not add Firebase, databases, network APIs, or persistent storage.

### VI. Traceability and Verification
Use Spec Kit specification, plan, and task files. Commit one commit per redesigned screen. Run Flutter analysis, tests, and release build. Treat GitHub Actions as the authoritative remote verification record.

## Constraints
- Flutter stable 3.47.5 and Dart 3.13.4 baseline.
- Add no more than five packages; current v3 plan adds google_fonts only.
- Keep main untouched; ui-redesign-v3 must be created from main.
- Never force-push or edit ui-redesign-v2.
