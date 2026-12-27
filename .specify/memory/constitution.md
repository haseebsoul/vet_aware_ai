# VetAware AI Constitution

## Core Principles

### I. Preserve the Approved Product Experience
Assignment 4 extends the approved Assignment 3 project. Existing screens, navigation, visual hierarchy, and interaction patterns MUST be preserved unless a requirement explicitly requires a behavior change. Do not redesign the app while implementing data persistence.

### II. User Data Isolation
All pet records MUST belong to the authenticated Firebase user. Reads and writes MUST be scoped to \`users/{uid}/pets/{petId}\`. Firestore security rules MUST enforce ownership independently of client-side checks. Never store passwords, authentication tokens, or private credentials in SharedPreferences or source control.

### III. Persistent Data Has a Single Source of Truth
Firestore is the source of truth for pet records. Do not reintroduce a parallel in-memory pet collection or demo records into production screens. Model serialization and deserialization MUST be explicit and testable.

### IV. Test the Behavior, Not Just the Source
Every data-model conversion, validation rule, and important user journey MUST have an automated test where practical. Before declaring a change complete, run the project's Flutter tests and a web build. Record any check that could not be run; never report an unexecuted test as passing.

### V. Keep the Solution Proportionate
Prefer the smallest change that satisfies the assignment. Do not add Firebase Storage, unrelated APIs, architectural rewrites, or new UI systems. Keep image data within Firestore document limits by compressing it before saving.

## Security and Configuration Constraints

- Firebase project: \`vetaware-ai-a4\`.
- Platforms: Android and Web.
- Authentication: Firebase Email/Password.
- Database: Cloud Firestore, default database, region \`asia-south1\`.
- Firebase Storage is intentionally out of scope.
- \`lib/firebase_options.dart\` and \`android/app/google-services.json\` are machine-generated local configuration and MUST remain ignored by Git.
- Firestore rules MUST reject reads and writes that do not belong to the authenticated UID.
- Do not rewrite history, force-push, or alter \`main\` and \`assignment-3-work\` during Assignment 4 work.

## Development Workflow

1. Work only on \`assignment-4-work\`.
2. Read the relevant screen, model, service, and tests before editing.
3. Write or update focused tests for each defect or behavior.
4. Run \`flutter pub get\`, \`flutter test\`, and \`flutter build web --debug\` after changes.
5. Verify Firebase rules deployment and an authenticated CRUD journey against the actual Firebase project.
6. Commit verified work. Move the \`A4\` tag only after the final verification passes.
7. Preserve the existing Assignment 3 design and document any intentionally static content.

## Governance

This constitution governs all Assignment 4 changes. Any proposed exception must be recorded in the feature plan with its reason and impact. A change is complete only when implementation, tests, security configuration, and submission evidence agree.

**Version**: 1.0.0 | **Ratified**: 2026-12-13 | **Last Amended**: 2026-12-13
