# MindPulse mobile (Flutter)

Patient app, Android first. Talks only to the MindPulse REST API through the
typed client generated from `packages/api-contract/openapi.yaml`
(`packages/api-contract/dart`, regenerate with `npm run gen:dart`).

```bash
cd apps/mobile
flutter create . --platforms=android,ios --project-name mindpulse   # once: adds android/ and ios/ folders
rm test/widget_test.dart                                              # flutter create adds a counter-app test; ours live in test/onboarding_test.dart
flutter pub get
flutter test
# Android emulator → host machine API:
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api/v1
# Physical phone on the same Wi-Fi:
flutter run --dart-define=API_BASE_URL=http://<your-PC-LAN-IP>:4000/api/v1
```

The API listens on all interfaces, so a phone on the same network can reach it. Android blocks plain HTTP by default; for local dev add
`android:usesCleartextTraffic="true"` to `android/app/src/main/AndroidManifest.xml`
(debug builds only).

Strings come from the same `en.json` / `bn.json` as the web portal — edit them in
`apps/web/src/i18n/` and run `npm run sync:i18n`.
