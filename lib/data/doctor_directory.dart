/// Source-backed public directory of real veterinary professionals.
///
/// IMPORTANT: These are NOT VetAware members and have not claimed a
/// profile. Each entry was transcribed only from the public clinic /
/// hospital / professional page in [DirectoryDoctor.sourceUrl], checked
/// on 2026-12-21. Qualification and specialization are included only
/// where that source states them; nothing is inferred. No photos are
/// used — UI should render [DirectoryDoctor.initials] as a placeholder
/// avatar. Verify current affiliation directly with the clinic before
/// visiting; affiliations change. See docs/DOCTOR_DIRECTORY_SOURCES.md.
library;

const String kDirectoryDoctorStatus =
    'Public directory profile — not yet on VetAware';

class DirectoryDoctor {
  final String id;
  final String name;

  /// Exactly as stated by the source, or null if the source states none.
  final String? qualification;

  /// Role / specialization exactly as stated by the source, or null.
  final String? specialization;
  final String clinic;
  final String city;
  final String sourceUrl;

  /// ISO date (yyyy-MM-dd) the source was fetched and checked.
  final String dateChecked;
  final String status;

  const DirectoryDoctor({
    required this.id,
    required this.name,
    this.qualification,
    this.specialization,
    required this.clinic,
    required this.city,
    required this.sourceUrl,
    required this.dateChecked,
    this.status = kDirectoryDoctorStatus,
  });

  /// Placeholder-avatar initials (no photos of real people are bundled).
  String get initials {
    final parts = name
        .replaceFirst(RegExp(r'^Dr\.?\s+'), '')
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}

const List<DirectoryDoctor> doctorDirectory = [
  DirectoryDoctor(
    id: 'dir-01',
    name: 'Dr. Faisal Khan',
    qualification: 'M.Sc. (Hons) Veterinary Clinical Medicine & Surgery; Doctor of Veterinary Medicine, University of Agriculture Faisalabad',
    specialization: 'Small animal medicine and surgery (veterinary practitioner and surgeon)',
    clinic: 'Pets & Vets (F-7 branch)',
    city: 'Islamabad',
    sourceUrl:
        'https://petsandvetshospitalislamabad.com/pet-clinic-in-f-7-islamabad/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-02',
    name: 'Dr. Shalla Hayat',
    qualification: 'D.V.M',
    specialization: 'Veterinary Physician & Surgeon',
    clinic: 'Karachi Animal Hospital',
    city: 'Karachi',
    sourceUrl: 'https://www.facebook.com/permalink.php?story_fbid=pfbid02tLU6vnqnhXtrtjZZKbdDcRLXiSNKXBwf1jDLXAJxHaexwHTMymYeTgC4YoeDpQVKl&id=61593603197385',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-03',
    name: 'Dr. Zulfiqar Haider Otho',
    qualification: 'D.V.M',
    specialization: 'Veterinary Physician & Surgeon',
    clinic: 'Karachi Animal Hospital',
    city: 'Karachi',
    sourceUrl: 'https://www.facebook.com/permalink.php?story_fbid=pfbid02tLU6vnqnhXtrtjZZKbdDcRLXiSNKXBwf1jDLXAJxHaexwHTMymYeTgC4YoeDpQVKl&id=61593603197385',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-04',
    name: 'Dr. Hassan Ali Mandhro',
    qualification: 'D.V.M',
    specialization: 'Veterinary Physician & Surgeon',
    clinic: 'Karachi Animal Hospital',
    city: 'Karachi',
    sourceUrl: 'https://www.facebook.com/permalink.php?story_fbid=pfbid02tLU6vnqnhXtrtjZZKbdDcRLXiSNKXBwf1jDLXAJxHaexwHTMymYeTgC4YoeDpQVKl&id=61593603197385',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-05',
    name: 'Dr. Zaman Samoo',
    qualification: 'D.V.M',
    specialization: 'Veterinary Physician & Surgeon',
    clinic: 'Karachi Animal Hospital',
    city: 'Karachi',
    sourceUrl: 'https://www.facebook.com/permalink.php?story_fbid=pfbid02tLU6vnqnhXtrtjZZKbdDcRLXiSNKXBwf1jDLXAJxHaexwHTMymYeTgC4YoeDpQVKl&id=61593603197385',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-06',
    name: 'Dr. Farrukh Aslam Khan',
    qualification: 'DVM, MPhil Nutrition',
    specialization:
        'Surgeon (Orthopedic + Soft Tissue); Veterinary Surgeon and Physician',
    clinic: 'My Pet Hospital, Jinnah Avenue',
    city: 'Karachi',
    sourceUrl: 'https://www.vetline.pk/vets/farrukh-aslam-khan',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-07',
    name: 'Dr. Arham Manzoor',
    qualification: 'DVM, M.Phil (Pet Practice) UVAS; Registration: RVMP',
    specialization: 'Senior Veterinary Physician',
    clinic: 'PetXpress (DHA Phase 3)',
    city: 'Lahore',
    sourceUrl: 'https://petxpress.pk/vet-doctors/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-08',
    name: 'Dr. Umair Shahid',
    qualification: 'DVM; Registration: RVMP',
    specialization: 'Canine and Feline Physician and Surgeon',
    clinic: 'PetXpress (DHA Phase 3)',
    city: 'Lahore',
    sourceUrl: 'https://petxpress.pk/vet-doctors/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-09',
    name: 'Dr. Saima Younis Khan',
    qualification:
        'DVM (BZU Multan), M.Phil (Pathology) UVAS; Registration: PVMC',
    specialization: 'Small Animal Medicine and Surgery',
    clinic: 'PetXpress (DHA Phase 3)',
    city: 'Lahore',
    sourceUrl: 'https://petxpress.pk/vet-doctors/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-10',
    name: 'Dr. Noman Ahmad',
    qualification: 'DVM (UVAS); Registration: PVMC',
    specialization: 'Diagnostics, Emergency and Soft Tissue Surgery',
    clinic: 'PetXpress (DHA Phase 3)',
    city: 'Lahore',
    sourceUrl: 'https://petxpress.pk/vet-doctors/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-11',
    name: 'Dr. Hibba Ashfaq',
    qualification: 'DVM; Registration: PVMC',
    specialization: 'Small Animal Physician and Surgeon',
    clinic: 'PetXpress (DHA Phase 3)',
    city: 'Lahore',
    sourceUrl: 'https://petxpress.pk/vet-doctors/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-12',
    name: 'Dr. Muhammad Qaiser',
    qualification: 'DVM; Registration: PVMC',
    specialization: 'Small Animal Physician and Surgeon',
    clinic: 'PetXpress (Lake City)',
    city: 'Lahore',
    sourceUrl: 'https://petxpress.pk/vet-doctors/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-13',
    name: 'Dr. Nida Hassan',
    qualification: 'DVM; Registration: PVMC',
    specialization: 'Small Animal Veterinarian',
    clinic: 'PetXpress (Lake City)',
    city: 'Lahore',
    sourceUrl: 'https://petxpress.pk/vet-doctors/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-14',
    name: 'Dr. Tayyaba Nasir',
    qualification: 'DVM; Registration: RVMP',
    specialization: 'Feline, Canine and Avian Medicine',
    clinic: 'PetXpress (UVAS branch)',
    city: 'Lahore',
    sourceUrl: 'https://petxpress.pk/vet-doctors/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-15',
    name: 'Dr. Saleem Qaisar',
    qualification: 'Assistant Professor, UVAS; DVM (R.V.M.P), MSc (Hons)',
    specialization: 'Lead Veterinarian',
    clinic: 'Modern Pets Hospital',
    city: 'Lahore',
    sourceUrl: 'https://modernpetshospital.com/about/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-16',
    name: 'Dr. Noor Fatima',
    qualification: 'DVM (R.V.M.P), MPhil (Surgery), UVAS',
    specialization: 'Veterinary Surgeon',
    clinic: 'Modern Pets Hospital',
    city: 'Lahore',
    sourceUrl: 'https://modernpetshospital.com/about/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-17',
    name: 'Dr. Amir Majeed',
    qualification: 'DVM (Riphah University), MPhil (Pathology), UVAS',
    specialization: 'Veterinary Pathologist',
    clinic: 'Modern Pets Hospital',
    city: 'Lahore',
    sourceUrl: 'https://modernpetshospital.com/about/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-18',
    name: 'Dr. Maryam Afzal Khan',
    qualification: 'DVM (R.V.M.P)',
    specialization: 'Veterinarian',
    clinic: 'Modern Pets Hospital',
    city: 'Lahore',
    sourceUrl: 'https://modernpetshospital.com/about/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-19',
    name: 'Dr. Abid Hussain',
    qualification: 'DVM, MPhil Surgery (UVAS)',
    specialization: 'CEO / Founder',
    clinic: 'Abid Pets Hospital',
    city: 'Lahore',
    sourceUrl: 'https://www.abidpetshospital.pk/about-us/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-20',
    name: 'Dr. Lalarukh Khan',
    qualification: 'DVM',
    specialization: 'Veterinary Surgeon',
    clinic: 'Abid Pets Hospital',
    city: 'Lahore',
    sourceUrl: 'https://www.abidpetshospital.pk/about-us/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-21',
    name: 'Dr. Mehreen Zahra',
    qualification: 'DVM',
    specialization: 'Veterinary Surgeon',
    clinic: 'Abid Pets Hospital',
    city: 'Lahore',
    sourceUrl: 'https://www.abidpetshospital.pk/about-us/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-22',
    name: 'Dr. Iram Hina',
    qualification: 'DVM, MPhil, PhD (Pathology)',
    specialization: 'Director Research Department',
    clinic: 'General Veterinary Hospital',
    city: 'Lahore',
    sourceUrl: 'https://www.gvhospital.com/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-23',
    name: 'Dr. Ahmed Ali Qasim',
    qualification: 'DVM, MPhil (Pathology)',
    specialization: 'Managing Director & Senior Vet',
    clinic: 'General Veterinary Hospital',
    city: 'Lahore',
    sourceUrl: 'https://www.gvhospital.com/',
    dateChecked: '2026-12-21',
  ),
  DirectoryDoctor(
    id: 'dir-24',
    name: 'Dr. Zahid Afzal',
    qualification: 'DVM, RVMP',
    specialization: 'Senior Veterinary Surgeon',
    clinic: 'General Veterinary Hospital',
    city: 'Lahore',
    sourceUrl: 'https://www.gvhospital.com/',
    dateChecked: '2026-12-21',
  ),
];
