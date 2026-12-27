# Alternative Solution Register
| Requirement | Blocker | Alternatives | Selected | Limitation |
|---|---|---|---|---|
| Binary assets in GitHub | Connector push is text-only; no credentialed git session in VM | Browser login push, zip delivery, Git LFS | Complete zip + local git tree with all binaries; text snapshot pushed | Remote branch missing binaries until owner credentialed push (git push from zip/clone) |
| AI provider | No API key; keys must not be in client | dart-define (rejected prod), Cloud Functions proxy | functions/ proxy skeleton, Secret Manager, consent gate, guided triage labelled separate | Live AI BLOCKED on Gemini key + functions deploy |
| Payments | No merchant account | Sandbox checkout | Sandbox, server-verify design documented | Live payments BLOCKED |
| Video calls | No provider/TURN credentials | WebRTC self-host, Daily/Agora | Call UI + Firestore signaling design; labelled unverified | Real media UNVERIFIED |
| iOS push | No APNs/device | FCM code + native sounds | Implemented code path | UNVERIFIED on iPhone |
| Doctor photos | No usage permission | Placeholder initials | Initials avatars | No photos for directory doctors |
| APK/AAB | No Android SDK in VM | CI build | Documented | Not built |
