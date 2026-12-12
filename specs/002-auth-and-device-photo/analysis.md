# Specification Analysis: Demo Authentication and Device Pet Photos

## Findings at the A3 baseline

| Reported behavior | Root cause | Required result |
|---|---|---|
| Empty Sign In opens dashboard | Prior code had unconditional navigation | Required-field validators block route transition |
| Any valid-looking email/password opens dashboard | No account store or credential comparison | Only registered email plus matching password authenticates |
| Direct main route can render without login | Main named routes are unguarded | Route guard requires current in-memory session |
| Logout does not clear session state | No authentication session exists | LocalAuthService.signOut clears current user |
| No obvious computer photo control | Photo action is a decorative tile in the second-stage form sheet | Explicit labelled button in the actual Add Pet form |
| Selected image must be visible in list/profile | Pet bytes flow exists from prior PR but UI discoverability is weak | Picker preview, Pet.imageBytes, Image.memory/MemoryImage in both views |

## Requirement Coverage

| Requirement | Planned evidence |
|---|---|
| Empty/malformed field validation | auth_validation_test.dart |
| Unregistered account rejected | auth_validation_test.dart |
| Wrong password rejected | auth_validation_test.dart |
| Registered account accepted | auth_validation_test.dart |
| Duplicate email rejected | local_auth_service_test.dart |
| Logout clears session | local_auth_service_test.dart |
| Main routes guarded | auth_guard_test.dart |
| Explicit computer picker CTA and preview | pet_photo_test.dart |
| Selected bytes returned with Pet | pet_photo_test.dart |
| Selected image renders on card/profile | pet_photo_test.dart |
| No persistence/external service | Constitution, source review, and manual restart check |

## Out of Scope

- Production authentication, remote identity provider, password reset, email verification.
- Database, API, cloud/local persistent storage, or photo upload.
- Editing/deleting seeded pet data beyond existing A3 behavior.
