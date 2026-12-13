# Image credits and asset provenance

## FIELDNOTE v3 active screens

No third-party photographic images are used by the redesigned screens. Pet and health illustrations are drawn with Flutter widgets and Material vector icons. No additional binary image files are required.

## Archived legacy images

The following files are byte-identical copies of the pre-existing `assets/images/` files on the main branch. They are preserved under `assets/images_backup/` are not referenced by FIELDNOTE v3 screens, and are excluded from the Flutter runtime asset manifest. Their original source URLs and license records were not present in the repository at the time of this redesign; this file does not assert that they are cleared for reuse.

| Archived file | Original source | License |
|---|---|---|
| `Pet_add.png` | Legacy project asset; source URL not recorded | Not documented; archived only |
| `bella_dog.jpg` | Legacy project asset; source URL not recorded | Not documented; archived only |
| `coco_parrot.jpg` | Legacy project asset; source URL not recorded | Not documented; archived only |
| `luna_cat.jpg` | Legacy project asset; source URL not recorded | Not documented; archived only |
| `max_dog.jpg` | Legacy project asset; source URL not recorded | Not documented; archived only |
| `pet_care_hero.png` | Legacy project asset; source URL not recorded | Not documented; archived only |
| `pet_login.png` | Legacy project asset; source URL not recorded | Not documented; archived only |
| `pet_signup.png` | Legacy project asset; source URL not recorded | Not documented; archived only |
| `tip_exercise.jpg` | Legacy project asset; source URL not recorded | Not documented; archived only |
| `tip_feeding.jpg` | Legacy project asset; source URL not recorded | Not documented; archived only |
| `tip_hydration.jpg` | Legacy project asset; source URL not recorded | Not documented; archived only |
| `tip_vaccine.jpg` | Legacy project asset; source URL not recorded | Not documented; archived only |
| `user_avatar.png` | Legacy project asset; source URL not recorded | Not documented; archived only |
| `welcome_bg.jpg` | Legacy project asset; source URL not recorded | Not documented; archived only |

No external image file needs to be added to run the redesigned screens.

## Bundled typefaces

- **Manrope** — bundled from Google Fonts repository `google/fonts/ofl/manrope`, source: https://github.com/google/fonts/tree/main/ofl/manrope. Licensed under the SIL Open Font License 1.1. The complete license is included as `assets/fonts/OFL-Manrope.txt`.
- **DM Serif Display** — bundled from Google Fonts repository `google/fonts/ofl/dmserifdisplay`, source: https://github.com/google/fonts/tree/main/ofl/dmserifdisplay. Licensed under the SIL Open Font License 1.1. The complete license is included as `assets/fonts/OFL-DM-Serif-Display.txt`.

Both fonts are included locally in `assets/fonts/`; application startup does not need a font download or additional package.
