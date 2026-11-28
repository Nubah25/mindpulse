/// API base URL. Override at build time:
///   flutter run --dart-define=API_BASE_URL=http://192.168.0.10:4000/api/v1
/// Default targets the host machine from the Android emulator.
const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:4000/api/v1');

const disclaimerKey = 'disclaimer';
