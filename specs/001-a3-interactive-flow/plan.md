# Implementation Plan: VetAware AI Assignment 3 Interactive Flow

**Branch**: 001-a3-interactive-flow | **Date**: 2026-12-12 | **Spec**: spec.md

## Summary

Complete the existing Assignment 3 flow without replacing the Assignment 2 UI. Retain the Pet entity, seeded sample pets, reusable PetCard, Add Pet bottom-sheet form, Pet Profile screen, five-tab MainShell, and Hero animation. Correct Home preview navigation so it passes the matching Pet object. Use one app-session in-memory collection so additions are not lost when a secondary route creates another MainShell. Add widget tests for those integration paths.

## Technical Context

- **Language/Version**: Dart SDK constraint ^3.13.4.
- **Framework**: Flutter stable 3.47.5 (version configured in existing CI).
- **Primary Dependencies**: Flutter SDK, flutter_test, flutter_lints, cupertino_icons. No new dependency planned.
- **Storage**: In-memory List only. No database or persistence.
- **Testing**: Flutter widget tests in test/.
- **Target Platform**: Existing Flutter targets; CI currently verifies a web release build.
- **Project Type**: Single Flutter application.
- **State Management**: Existing StatefulWidget/setState and IndexedStack patterns.
- **Constraints**: Preserve existing UI/theme/assets; keep changes small; no Assignment 4 features.
- **Scale/Scope**: One Pet entity, five starter objects, Add Pet flow, five main navigation sections.

## Constitution Check

- Existing architecture and UI are retained: **PASS**.
- No new package or persistent storage: **PASS**.
- Existing typed Pet result and setState flow retained: **PASS**.
- All new route transitions pass required data: **GAP TO FIX** for Home preview rows.
- In-memory data survives route-created MainShell instances: **GAP TO FIX** because each MyPetsScreen currently copies the seed list into a fresh list.
- Widget tests and CI verification required: **IN PROGRESS**.
- main branch remains untouched: **PASS**.

## Repository Findings

- lib/main.dart defines named routes and extracts a Pet from /pet-profile arguments.
- lib/screens/main_shell.dart owns the five main tabs using IndexedStack.
- lib/screens/my_pets_screen.dart already uses StatefulWidget, ListView.builder, PetCard, Navigator result handling, setState, and ScaffoldMessenger.
- lib/screens/add_pet_screen.dart contains a Stateful bottom-sheet Form with four TextFormField instances, controllers, validators, and Navigator.pop result.
- lib/screens/pet_detail_screen.dart receives a Pet and has a matching Hero tag with PetCard.
- lib/screens/home_screen.dart currently opens /pet-profile from four static pet previews without route arguments.
- lib/screens/my_pets_screen.dart currently copies dummyPets into each screen instance; existing sub-screen bottom navigation can create a new MainShell, which resets that copy.

## Technical Approach

1. Introduce a single mutable, app-session Pet collection initialized from the five existing dummy objects in the existing data layer.
2. Make each MyPetsScreen instance read the shared collection. Keep the current add-result handling and setState call.
3. Make each Home preview resolve its matching Pet from that same collection and pass it as route arguments when opening /pet-profile. If a matching item is absent, send the user to My Pets instead of passing null.
4. Preserve the current detail route, PetProfileScreen design, Add Pet bottom sheet, bottom navigation UI, and Hero tags.
5. Add widget tests for Home preview-to-detail routing, main tab switching, and added-Pet continuity across a route-created MainShell.
6. Run the existing analyzer/test/build workflow; fix only confirmed issues in this scope.

## Project Structure

lib/data/dummy_pets.dart — starter entities and app-session Pet collection.
lib/models/pet.dart — Pet entity.
lib/screens/main_shell.dart — five-section IndexedStack navigation.
lib/screens/my_pets_screen.dart — collection list and add-result handling.
lib/screens/add_pet_screen.dart — Add Pet screen and Form bottom sheet.
lib/screens/pet_detail_screen.dart — selected Pet profile.
lib/screens/home_screen.dart — Home previews route with Pet argument.
lib/widgets/pet_card.dart and lib/widgets/bottom_nav_bar.dart — reusable UI.
test/widget_test.dart and test/pet_flow_test.dart — existing smoke and Pet flow coverage.
test/navigation_flow_test.dart — new integration coverage.

## Verification Strategy

- Test the five seeded objects and ListView.builder.
- Test required-field and age-range validation.
- Test Navigator return of a new Pet, setState list update, and SnackBar.
- Test list and Home preview taps pass a Pet object to the detail route.
- Test bottom-tab switching and back navigation.
- Test added-Pet continuity when navigating from a detail/sub-screen route into a newly created MainShell.
- Run flutter analyze, flutter test --reporter expanded, and flutter build web --release in GitHub Actions.