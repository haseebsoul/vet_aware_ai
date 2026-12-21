/// Sample veterinarian profiles for browsing the Doctors section.
/// These are demo/sample profiles — not real people or verified credentials.
class Doctor {
  final String id;
  final String name;
  final String qualification;
  final String specialization;
  final int experienceYears;
  final double rating;
  final int reviews;
  final String clinic;
  final String fee;
  final String availability;
  final String imagePath;
  final String about;
  const Doctor({
    required this.id,
    required this.name,
    required this.qualification,
    required this.specialization,
    required this.experienceYears,
    required this.rating,
    required this.reviews,
    required this.clinic,
    required this.fee,
    required this.availability,
    required this.imagePath,
    required this.about,
  });
}

const List<Doctor> sampleDoctors = [
  Doctor(
    id: 'd1',
    name: 'Dr. Mahnoor Fatima',
    qualification: 'DVM, MPhil (Veterinary Medicine)',
    specialization: 'Small Animal Medicine',
    experienceYears: 9,
    rating: 4.9,
    reviews: 214,
    clinic: 'Paws & Care Clinic',
    fee: 'Rs 2,500 / visit',
    availability: 'Mon–Sat · 10 AM – 6 PM',
    imagePath: 'assets/images/doc1.jpg',
    about:
        'Focuses on preventive care, vaccination planning and long-term '
        'management of chronic conditions in dogs and cats.',
  ),
  Doctor(
    id: 'd2',
    name: 'Dr. Bilal Ahmed',
    qualification: 'DVM, MSc (Veterinary Surgery)',
    specialization: 'Surgery & Orthopaedics',
    experienceYears: 12,
    rating: 4.8,
    reviews: 186,
    clinic: 'City Animal Hospital',
    fee: 'Rs 3,500 / visit',
    availability: 'Mon–Fri · 9 AM – 5 PM',
    imagePath: 'assets/images/doc2.jpg',
    about:
        'Soft-tissue and orthopaedic surgery, fracture repair and '
        'post-operative rehabilitation planning.',
  ),
  Doctor(
    id: 'd3',
    name: 'Dr. Sara Malik',
    qualification: 'DVM, Certified Avian Practitioner',
    specialization: 'Birds & Exotic Pets',
    experienceYears: 7,
    rating: 4.9,
    reviews: 142,
    clinic: 'Feather & Fur Clinic',
    fee: 'Rs 2,000 / visit',
    availability: 'Tue–Sun · 11 AM – 7 PM',
    imagePath: 'assets/images/doc3.jpg',
    about:
        'Parrots, rabbits and small mammals — nutrition, housing and '
        'species-specific preventive care.',
  ),
  Doctor(
    id: 'd4',
    name: 'Dr. Usman Tariq',
    qualification: 'DVM, Diploma in Veterinary Dermatology',
    specialization: 'Skin, Coat & Allergies',
    experienceYears: 8,
    rating: 4.7,
    reviews: 118,
    clinic: 'Paws & Care Clinic',
    fee: 'Rs 2,200 / visit',
    availability: 'Mon–Sat · 12 PM – 8 PM',
    imagePath: 'assets/images/doc4.jpg',
    about:
        'Itchy skin, ear problems, coat health and allergy work-ups '
        'for dogs and cats.',
  ),
  Doctor(
    id: 'd6',
    name: 'Dr. Hamza Sheikh',
    qualification: 'DVM, MPhil (Animal Nutrition)',
    specialization: 'Nutrition & Weight Care',
    experienceYears: 6,
    rating: 4.8,
    reviews: 97,
    clinic: 'City Animal Hospital',
    fee: 'Rs 1,800 / visit',
    availability: 'Wed–Mon · 10 AM – 4 PM',
    imagePath: 'assets/images/doc6.jpg',
    about:
        'Diet plans, weight management and feeding guidance for '
        'puppies, kittens and senior pets.',
  ),
];
