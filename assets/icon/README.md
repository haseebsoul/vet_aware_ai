# VetAware AI launcher icon

The launcher mark is original artwork created for this repository. It combines a
coral paw and a medical cross inside a pale shield on a deep sea-glass field.
No third-party artwork or font assets are embedded in the icon.

## Files

- `vetaware_app_icon.svg` — editable vector source, 1024 × 1024 viewBox.
- `vetaware_app_icon.png` — 1024 × 1024 full-color master image.
- `vetaware_app_icon_foreground.png` — 1024 × 1024 transparent adaptive foreground.

## Regenerate platform icons

From the repository root:

```sh
flutter pub get
dart run flutter_launcher_icons
```

The output targets are configured in `pubspec.yaml` for Android, iOS, web,
Windows, and macOS.
