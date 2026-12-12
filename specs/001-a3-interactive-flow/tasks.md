# Tasks: VetAware AI Assignment 3 Interactive Flow

**Input**: spec.md, plan.md, research.md, and data-model.md.
**Branch**: 001-a3-interactive-flow

## Phase 1: Existing implementation (verified at baseline)

- [x] T001 Confirm repository baseline and work from assignment-3-work; leave main unchanged.
- [x] T002 Verify the Pet entity and five sample objects in lib/models/pet.dart and lib/data/dummy_pets.dart.
- [x] T003 Verify My Pets uses StatefulWidget, ListView.builder, and PetCard in lib/screens/my_pets_screen.dart.
- [x] T004 Verify Add Pet has four TextFormField instances, controllers, validators, and returns a Pet in lib/screens/add_pet_screen.dart.
- [x] T005 Verify returned Pet is added with setState and ScaffoldMessenger SnackBar in lib/screens/my_pets_screen.dart.
- [x] T006 Verify five-section bottom navigation and the matching list/detail Hero tags.
- [x] T007 Verify baseline GitHub Actions analyze, tests, and web release build passed on commit f902cba400c1cae32955d999a0f3f244e0de7021.

## Phase 2: User Story 1 — Browse pets and open the correct profile (P1)

- [x] T008 [US1] Add a single app-session mutable Pet collection initialized from the five seeds in lib/data/dummy_pets.dart.
- [x] T009 [US1] Update lib/screens/my_pets_screen.dart to read the shared collection while retaining the existing setState update flow.
- [x] T010 [US1] Update the four Home preview callbacks in lib/screens/home_screen.dart to pass the matching Pet object to /pet-profile; fall back to My Pets if no matching item exists.
- [x] T011 [US1] Add widget coverage proving a Home preview opens the matching Pet Profile in test/navigation_flow_test.dart.

## Phase 3: User Story 2 — Add a pet and see the updated collection (P1)

- [x] T012 [US2] Preserve the existing form, four controllers, field validators, and Navigator.pop result in lib/screens/add_pet_screen.dart.
- [x] T013 [US2] Preserve typed result handling, setState, and SnackBar behavior in lib/screens/my_pets_screen.dart.
- [x] T014 [US2] Keep and verify required-field and age-range widget validation coverage in test/pet_flow_test.dart.
- [x] T015 [US2] Add test isolation that resets the in-memory Pet collection before each flow test in test/pet_flow_test.dart.

## Phase 4: User Story 3 — Navigate between main sections (P2)

- [x] T016 [US3] Preserve the five-section IndexedStack and shared BottomNavBar in lib/screens/main_shell.dart and lib/widgets/bottom_nav_bar.dart.
- [x] T017 [US3] Add widget tests for changing main tabs and retaining the added Pet after navigation creates another MainShell in test/navigation_flow_test.dart.
- [x] T018 [US3] Verify back navigation from Pet Profile and Add Pet with widget tests.

## Phase 5: Bonus and documentation

- [x] T019 Preserve the existing matching Hero tags in lib/widgets/pet_card.dart and lib/screens/pet_detail_screen.dart.
- [x] T020 Review/update README.md so it accurately describes the completed Assignment 3 flow and test commands.
- [x] T021 Run Flutter analyze, the full widget test suite, and release web build on the completed branch.
- [x] T022 Review final diff for scope, generated files, and unintended UI changes.
- [ ] T023 After the final verified commit is selected, ensure the submission tag A3 points to that commit; do not move the tag during implementation.
- [ ] T024 Prepare the source ZIP named GroupNo_A3.zip after the group number is known and provide the 1–2 minute recording checklist.

## Final Status

- The functional and automated-verification tasks are complete on the feature branch.
- T023 remains pending because the existing A3 tag currently targets an older commit; move it only after the completed change is merged and the final submission commit is fixed.
- T024 remains pending until the submission ZIP is prepared and the group number is supplied.

## Execution Order

1. T008–T022 are complete and verified by GitHub Actions run 49011207614.
2. Merge the reviewed feature branch into assignment-3-work.
3. Retarget the A3 submission tag to the final merged commit and prepare the group ZIP.
