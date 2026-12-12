# VetAware AI — UI Redesign v2 Plan

## Batch A — Design foundation

1. Add central palette, spacing, radius, breakpoint, shadow, and motion tokens.
2. Add a two-family typography scale using Manrope and Inter.
3. Replace AppTheme with a single light Material 3 theme; retain temporary compatibility aliases.
4. Add reusable AppButton, AppCard, AppTextField, and AppSectionHeader widgets.
5. Replace PetCard styling while preserving constructor, favourite state, Hero tag, delay, and tap callback.
6. Replace the compact navigation presentation and add a matching wide NavigationRail.
7. Update MainShell responsively while preserving its selected-index state and five-page IndexedStack.

## Batch B — Screen rebuild

Rebuild Welcome, Sign In, Sign Up, Home, My Pets, Health Check, Learn, Profile, Pet Profile, and Add Pet. Retain the existing photos, constructors, route operations, validators, model data, in-memory state, and form return values.

## Batch C — Icon and polish

Create an original 1024 × 1024 app icon, document its source/license, configure flutter_launcher_icons, then review responsive spacing, contrast, text scaling, reduced motion, and interaction states.

## Verification policy

Flutter is not executable in the current authoring environment. Do not describe any file set as compiling or tested until the user runs Flutter locally. After each batch, the user runs:

- `flutter pub get`
- `flutter analyze`
- `flutter test`
- `flutter run`

Report exact diagnostics and fix only affected files.
