# MindPulse mobile (Flutter)

Patient app, Android first. Talks only to the MindPulse REST API through the
typed client generated from `packages/api-contract/openapi.yaml`
(`packages/api-contract/dart`, regenerate with `npm run gen:dart`).

The `android/`, `ios/` and `web/` folders are committed, with the permissions the app needs already set
(microphone for the voice journal and Safe Box voice notes, photos/camera for the
Safe Box, and plain-HTTP API access in **debug builds only**).

```bash
cd apps/mobile
flutter pub get
flutter test
# Android emulator → host machine API:
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api/v1
# Physical phone on the same Wi-Fi:
flutter run --dart-define=API_BASE_URL=http://<your-PC-LAN-IP>:4000/api/v1
```

The API listens on all interfaces, so a phone on the same network can reach it. Plain HTTP is allowed
for debug builds only (`android/app/src/debug/AndroidManifest.xml`); release builds need HTTPS.

**Safe Box on the phone:** items are sealed with AES-256-GCM in the app's private folder; the key is
generated on the device and kept in the Android Keystore / iOS Keychain. Only each item's title and kind
are sent to the server. **Voice journal:** the note is recorded as AAC in an M4A file and
uploaded as it is, so the patient can listen again on the phone or the web. It is never turned into text. Notes
recorded offline wait in the app's storage and upload later. Played notes are cached in `journal_cache` (up to
100 MB), which is cleared on sign-out. See [docs/voice-journal.md](../../docs/voice-journal.md).

Strings come from the same `en.json` / `bn.json` as the web portal — edit them in
`apps/web/src/i18n/` and run `npm run sync:i18n`.
