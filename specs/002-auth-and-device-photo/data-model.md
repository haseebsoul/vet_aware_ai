# Data Model: Demo Authentication and Pet Photos

## LocalUser

Session-only account record owned by `LocalAuthService`.

| Field | Type | Requirement | Purpose |
|---|---|---|---|
| displayName | String | required | Name shown on Profile |
| email | String | required, normalized lowercase | Unique session account key |
| password | String | required | Demo-only credential comparison; memory only |

The map of registered users and the signed-in user are static process memory. There is no serialization, file storage, database, or network call. The password field is not exposed by the public current-user object.

## Pet

Existing entity at `lib/models/pet.dart`; extend it only with the already-intended optional in-memory image bytes.

| Field | Type | Requirement | Purpose |
|---|---|---|---|
| name | String | required | Display name |
| breed | String | required | Breed/species |
| age | int | required | Age in years |
| imagePath | String | required fallback | Bundled image asset for seeded/default pets |
| isVaccinated | bool | required | Vaccination status |
| notes | String | optional | Owner notes |
| imageBytes | Uint8List? | optional | Selected device image held in memory |

Rendering rule:
- If `imageBytes != null`, render `Image.memory` / `MemoryImage`.
- Otherwise render the existing bundled asset from `imagePath`.

Selected bytes are passed with the Pet through the existing Navigator result flow and shared in-memory collection. They do not survive a process restart.
