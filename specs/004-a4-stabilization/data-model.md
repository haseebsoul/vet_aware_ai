# Data Model: VetAware A4

## User

Firebase Authentication identity.

- \`uid\`: Firebase-generated immutable user identifier.
- \`email\`: account email.
- \`displayName\`: optional display name maintained by Firebase Auth.

## Pet

Firestore path: \`users/{uid}/pets/{petId}\`

| Field | Type | Description |
|---|---|---|
| \`name\` | string | Pet's display name |
| \`nameLower\` | string | Lowercase name used for exact-match helper queries |
| \`breed\` | string | Breed label |
| \`breedLower\` | string | Lowercase breed label |
| \`age\` | integer | Age in years |
| \`imagePath\` | string | Fallback bundled image path |
| \`imageBase64\` | string or null | Compressed JPEG bytes encoded as Base64 |
| \`isVaccinated\` | boolean | Vaccination status |
| \`notes\` | string | Owner notes |
| \`ownerUid\` | string | UID of the owning Firebase account |
| \`createdAt\` | ISO-8601 string | Creation time |
| \`updatedAt\` | ISO-8601 string | Last update time |

The Firestore document ID is mapped to \`Pet.id\`; it is not duplicated as a required document field.

## Pet Preference

Stored locally with SharedPreferences under:

\`vetaware_last_pet_search_{uid}\`

Value: last search query string for the signed-in user. No credentials or authentication tokens are stored.

## Photo Payload Budget

- Source image is decoded, orientation-corrected, resized, and JPEG-encoded.
- Compressed binary limit: 560 KiB.
- Base64 string length is bounded by Firestore rules at 770,000 characters.
- Firestore's document-level size limit remains the final constraint; a failed write must be surfaced to the user.
