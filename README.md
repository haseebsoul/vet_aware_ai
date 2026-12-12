# VetAware AI

VetAware AI is a Flutter application for pet owners. This project currently implements the interactive in-memory application flow required for CSC303 Assignment 3.

## Assignment 3 features

- **Pet entity:** A Dart `Pet` model represents each pet.
- **In-memory data:** `dummyPets` provides five starter Pet objects. A shared app-session `petCollection` keeps added pets available while navigating between screens. Data resets when the app process restarts; Firebase and remote storage are not required for Assignment 3.
- **Pet list:** My Pets displays the entities with `ListView.builder` and the reusable `PetCard` widget.
- **Pet details:** Selecting a My Pets card or one of the Home pet previews sends the matching Pet object to the Pet Profile screen.
- **Add Pet form:** The form uses `Form`, `TextFormField`, and `TextEditingController`. It validates the pet name, breed, and age (0–30).
- **Return data:** Saving the form returns a new Pet with `Navigator.pop(context, pet)`. The list screen receives it and updates the list with `setState`.
- **Feedback:** A SnackBar confirms that a pet was added.
- **Navigation:** The app includes Welcome, Login, Sign Up, Home, My Pets, Check, Learn, Profile, Add Pet, and Pet Profile screens. The five main sections use a shared bottom navigation bar.
- **Bonus:** A Hero animation connects a pet's list image to its detail image.

> Assignment 3 data is kept in memory. Newly added pets are not retained after the app is restarted; persistent storage can be introduced in a later assignment.

## Run the application

Install Flutter, then run these commands from the project root:

```powershell
flutter pub get
flutter run
```

To run in Chrome:

```powershell
flutter run -d chrome
```

## Verify the project

```powershell
flutter analyze
flutter test
flutter build web --release
```

The GitHub Actions workflow in `.github/workflows/flutter-ci.yml` runs the analyzer, widget tests, and a release web build on pushes to `main`, `assignment-3-work`, and the Assignment 3 feature branch, plus pull requests targeting `main` or `assignment-3-work`. The widget tests cover the add/detail/back flow, form validation, Home preview routing, all five bottom tabs, and in-memory collection continuity.

## Suggested Assignment 3 demonstration

1. Launch the app and navigate to **My Pets**.
2. Show the five starter pets.
3. Open a pet and show its detail screen, then navigate back.
4. Open **Add Pet** and demonstrate the required-field and age validation.
5. Enter a valid pet and save it.
6. Show the updated list count, the new pet card, and the success SnackBar.
7. Open the newly added pet, show its details and Hero transition, then return to the updated list.
8. From Home, tap a pet preview and show that the matching Pet Profile opens.
