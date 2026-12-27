# Sound Inventory

Generated: **2026-12-21** · Git HEAD at generation: `0528a480ef83a0a9040adab922227ba3eec6049a`

Source of truth for events: `enum SoundEvent` in `lib/services/sound_service.dart`, cross-checked against the files in `assets/sounds/` and `git ls-files`.

## Summary

- **17 sound events**, 17 distinct asset paths, **17 files in `assets/sounds/`** — a 1:1 mapping with no orphan file and no event pointing at a missing file.
- Tracked in Git: **17/17** event assets (and all 17 files under `assets/sounds/` are tracked).
- `pubspec.yaml` bundles the whole directory (`- assets/sounds/`), so every file below ships in the app.
- All 17 WAVs decode as valid PCM WAV (Python `wave` module, this audit): 44,100 Hz, mono, 16-bit, non-silent (peak amplitude 27,851/32,767 in every file), durations 0.070–0.500 s.

## Playback testing — what is and is not verified

- `test/sound_service_test.dart` (13 tests, **run and passing in this audit on 2026-12-21**: `flutter test test/sound_service_test.dart` → `+13: All tests passed!`) covers **every** event for: distinct asset path, file exists, loads via `rootBundle`, length > 1,000 bytes, `RIFF` header.
- Actual dispatch through `SoundService.play`/`preview` is asserted (via the `debugPlayerOverride` test seam, **not** real `audioplayers` output) for 6 events: `aiResponse`, `doctorReply`, `error`, `message`, `success`, `tap`.
- `payment` is exercised only on a suppressed path (quiet hours → returns false, nothing dispatched). The remaining events are mapping/asset-tested only; their dispatch follows the same code path but is not individually asserted.
- **No real-device / real-speaker playback test exists in the repo** (no integration test drives `audioplayers` on Android/iOS/web). "Playback tested" below therefore means automated dispatch/asset testing as described, not heard-on-device verification.

## Inventory

| Event | Asset | Tracked in Git | Playback tested |
|---|---|---|---|
| `SoundEvent.tap` (Tap, category `ui`) | `assets/sounds/tap.wav` | Yes | Yes — asset/header test (all events) + dispatch asserted via `debugPlayerOverride` in `test/sound_service_test.dart`; no real-device playback |
| `SoundEvent.pop` (Pop, category `ui`) | `assets/sounds/pop.wav` | Yes | Partial — asset/header/mapping test only (all events); dispatch not individually asserted; no real-device playback |
| `SoundEvent.success` (Success, category `ui`) | `assets/sounds/success.wav` | Yes | Yes — asset/header test (all events) + dispatch asserted via `debugPlayerOverride` in `test/sound_service_test.dart`; no real-device playback |
| `SoundEvent.error` (Error, category `ui`) | `assets/sounds/error.wav` | Yes | Yes — asset/header test (all events) + dispatch asserted via `debugPlayerOverride` in `test/sound_service_test.dart`; no real-device playback |
| `SoundEvent.chime` (Chime, category `ui`) | `assets/sounds/chime.wav` | Yes | Partial — asset/header/mapping test only (all events); dispatch not individually asserted; no real-device playback |
| `SoundEvent.message` (Incoming message, category `messages`) | `assets/sounds/message.wav` | Yes | Yes — asset/header test (all events) + dispatch asserted via `debugPlayerOverride` in `test/sound_service_test.dart`; no real-device playback |
| `SoundEvent.doctorReply` (Doctor reply, category `messages`) | `assets/sounds/doctor_reply.wav` | Yes | Yes — asset/header test (all events) + dispatch asserted via `debugPlayerOverride` in `test/sound_service_test.dart`; no real-device playback |
| `SoundEvent.aiResponse` (AI response, category `ai`) | `assets/sounds/ai_response.wav` | Yes | Yes — asset/header test (all events) + dispatch asserted via `debugPlayerOverride` in `test/sound_service_test.dart`; no real-device playback |
| `SoundEvent.reportSent` (Report sent, category `reports`) | `assets/sounds/report_sent.wav` | Yes | Partial — asset/header/mapping test only (all events); dispatch not individually asserted; no real-device playback |
| `SoundEvent.reportReceived` (Report received, category `reports`) | `assets/sounds/report_received.wav` | Yes | Partial — asset/header/mapping test only (all events); dispatch not individually asserted; no real-device playback |
| `SoundEvent.appointment` (Appointment, category `appointments`) | `assets/sounds/appointment.wav` | Yes | Partial — asset/header/mapping test only (all events); dispatch not individually asserted; no real-device playback |
| `SoundEvent.appointmentRequest` (Appointment request, category `appointments`) | `assets/sounds/appointment_request.wav` | Yes | Partial — asset/header/mapping test only (all events); dispatch not individually asserted; no real-device playback |
| `SoundEvent.appointmentConfirmed` (Appointment confirmed, category `appointments`) | `assets/sounds/appointment_confirmed.wav` | Yes | Partial — asset/header/mapping test only (all events); dispatch not individually asserted; no real-device playback |
| `SoundEvent.productAdded` (Product added, category `orders`) | `assets/sounds/product_added.wav` | Yes | Partial — asset/header/mapping test only (all events); dispatch not individually asserted; no real-device playback |
| `SoundEvent.order` (Order placed, category `orders`) | `assets/sounds/order.wav` | Yes | Partial — asset/header/mapping test only (all events); dispatch not individually asserted; no real-device playback |
| `SoundEvent.payment` (Payment, category `orders`) | `assets/sounds/payment.wav` | Yes | Partial — asset/header test (all events) + quiet-hours suppression asserted; dispatch not asserted; no real-device playback |
| `SoundEvent.security` (Security alert, category `security`) | `assets/sounds/security.wav` | Yes | Partial — asset/header/mapping test only (all events); dispatch not individually asserted; no real-device playback |

## Asset details

| Asset | Size (bytes) | Duration (s) | Format | SHA-256 |
|---|---:|---:|---|---|
| `assets/sounds/tap.wav` | 6,218 | 0.070 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `ea37242ae3898283898327e66cb54e6a9111e4f059770b8bfef19fed34daa763` |
| `assets/sounds/pop.wav` | 8,864 | 0.100 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `7c6361b9a798df336d33847e7fb9fdb5c4af5ef94fdf3b88ee2df5d6bf8396c1` |
| `assets/sounds/success.wav` | 30,032 | 0.340 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `153dbc4c7f571b7015967ea0799c7dd5d337c5dfebe3fc008b224563135674af` |
| `assets/sounds/error.wav` | 30,032 | 0.340 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `650ede08f9e8cb00068f3ddda304645c36e9de05b6eeedcd3437ee73089c9aa6` |
| `assets/sounds/chime.wav` | 44,144 | 0.500 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `772b5735a6bd604c515c69716b80fbd593d9f89a37cd0f8d85e68d1e62833824` |
| `assets/sounds/message.wav` | 22,094 | 0.250 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `818992ffd458b528bfa8c6347d54418f4981d50114cff42f57d549fe5e540d59` |
| `assets/sounds/doctor_reply.wav` | 27,386 | 0.310 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `6f0791e3f3b7e7608a83aa2cc40a80c42be5b24756cf10ef94cc138a8124abee` |
| `assets/sounds/ai_response.wav` | 30,032 | 0.340 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `3f0f0b339715fe826663cd4de0b1b51ecf4b631567de99db2b9f75007cac131c` |
| `assets/sounds/report_sent.wav` | 24,740 | 0.280 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `8919a2e6fe99d7133bd5eb97c082c9c70177bc5d51157b5e9528ba22c3a02a01` |
| `assets/sounds/report_received.wav` | 30,032 | 0.340 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `d31e903de002fcb800290624605d8d452460adf002711320579d79d5851651d9` |
| `assets/sounds/appointment.wav` | 39,734 | 0.450 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `1d6919a8fe20dbe6e6960f8a2d3ad484bab241f896eefb68f2e388c09a77f4ce` |
| `assets/sounds/appointment_request.wav` | 30,032 | 0.340 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `08092fdb7fb6b797c8c446f64d1b5c6b99045830f879808da54f10fef3cdddcc` |
| `assets/sounds/appointment_confirmed.wav` | 38,852 | 0.440 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `12d47c74afddcc535ac3fae9d1d4db5afb78a3ed1df4477080ca099f76fff1be` |
| `assets/sounds/product_added.wav` | 17,684 | 0.200 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `b030d1a411574b9b91c6b0cdb82360c7d7fb3e64b38f385dac5a4c08f832c258` |
| `assets/sounds/order.wav` | 31,796 | 0.360 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `e9b06b70c41adb8747a23e936657bb09a3d1e1538471016063f5e024b47d7bab` |
| `assets/sounds/payment.wav` | 27,386 | 0.310 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `170fa7a4ffab22e4a8dae403c81fb406f2baec7562e60f65e4828060d2fe80b6` |
| `assets/sounds/security.wav` | 29,150 | 0.330 | 44,100 Hz, 1 ch, 16-bit PCM, peak 27,851 | `d68731b4addece693666a25b6b09e9a2175406e036a249b983f9dd5e92facd97` |

Orphan check: files in `assets/sounds/` not referenced by any `SoundEvent`: none. Events whose asset is missing on disk: none.
