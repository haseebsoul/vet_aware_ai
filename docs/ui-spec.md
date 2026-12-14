# VetAware AI UI Design Specification

Flutter/Dart visual specification, December 13, 2026. Apply screen by screen in `D:\vet_aware_ai_assignment3` on `feature/vetaware-platform-completion`.

## Priority and safety

1. Existing behavior, data and navigation always win.
2. Follow the original redesign brief.
3. Follow this specification for visual details.
4. Retain current styling only where none of the above specifies a choice.

Do not alter Firebase, authentication, Firestore, repositories, services, models, validation, controllers, business logic, routes, callbacks or tests. Do not commit, push, merge, reset, clean or deploy. Preserve all existing uncommitted work. Read each local screen before changing it; never invent content or controls for screens only mentioned in the brief.

## Palette and surfaces

Use these tokens (red is reserved for errors and urgent warnings):

| Token | Hex | Use |
|---|---|---|
| teal | `#16B8A6` | accent and indicators; not white-text button fill |
| tealDeep | `#0F766E` | primary buttons, links and focus |
| tealPressed | `#0C5F59` | hover/pressed |
| tealSoft | `#E8F8F6` | selected surface |
| tealLine | `#BFEAE4` | tinted border |
| canvas | `#F7FAFC` | page background |
| surface | `#FFFFFF` | cards, forms, sheets, navigation |
| sunken | `#EEF3F7` | disabled fields and neutral badges |
| border | `#E2E8F0` | dividers and card edges |
| inputBorder | `#8494A8` | input outlines only |
| ink | `#17212F` | readable headings/body |
| slate | `#65758B` | supporting text/icons on white |
| slateDeep | `#506075` | small text on canvas/tint |
| danger / dangerSoft | `#B3261E` / `#FCEEEE` | errors and urgent warnings |

Use canvas, white surfaces, and at most one substantial teal-tinted highlight per screen. Avoid cream, beige, yellow, botanical patterns, giant grey panels, random blobs, excessive glass, and card-in-card layouts. Restrained gradients are for a selected hero/featured section only.

Create `lib/theme/app_colors.dart` using the token names above. Keep existing `AppTheme` aliases temporarily and map them to the new tokens. Also replace screen-local old colors. Add Figtree assets only if available with a license; otherwise retain the current font and report that limitation.

## Typography, spacing and components

- Display 32/40 (40/48 desktop), page title 24/32, section title 18/24, card title 16/22, body/input 15/22 or 16/24, field label/supporting 13/18, helper 12/16.
- Weights 400–700 only; no text below 12. Sentence case; no widely tracked all-caps labels. Letter spacing is zero except -0.4 for display/title.
- Spacing scale: 4, 8, 12, 16, 24, 32, 48. Mobile/tablet/desktop page edge: 16/32/40. Cards 16px padding, 12px between cards, 32px between sections.
- Radius: badge 8, buttons/fields 12, cards/images 16, sheets/hero 24. Borders 1px. One soft shadow for raised content only.
- Material rounded icons: 20px fields/rows, 24px nav, 32px empty state. Icon-only actions need tooltips.
- Inputs need visible labels, focus/error/disabled states. Buttons need hover/pressed/focus/disabled/loading states. Preserve exact existing labels, validation and callbacks.
- Use subtle native Flutter animation (about 160–240ms); respect reduced motion where practical.

## Screen layouts

Redesign all actual local screens with purpose-specific compositions: Welcome/Login/Sign Up; Home; pet directory, add/edit and detail/profile; Health Check and records; veterinarian discovery/detail/application; booking and owner/veterinarian appointments; Reminders; Profile/Edit Profile; Learning; and any other discovered screens.

- Welcome: pet-image hero, clear veterinary positioning, one main CTA, responsive editorial content.
- Authentication: professional form card and suitable existing illustration. Preserve exact existing operations and controls.
- Home: improve data hierarchy and sections using actual Firebase/user data only. Never invent counts, pets, records, appointments, reminders or notifications.
- Pets: real images when available, refined details and forms, responsive grid and genuine empty state.
- Health Check: distinctive assessment composition, actual inputs/results only, clear consultation guidance; do not claim nonexistent ML capability.
- Records: readable timeline/grouping with actual records and real empty/loading states.
- Veterinarian/appointments: real provider state and availability, clear booking/status hierarchy.
- Learn: “Pet Care Academy”, supporting description, prominent existing article, refined search, horizontally scrollable existing categories, editorial article cards and education disclaimer. Preserve article data, filtering and callbacks; remove fabricated view counts and false tap affordances.
- Profile: actual account data, grouped settings, only working navigation actions.

Use a compact patient identity strip wherever a screen concerns one selected pet, but show a pet-change control only where existing code already allows selection.

## Five-tab navigation

Keep `BottomNavBar`, its `currentIndex`, `onTabSelected`, routes, tab indices and selection behavior. Tabs remain Home, Pets, Check, Learn, Profile. Use white/cloud dock, teal selected state, slate inactive state, subtle animated indicator/icon and 180–220ms motion. Preserve the existing rounded pet and medical-services icon identifiers in selected/unselected variants. Respect SafeArea and keep content clear of the dock. Adapt width/spacing on tablet/desktop.

## Existing trust issues to inspect before styling

Check current local code before acting on these observations; fix presentation only unless separately authorized. Replace fixed greetings with existing user display name; remove fixed vaccine/upcoming numbers if not data-backed; remove inert bell/dot and fake veterinarian/booking block; remove identical invented pet history, percentages and habit chips; do not present inert Health Check controls as functional; remove fabricated Learn views and nonfunctional filters/taps; remove inert social sign-in controls; remove Profile rows without actions; use initials instead of a shared stock user avatar; retain pet favorite only if it is currently supported and document that it resets. Never invent substitute data. Preserve all test-required labels/widgets/icons discovered locally.

## Responsive and verification requirements

At about 390px: comfortable margins, suitable single-column flow, no overflow, SafeArea and navigation clearance. At about 1366px: constrained width, purposeful multi-column layouts, no stretched cards or excessively wide text. Inspect screens and interactions in Chrome; capture representative screenshots when possible.

Before implementation, inspect the local screen inventory and public test constraints. Run `flutter analyze`, `flutter test`, and `flutter build web --release --no-wasm-dry-run`; then `flutter run -d chrome`. Inspect the final diff for presentation-only changes. Do not claim a screen or viewport was inspected unless it was.

## Phased execution prompts

1. **Foundation and navigation:** “Inspect local tests and current tokens/navigation. Implement only palette tokens, shared presentation controls, and the five-tab dock while preserving exact behavior. Analyze and test.”
2. **Welcome and authentication:** “Redesign Welcome, Login, and Sign Up compositions. Preserve exact tested text, widget types/order, validation and callbacks. Check 800×600 as well as mobile.”
3. **Home and pets:** “Redesign Home, My Pets, Add/Edit Pet and Pet Profile using only actual data. Preserve Firebase streams and pet structure.”
4. **Healthcare and learning:** “Redesign Health Check, Health Records and Pet Care Academy. Keep existing assessment/record/article logic and present genuine empty/loading states.”
5. **Veterinary workflows:** “Inspect and redesign local veterinarian, application, booking and appointment screens. Preserve provider approval, availability and booking behavior.”
6. **Remaining screens:** “Redesign Reminders, Profile/Edit Profile and other discovered screens. Keep only existing working actions.”
7. **Visual QA and handoff:** “Run the app and inspect all screens at 390px/1366px, fix visual-only issues, run analysis/tests/release build, inspect diff, and update the handoff with exact results and limitations.”

If an actual limit prevents completion, update `docs/CODEX_UI_REDESIGN_HANDOFF.md` with completed files, verified commands, remaining screens and the next exact step. Never report incomplete work as finished.
