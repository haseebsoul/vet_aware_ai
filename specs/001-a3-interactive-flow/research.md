# Research: VetAware AI Assignment 3 Interactive Flow

**Date**: 2026-12-12
**Baseline**: assignment-3-work at f902cba400c1cae32955d999a0f3f244e0de7021

## Existing Behavior Confirmed

- Flutter app uses MaterialApp named routes and a MainShell with five tabs.
- The main entity is Pet. Five starter objects exist in lib/data/dummy_pets.dart.
- My Pets already builds a ListView.builder with PetCard.
- The Add Pet screen opens a modal bottom-sheet Form. Its helper creates four TextFormField instances: name, breed, age, and optional notes. Four TextEditingControllers are disposed correctly. Name and breed are required; age must be a whole number from 0 through 30.
- The modal returns a Pet through Navigator.pop. AddPetScreen forwards that Pet to MyPetsScreen, which adds it and calls setState, then displays a SnackBar.
- Pet Profile accepts a Pet object, displays its data, and shares a Hero tag with PetCard.
- Bottom navigation exposes Home, Pets, Check, Learn, and Profile.
- GitHub Actions run 48990513103 for the baseline commit completed successfully. Its analyzer, widget tests, and web release build steps all succeeded.

## Defects / Risks Found

### 1. Home preview route omits the required Pet argument

The four Home pet rows call Navigator.pushNamed(context, '/pet-profile') without arguments. The route in main.dart casts its arguments to Pet. These taps can fail at runtime.

**Decision**: Resolve the matching object from the shared in-memory collection and pass it as route arguments. If the collection no longer contains the static preview item, route to My Pets instead of passing null.

### 2. Pet collection is recreated for each MyPetsScreen instance

MyPetsScreen currently uses List<Pet>.from(dummyPets). MainShell route aliases create new MainShell instances, and bottom navigation on detail/Add screens can navigate through those aliases. A new shell receives a fresh copy and can hide a pet added earlier in the same app run.

**Decision**: Keep one mutable in-memory collection initialized once from the seed objects. MyPetsScreen instances use that shared list but continue to call setState after adding an object. Tests reset the collection to the five starter objects between test cases.

## Alternatives Considered

- **Send the user back to My Pets from Home previews**: Avoids the crash but does not provide the expected detail behavior for a pet preview. Passing the matching Pet is more consistent with the existing UI.
- **Add Firebase or local database storage**: Rejected because Assignment 3 explicitly requires in-memory data and persistence belongs to Assignment 4.
- **Introduce Provider, Riverpod, or another state package**: Rejected because the current scope is small and the project has no such dependency. A single app-session List is enough.
- **Rebuild the entire navigation architecture**: Rejected because MainShell and BottomNavBar already exist. The fix can use the current route mechanism.

## Version and CI Evidence

- The repository pubspec declares Dart SDK ^3.13.4.
- The existing CI workflow pins Flutter stable 3.47.5.
- The current baseline CI run succeeded for analyze, tests, and a web release build.
- No package upgrade is needed for this feature.

## Resolution

- The Home preview route defect is resolved: each preview finds and forwards its Pet object.
- The per-screen list-copy issue is resolved: MyPetsScreen now reads the single app-session petCollection.
- GitHub Actions run 49011207614 on commit 1238afb3a9d463dcbaba8f0b1c791d2f36985f63 passed analyze (no issues), all seven widget tests, and the web release build.
