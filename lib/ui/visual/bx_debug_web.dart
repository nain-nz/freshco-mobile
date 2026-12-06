import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

import 'package:dashboard/ui/visual/box_viewer_html.dart';

bool _on = false;

void bxLog(String m) => debugPrint('[BX] $m');

// Mencari <model-viewer> sampai ke dalam shadow DOM Flutter (tanpa iframe).
const String _findJs = r'''
(function () {
  function w(r) {
    var all = r.querySelectorAll('*'), i, e, x;
    for (i = 0; i < all.length; i++) {
      e = all[i];
      if (e.tagName === 'MODEL-VIEWER') return e;
      if (e.shadowRoot) { x = w(e.shadowRoot); if (x) return x; }
    }
    return null;
  }
  return w(document);
})()
''';

/// Model_viewer_plus memasang HTML lewat innerHTML di shadow DOM Flutter, sehingga
/// <script> di dalamnya tidak pernah dijalankan browser. Di sini skripnya
/// dijalankan dari Dart, sekali, setelah <model-viewer> muncul.
void startBxDebug() {
  if (_on) return;
  _on = true;
  final handler = ((JSAny e) {
    final d = (e as JSObject).getProperty<JSAny?>('data'.toJS).dartify();
    if (d is String && d.startsWith('BXLOG ')) bxLog(d.substring(6));
  }).toJS;
  globalContext.callMethod<JSAny?>(
      'addEventListener'.toJS, 'message'.toJS, handler);
  bxLog('debug aktif');
  var tries = 0;
  Timer.periodic(const Duration(milliseconds: 400), (t) {
    tries++;
    if (_install() || tries > 40) t.cancel();
  });
}

bool _install() {
  try {
    final mv = globalContext.callMethod<JSObject?>('eval'.toJS, _findJs.toJS);
    if (mv == null) return false;
    final done = mv
        .callMethod<JSAny?>('hasAttribute'.toJS, 'disable-tap'.toJS)
        .dartify();
    if (done == true) return true;
    bxLog('<model-viewer> ketemu, skrip dipasang dari Dart');
    globalContext.setProperty('__bxMv'.toJS, mv);
    globalContext.callMethod<JSAny?>('eval'.toJS, kBoxViewerScript.toJS);
    return true;
  } catch (e) {
    bxLog('pasang skrip gagal: $e');
    return true;
  }
}
