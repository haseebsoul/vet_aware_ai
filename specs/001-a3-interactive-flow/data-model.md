# Data Model: VetAware AI Assignment 3

## Pet

Existing entity at lib/models/pet.dart.

| Field | Type | Requirement | Purpose |
|---|---|---|---|
| name | String | required | Display name |
| breed | String | required | Species/breed description |
| age | int | required | Age in years; form accepts 0–30 |
| imagePath | String | required | Local asset displayed in PetCard and Pet Profile |
| isVaccinated | bool | required | Vaccination status badge |
| notes | String | optional, defaults to empty | Owner notes shown on Pet Profile |

The current constructor is immutable and should remain unchanged for Assignment 3.

## In-memory collection

The collection is initialized from the five existing sample objects in lib/data/dummy_pets.dart. It remains in process memory only; it is not serialized and is reset when the application process restarts.

- MyPetsScreen reads the shared List.
- Add Pet creates a new Pet.
- MyPetsScreen appends the returned Pet to the List inside setState.
- Home preview navigation finds the matching Pet in the same List.
- Widget tests restore the collection to the five starter objects before each test to avoid cross-test state leakage.

No database schema, network contract, or migration is required.