import 'dart:js_interop';
import 'dart:js_interop_unsafe';

// Membuat Blob CSV lalu memicu unduhan lewat <a download>. BOM UTF-8 ditambahkan
// supaya tanda seperti "°C" terbaca benar saat file dibuka di Excel.
const String _defineJs = r'''
window.__saveCsv = function (name, text) {
  var blob = new Blob(['\uFEFF', text], { type: 'text/csv;charset=utf-8' });
  var url = URL.createObjectURL(blob);
  var a = document.createElement('a');
  a.href = url;
  a.download = name;
  a.style.display = 'none';
  document.body.appendChild(a);
  a.click();
  setTimeout(function () {
    document.body.removeChild(a);
    URL.revokeObjectURL(url);
  }, 1000);
};
''';

/// Browser: unduh file CSV ke folder Download.
Future<void> saveCsv({required String filename, required String content}) async {
  final text = content.startsWith('\uFEFF') ? content.substring(1) : content;
  globalContext.callMethod<JSAny?>('eval'.toJS, _defineJs.toJS);
  globalContext.callMethod<JSAny?>('__saveCsv'.toJS, filename.toJS, text.toJS);
}
