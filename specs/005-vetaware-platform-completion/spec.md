# VetAware platform completion specification

Authenticated owners keep managing pets at `users/{uid}/pets/{petId}` and gain persistent pet health history, care reminders, guided triage, provider discovery and visit requests. A veterinarian gains tools only when a trusted administrator has linked an approved provider record to that Firebase UID. The existing Material theme, authentication and five-tab shell remain in place.

Every Firestore operation derives owner identity from Firebase Auth. Directory reads expose only verified active profiles. Provider approval remains an out-of-band administrator operation. Booking couples a slot reservation and appointment write in a transaction. Triage reports urgency guidance, never a diagnosis or treatment.

No provider, slot, rating, appointment, clinic contact or payment detail may be fabricated. When real provider data is absent, the UI explains that directory/availability is not yet populated.
