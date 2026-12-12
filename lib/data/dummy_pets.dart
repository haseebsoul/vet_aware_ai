import '../models/pet.dart';

// Five sample pet entities. Data stays in memory for Assignment 3.
// Later (Assignment 4) we replace this with real saved data.
final List<Pet> dummyPets = [
  Pet(
    name: 'Bella',
    breed: 'Labrador',
    age: 3,
    imagePath: 'assets/images/bella_dog.jpg',
    isVaccinated: true,
  ),
  Pet(
    name: 'Luna',
    breed: 'Persian Cat',
    age: 2,
    imagePath: 'assets/images/luna_cat.jpg',
    isVaccinated: true,
  ),
  Pet(
    name: 'Max',
    breed: 'German Shepherd',
    age: 5,
    imagePath: 'assets/images/max_dog.jpg',
    isVaccinated: false,
  ),
  Pet(
    name: 'Coco',
    breed: 'Parrot',
    age: 1,
    imagePath: 'assets/images/coco_parrot.jpg',
    isVaccinated: false,
  ),
  Pet(
    name: 'Rocky',
    breed: 'Bulldog',
    age: 4,
    imagePath: 'assets/images/max_dog.jpg',
    isVaccinated: true,
  ),
];

// One mutable in-memory collection shared during this app run.
// It starts with the five sample pets and is reset when the process restarts.
final List<Pet> petCollection = List<Pet>.from(dummyPets);
