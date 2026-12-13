# Feature Specification: Assignment 4 Stabilization and Verification

**Feature Branch**: \`assignment-4-work\`

**Created**: 2026-12-13

**Status**: In Progress

**Input**: Repair the concrete compilation and test failures found after pulling the Assignment 4 implementation, then verify that the delivered persistent pet-management journeys work without changing the approved Assignment 3 screens.

## User Scenarios & Testing

### User Story 1 - Build and Test the A4 Application (Priority: P1)

A developer pulls the A4 branch, resolves its Flutter dependencies, runs the automated tests, and builds the web application without source compilation errors.

**Why this priority**: The project cannot be demonstrated or submitted if test compilation and application compilation fail.

**Independent Test**: Run \`flutter pub get\`, \`flutter test\`, and \`flutter build web --debug --no-wasm-dry-run\` from the repository root.

**Acceptance Scenarios**:

1. **Given** the A4 dependency set is installed, **When** the test suite compiles, **Then** the image service import resolves to the image package library and no test source is syntactically nested inside a widget State class.
2. **Given** the test suite completes, **When** the web build is started, **Then** Flutter compiles \`lib/main.dart\` and creates \`build/web\`.
3. **Given** a test or build fails, **When** the failure is reported, **Then** the actual compiler/analyzer output is retained and no pass is claimed without a successful exit status.

### User Story 2 - Manage Persistent Pet Records (Priority: P1)

An authenticated pet owner can create, read, update, search, and delete pet records. The records remain available after the app is restarted and are isolated from other accounts.

**Why this priority**: Persistent CRUD is the main Assignment 4 objective and the largest marking component.

**Independent Test**: Sign in, create a pet, confirm its Firestore document, edit it, search for it, restart the app, and delete it.

**Acceptance Scenarios**:

1. **Given** a user is signed in, **When** the user creates a pet, **Then** a document is saved under \`users/{uid}/pets/{petId}\` and appears in My Pets.
2. **Given** a pet exists, **When** the user edits or deletes it, **Then** the corresponding Firestore document changes or is removed and the UI updates.
3. **Given** the app is closed and reopened, **When** the same user signs in, **Then** the saved pet is still visible.
4. **Given** two different users, **When** either user opens My Pets, **Then** each user sees only their own pet documents.

### User Story 3 - Sign In and Restore a Preference (Priority: P2)

A user can register and sign in with email/password, stay signed in after a restart, and retain the last pet search query.

**Independent Test**: Create a Firebase account, sign out, sign in again, set a search term, restart, and verify that the session and search are restored.

**Acceptance Scenarios**:

1. **Given** a new valid email/password pair, **When** the user registers, **Then** Firebase Authentication creates the account.
2. **Given** a registered user, **When** the app restarts, **Then** Firebase restores the authenticated session before the initial route is chosen.
3. **Given** a signed-in user has entered a search term, **When** My Pets is reopened, **Then** the saved query is restored from SharedPreferences.

### User Story 4 - Attach a Pet Photo (Priority: P2)

A pet owner can capture a photo or select one from the device gallery while creating or editing a pet. The compressed image is stored with the pet record and is shown in the list and profile.

**Independent Test**: Select an image, save the pet, confirm an image payload exists in Firestore, close/reopen the app, and confirm the image is displayed again.

**Acceptance Scenarios**:

1. **Given** the add/edit form is open, **When** the owner chooses camera or gallery and selects an image, **Then** the form previews the selected image.
2. **Given** the selected image can be compressed within the configured limit, **When** the pet is saved, **Then** the encoded photo is persisted in the pet document.
3. **Given** an image is too large or invalid, **When** compression fails, **Then** a friendly message is shown and the pet form remains usable.

## Edge Cases

- The app is offline or Firestore rejects a request.
- The user opens a protected route without an authenticated Firebase session.
- The current user has no pet records.
- A search query produces no matches.
- A pet document has a missing or malformed optional photo field.
- A selected image cannot be decoded or reduced below the Firestore payload limit.
- A pet is opened for editing without a Firestore document ID.
- Firebase configuration files are absent on a teammate's machine.

## Functional Requirements

- **FR-001**: The application MUST initialize Firebase using the generated platform options before rendering the app.
- **FR-002**: The application MUST authenticate users using Firebase Email/Password.
- **FR-003**: The application MUST store pet documents only at \`users/{uid}/pets/{petId}\`.
- **FR-004**: The application MUST support create, read, update, and delete operations for a pet.
- **FR-005**: The Pet entity MUST provide reliable map serialization and deserialization, including its document ID and optional image payload.
- **FR-006**: Firestore security rules MUST enforce authenticated ownership for every pet read and write.
- **FR-007**: The application MUST save and restore at least one user-specific preference using SharedPreferences.
- **FR-008**: The My Pets screen MUST search stored pet records by name, breed, or notes.
- **FR-009**: The pet form MUST provide camera and gallery image selection.
- **FR-010**: Pet photos MUST be compressed before Base64 encoding and MUST fit within the configured Firestore document budget.
- **FR-011**: The application MUST show loading, empty, no-results, and friendly error states for pet data.
- **FR-012**: Generated Firebase configuration files MUST be excluded from the current Git branch.
- **FR-013**: Existing Assignment 3 screen layouts and navigation MUST remain materially unchanged.

## Key Entities

- **User**: Firebase-authenticated account identified by a UID.
- **Pet**: Owned record with name, breed, age, vaccination state, notes, optional image bytes, and Firestore document ID.
- **Pet Preference**: User-specific last search query held in local SharedPreferences.

## Success Criteria

- **SC-001**: \`flutter test\` completes successfully with exit code 0.
- **SC-002**: The debug web build completes successfully and produces \`build/web\`.
- **SC-003**: Create/read/update/delete can be demonstrated against Firestore for one authenticated account.
- **SC-004**: A pet remains visible after closing and reopening the application.
- **SC-005**: A second test account cannot read the first account's pet documents.
- **SC-006**: A selected pet photo is visible after the pet is reloaded from Firestore.
- **SC-007**: No generated Firebase configuration file is tracked in the current branch.

## Assumptions

- The user has already enabled Email/Password authentication and created the Firestore default database in project \`vetaware-ai-a4\`.
- Each developer generates their local \`firebase_options.dart\` and Android Google Services configuration with FlutterFire CLI.
- Internet access is available for live authentication and Firestore CRUD demonstrations.
- The app continues to target Android and Web; Firebase Storage remains disabled.
