# Quickstart and Verification: Assignment 3

## Environment

- Flutter stable 3.47.5 (matches repository CI).
- Dart SDK constraint: ^3.13.4.
- Run commands from the Flutter project root, the folder containing pubspec.yaml.

## Run

    flutter pub get
    flutter run

## Automated checks

    flutter analyze
    flutter test --reporter expanded
    flutter build web --release

## Manual 1–2 minute demonstration

1. Launch VetAware AI and continue from Welcome/Login to the main app.
2. Open My Pets from the bottom navigation and show the five starter PetCard items.
3. Select a pet, show its Pet Profile data and Hero image transition, then use the back arrow.
4. Open Add Pet. Submit the empty form and show required validation. Enter an age outside 0–30 and show the range validation.
5. Enter a valid name, breed, and age; save. Show the new item, updated count, and SnackBar.
6. Open the new Pet Profile and return to the updated list.
7. From a Home pet preview, select a pet and confirm the correct profile opens.
8. Navigate between the main tabs and return to My Pets; confirm the added pet remains in the in-memory collection.

## Expected behavior

- The app starts on Welcome.
- At least five sample pets appear in My Pets.
- Invalid Add Pet values are rejected.
- A valid form returns a Pet; the list count increases by one and a SnackBar appears.
- Home and My Pets item selections pass a valid Pet object to Pet Profile.
- Back navigation returns to the previous screen.
- Data remains only for the current app process; a full restart restores the five starter objects.