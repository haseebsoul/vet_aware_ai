# Specification Analysis — Assignment 3 Interactive Flow

**Date**: 2026-12-12
**Baseline**: assignment-3-work at f902cba400c1cae32955d999a0f3f244e0de7021

## Requirement Traceability

| Assignment requirement | Existing evidence | Initial verdict | Planned action |
|---|---|---|---|
| 1. Entity + 5 objects | Pet model; dummyPets contains five | Satisfied | Preserve |
| 2. ListView + custom card | MyPetsScreen ListView.builder + PetCard | Satisfied | Preserve |
| 3. Four connected screens + back | Welcome/Login/MainShell tabs/AddPet/PetProfile; Navigator routes and back buttons | Mostly satisfied | Add focused navigation/back tests |
| 4. Send selected object to detail | MyPetsScreen passes Pet in RouteSettings arguments | Satisfied on list flow; Home preview flow is broken | Pass Pet from Home previews |
| 5. Form returns object + setState | AddPetSheet returns Pet; parent appends inside setState | Satisfied | Preserve |
| 6. Three TextFormFields + validation/controllers | Four actual widget instances created through helper; four controllers; validators for name, breed, age | Satisfied | Preserve and keep tests |
| 7. SnackBar | ScaffoldMessenger after add | Satisfied | Preserve |
| 8. Main section navigation | Five-tab BottomNavBar and IndexedStack | Satisfied | Add tab-navigation test |
| Bonus | Hero tag matches between PetCard and PetProfileScreen | Satisfied | Preserve and keep test |

## Consistency and Coverage Findings

- Requirements do not call for Firebase, a database, or persistent storage. The plan explicitly forbids these.
- The existing bottom-sheet form is a real Form and contains four TextFormField instances. The helper method means the source file contains only one literal TextFormField constructor; runtime widget count is four.
- The current Home preview route omits a required Pet argument. This is a concrete mismatch with the route contract and must be fixed.
- Each MyPetsScreen currently creates a separate copy of dummyPets. Because existing nested navigation can create another MainShell, the new screen can display only the five seeds and hide an item added in the same app session. Use one shared in-memory collection.
- UI/theme changes are unnecessary. Login validation is unnecessary because the Hero bonus is already implemented.
- Baseline CI was green on the inspected HEAD, but baseline widget coverage did not exercise Home preview navigation or collection continuity across shell instances.

## Analysis Verdict

**Not yet converged.** The rubric's main implementation is present, but two integration defects and their regression tests remain. Proceed with the scoped tasks only.