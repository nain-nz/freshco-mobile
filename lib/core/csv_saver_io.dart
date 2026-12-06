import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// HP: tulis ke folder sementara lalu bagikan lewat share sheet.
/// BOM UTF-8 ditambahkan supaya tanda seperti "°C" terbaca benar di Excel.
Future<void> saveCsv({required String filename, required String content}) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$filename');
  await file.writeAsString(content.startsWith('\uFEFF') ? content : '\uFEFF$content');
  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path)], text: 'Riwayat sensor'),
  );
}
