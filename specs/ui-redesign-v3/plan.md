# FIELDNOTE v3 — Implementation Plan

## Architecture
Use the current Flutter app and existing Pet/in-memory data architecture. Introduce token and typography files, a single shared component file for Fieldnote surfaces and vector illustrations, and a responsive Trail Dock. Recompose each screen in its existing public class while keeping its route and callbacks.

## Responsive approach
Every screen uses LayoutBuilder at the 840 dp breakpoint. Phone-first layouts are vertically scrollable with flexible content, minimum 48 dp controls, and no fixed-height text containers. Wide layouts use split panels or side-by-side compositions.

## Navigation
Keep MainShell's current five destinations and indices. BottomNavBar is a custom horizontal Trail Dock on phones; TrailDock is the matching custom vertical dock on wide screens. Both call MainShell's existing selected-index callback.

## Imagery
Use iconography and geometric vector illustrations, not network images. Copy legacy image blobs to assets/images_backup without changing their content. Document their unknown provenance in assets/CREDITS.md.

## Work sequence
1. Design foundations, custom dock, pet artwork and cards.
2. Welcome screen.
3. Login screen.
4. Sign Up screen.
5. Home screen.
6. My Pets screen.
7. Health Check screen.
8. Learn screen.
9. Profile screen.
10. Add Pet screen.
11. Pet Profile screen.
12. CI filter, hard-check review, widget tests and release build.

## Risks
- Existing main tests locate several exact strings and icons; preserve those selectors and data journeys.
- Google Fonts runtime fetching requires network access until fonts are bundled; if the target must work offline, download/manually bundle Manrope and DM Serif Display from fonts.google.com under their OFL licenses.
- The v3 branch can be reviewed by GitHub Actions; do not report successful local Flutter execution unless it actually runs.
