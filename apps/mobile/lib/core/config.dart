/// API base URL. Override at build time:
///   flutter run --dart-define=API_BASE_URL=http://192.168.0.10:4000/api/v1
/// Default targets the host machine from the Android emulator.
const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:4000/api/v1');

const disclaimerKey = 'disclaimer';

/// Shown in Settings so a bug report says which build it came from. CI sets both:
///   --dart-define=APP_VERSION=1.0.0 --dart-define=APP_COMMIT=<sha>
const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');
const appCommit = String.fromEnvironment('APP_COMMIT', defaultValue: 'dev');

/// Where the app looks for new versions. Empty: the download page next to the API (…/download/app.json).
/// Only for testing updates against a local copy: --dart-define=UPDATE_MANIFEST_URL=http://10.0.2.2:8099/app.json
const updateManifestUrl = String.fromEnvironment('UPDATE_MANIFEST_URL');
