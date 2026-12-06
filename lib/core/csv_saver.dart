// Menyimpan file CSV sesuai platform:
//  - HP (Android/iOS): simpan ke folder sementara, lalu buka share sheet.
//  - Browser (Flutter Web): unduh langsung lewat Blob (masuk folder Download).
// Flutter memilih berkas yang cocok otomatis; pemanggil cukup memakai [saveCsv].
export 'csv_saver_io.dart' if (dart.library.js_interop) 'csv_saver_web.dart';
