# FIELDNOTE v3 — Product Design and Behaviour Specification

**Branch:** ui-redesign-v3  
**Base:** main at `7b8570112b37152f9ef302fec70948c75e1ca1db`  
**Status:** Complete

## Goal
Replace the screen compositions with a phone-first editorial pet-care workspace while preserving the current app's functional contracts.

## Design system
- Cloud `#F6F9FC`, White `#FFFFFF`, Ink `#17283C`, Cobalt `#3563E9`, Mist `#E7EFF7`, Citron `#DCEB78`, Slate `#56677B`, Border `#D8E2EC`.
- Citron is reserved for indicator or background use, never text.
- Manrope is used for interface text; DM Serif Display for editorial headings.
- Signature patterns: fieldline headings, offset canvases, geometric pet illustrations, signal indicators, Trail Dock navigation.

## Responsive rules
- Phone layout is the default and must fit a 360 dp viewport.
- LayoutBuilder selects wide compositions only at widths of 840 dp and above.
- Text scale 1.3 must not clip, overflow, or hide controls.
- Phone navigation remains a five-destination bottom dock. At wide sizes the same destinations move to a custom left dock.
- Each destination keeps the existing index, icon, label, and named route.

## Image rules
- New screens use Flutter vector/widget illustrations and do not require new binary imagery.
- Existing photos are copied unchanged to `assets/images_backup/`; existing originals also remain in place.
- Any remaining `Image.asset` must have an errorBuilder fallback and point only to a committed file.
- Legacy photo provenance is not assumed; archived legacy images are not used in v3.

## Behavioural invariants
- Keep existing screen class names and public constructors.
- Keep MainShell's five-item IndexedStack and selected-index callback semantics.
- Keep named routes `/welcome`, `/login`, `/signup`, `/home`, `/pets`, `/check`, `/learn`, `/profile`, `/pet-profile`.
- Keep Pet model, shared in-memory collection, typed Add Pet result, four TextFormFields, validation messages, SnackBar, and Pet Hero tag `pet-${name}`.
- Do not introduce persistence, network APIs, or auth/data-flow changes.

## Acceptance
1. Existing widget tests pass unchanged.
2. `flutter analyze`, `flutter test --reporter expanded`, and `flutter build web --release` pass.
3. Forbidden old palette strings are absent from `lib/`.
4. `Color(0x` and `Colors.` are absent outside theme/token files.
5. No new screen layout is a color-only restyle; each composition must differ from main.
6. No new pub packages are introduced; both fonts are bundled locally under SIL Open Font Licenses.
