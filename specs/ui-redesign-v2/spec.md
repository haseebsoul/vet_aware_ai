# VetAware AI — UI Redesign v2 Specification

**Baseline:** `main` at commit `7b8570112b37152f9ef302fec70948c75e1ca1db`  
**Implementation branch:** `ui-redesign-v2`  
**Scope:** Visual redesign only. All existing application behavior remains authoritative.

## Product goal

Replace the mixed dark/light, hard-coded styling with one distinctive, accessible, light-only Material 3 design system for VetAware AI. The interface should feel calm, clinically credible, welcoming to pet owners, and visually consistent across mobile and wide layouts.

## Screens in scope

1. Welcome / landing
2. Sign In
3. Sign Up
4. Home dashboard
5. My Pets and Pet Cards
6. Health Check
7. Learn
8. Profile
9. Pet Profile
10. Add Pet and its form sheet

## Global design requirements

- Light theme only, using Material 3.
- All colors, text styles, font families, spacing, radii, breakpoints, and motion durations must come from theme/token files.
- No per-screen color constants.
- Use the Tidal Mineral palette.
- Use Manrope for headings and Inter for body copy and controls.
- Preserve existing photographs and their current asset paths.
- Remove blur, glow, radial-gradient, and floating-paw decoration.
- Use subtle entrance, stagger, press, and progress animations; simplify or skip non-essential motion when the platform requests reduced motion.
- Use the same five navigation destinations on all layouts: Home, Pets, Check, Learn, Profile.
- Use a bottom NavigationBar on narrow layouts and a NavigationRail on wide layouts, both controlled by the existing MainShell selected index and callback.

## Functional invariants

The redesign MUST NOT alter:
- Authentication or credential handling.
- Existing validators, validation messages, or form-submission behavior.
- Named routes, route names, route arguments, or Navigator operations.
- The Pet model or its fields.
- Image-picker usage, asset paths, or selected-photo behavior.
- In-memory pet collections, setState ownership, or returned Pet objects.
- Existing public constructor parameters and callbacks relied on by screen logic.
- The Hero tag contract between PetCard and PetProfileScreen.

## Batch boundaries

- **Batch A:** Theme tokens, typography, shared controls, PetCard, responsive navigation shell.
- **Batch B:** Full visual rebuild of Welcome, Sign In, Sign Up, Home, My Pets, Health Check, Learn, Profile, Pet Profile, and Add Pet.
- **Batch C:** Original launcher icon, platform icon generation configuration, polish, animation/accessibility review, and final handoff.

## Batch A acceptance criteria

- AppTheme exposes one light Material 3 theme and retains compatibility getters used by existing screens until Batch B migrates them.
- Shared button, card, text-field, section-heading, and navigation widgets are reusable.
- PetCard preserves its public constructor, favourite toggle, Hero tag, stagger delay, and tap callback.
- MainShell preserves initialIndex, IndexedStack state, tab order, and Home's View All Pets callback.
- At widths below 960 logical pixels the shell uses a bottom NavigationBar; at 960 and above it uses a NavigationRail.
- Reduced-motion settings remove the PetCard slide/entrance movement.
- No production behavior, models, services, routes, or photographs are changed.

## Verification

Run locally after applying the batch:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

No build or test result is claimed by this specification.
