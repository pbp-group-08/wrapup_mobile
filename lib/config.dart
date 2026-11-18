/// Alamat situs web WrapUp (Django) yang menyediakan endpoint DRF.
///
/// Default ke PWS. Untuk server lokal, jalankan misalnya:
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000   (emulator Android)
///   flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000  (Chrome / iOS simulator)
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://deandra-sulthan-wrapup.pws.cs.ui.ac.id',
);

/// Gabungkan base URL dengan path endpoint, contoh: apiUrl('/groupbuy/api/campaigns/').
String apiUrl(String path) => '$apiBaseUrl$path';
