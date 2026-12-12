# Feature Specification: VetAware AI Assignment 3 Interactive Flow

**Feature Branch**: 001-a3-interactive-flow
**Created**: 2026-12-12
**Status**: Implemented; automated verification passed
**Input**: Complete the existing VetAware AI Flutter project against CSC303 Assignment 3, using the existing Assignment 2 screens and the Spec Kit SDD workflow.

## Context and Scope

Assignment 3 turns the existing Assignment 2 UI into a working application flow. The project already contains the main Pet model, five sample pets, a My Pets list, an Add Pet form, a Pet Profile screen, a five-section bottom navigation shell, and a Hero transition.

This feature is a completion and correctness pass over that existing implementation. It is not a redesign and does not add Assignment 4 persistence or device/API functionality.

## User Scenarios & Testing

### User Story 1 — Browse pets and open the correct profile (Priority: P1)

As a pet owner, I can view the pets in my collection and open the profile of the pet I select.

**Why this priority**: Selecting an entity and sending that same object to the detail screen is a central Assignment 3 requirement.

**Independent Test**: Start in My Pets, select a sample pet, and verify that the detail screen displays that pet's name, breed, age, and notes. Return to the list and verify it remains available.

**Acceptance Scenarios**:
1. **Given** the app has its five starter pets, **When** My Pets opens, **Then** all five render with the existing PetCard in a ListView.builder.
2. **Given** a pet card is visible, **When** the user selects it, **Then** the selected Pet object is passed to PetProfileScreen and its details are displayed.
3. **Given** a pet preview appears on Home, **When** the user selects it, **Then** it opens the matching Pet profile with a non-null Pet object.
4. **Given** a Pet Profile is open, **When** the user uses its back control, **Then** the previous screen is restored without a runtime route error.

### User Story 2 — Add a pet and see the updated collection (Priority: P1)

As a pet owner, I can enter a pet's details, receive validation feedback, save the pet, and see it appear in My Pets.

**Why this priority**: Returning a new entity from a form and updating the list with setState are explicit Assignment 3 rubric items.

**Independent Test**: Open Add Pet, submit an empty or invalid form and verify validation messages, then enter valid data, save, and verify the new Pet appears in the list with a SnackBar confirmation.

**Acceptance Scenarios**:
1. **Given** the Add Pet form is open, **When** required fields are empty or age is outside 0–30, **Then** validation prevents the form from returning a Pet.
2. **Given** valid name, breed, and age values, **When** the user saves, **Then** the form returns a newly created Pet object through Navigator.pop.
3. **Given** the parent list receives the Pet, **When** the result is non-null, **Then** the list is updated with setState and a SnackBar confirms the addition.
4. **Given** a Pet has been added, **When** the user navigates between main sections and returns to My Pets during the same app session, **Then** the added Pet remains in the in-memory collection.

### User Story 3 — Navigate between the main sections (Priority: P2)

As a pet owner, I can move between Home, My Pets, Health Check, Learn, and Profile using the existing bottom navigation.

**Why this priority**: Assignment 3 requires at least four connected screens and a Drawer, TabBar, or bottom navigation for the main sections.

**Independent Test**: Start at Home, select each bottom navigation item, and verify the selected section changes. Verify detail and Add Pet back navigation returns to the previous screen.

**Acceptance Scenarios**:
1. **Given** the main app shell is visible, **When** the user selects a bottom navigation item, **Then** the corresponding section becomes active.
2. **Given** a detail or Add Pet route is open, **When** the user uses its back control, **Then** the previous screen is restored.
3. **Given** a Pet has been added in the current app session, **When** a secondary route opens another MainShell instance, **Then** the shared in-memory Pet collection remains consistent.

### User Story 4 — See the pet image transition (Priority: P3, Bonus)

As a pet owner, I see the selected pet's image transition from the list card into its detail profile.

**Why this priority**: The Hero animation is one of the two permitted Assignment 3 bonus options.

**Independent Test**: Open a pet from My Pets and verify the source and destination Hero widgets use the same tag.

## Functional Requirements

- **FR-001**: The application MUST define a Dart class for the main entity, Pet.
- **FR-002**: The application MUST initialize an in-memory collection with at least five Pet objects.
- **FR-003**: My Pets MUST render the collection with ListView.builder and the existing PetCard widget.
- **FR-004**: Selecting a Pet MUST send the selected object to PetProfileScreen through a constructor or route arguments.
- **FR-005**: The Add Pet form MUST contain at least three TextFormField instances with validators and TextEditingController instances.
- **FR-006**: The form MUST return a newly created Pet object with Navigator.pop(context, value).
- **FR-007**: My Pets MUST receive a non-null returned Pet, update its collection inside setState, and display a SnackBar using ScaffoldMessenger.
- **FR-008**: The app MUST provide bottom navigation or an equivalent Drawer/TabBar for at least four connected main sections.
- **FR-009**: Back navigation MUST work from the Pet Profile and Add Pet flows.
- **FR-010**: The in-memory Pet collection MUST remain consistent while the app process is running, including when the current navigation flow creates another MainShell instance.
- **FR-011**: Home pet preview taps MUST NOT navigate to a Pet Profile route without the corresponding Pet object.
- **FR-012**: The application MUST implement at least one permitted bonus. The existing Hero transition is the selected bonus.
- **FR-013**: Assignment 3 MUST NOT introduce Firebase, remote APIs, a database, or persistent storage.

## Key Entities

- **Pet**: The main entity. Current attributes are name, breed, age, imagePath, isVaccinated, and optional notes.
- **In-memory Pet collection**: The mutable list of Pet objects used by My Pets and Home preview navigation during one app run.

## Assumptions

- The existing Assignment 2 screens and theme are the approved visual baseline.
- The five existing starter pets are retained.
- The Add Pet form may continue to use the existing bottom-sheet design; it is still a Form and returns a Pet result through Navigator.pop.
- The Hero animation is the selected bonus, so login validation is not required for the bonus.
- The current in-memory collection is intentionally lost when the app process restarts.
- No Screen Plan update is required because existing screens are retained.

## Out of Scope

- Firebase, cloud/database persistence, local database, or API integration.
- Authentication redesign or login/signup validation.
- Health-check logic, appointment booking, settings, or other Assignment 2 visual placeholders unrelated to the rubric.
- Visual redesign, dependency upgrades, or broad architectural refactoring.

## Success Criteria

- **SC-001**: At least five starter Pet objects are visible in My Pets.
- **SC-002**: A selected Pet opens its detail screen with the selected object's data.
- **SC-003**: A valid form submission returns a Pet, adds it to the collection, updates the visible count, and shows a SnackBar.
- **SC-004**: Invalid required fields and invalid age values prevent saving.
- **SC-005**: Home preview taps open the matching profile without missing route arguments.
- **SC-006**: Added pets remain available when navigating between app sections during the same process.
- **SC-007**: Automated widget tests, Flutter analyze, and a release build complete successfully.
- **SC-008**: The list-to-detail Hero transition remains functional.
