import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:path_provider/path_provider.dart';

import 'package:dashboard/app.dart';
import 'package:dashboard/core/app_prefs.dart';
import 'package:dashboard/core/router.dart';

final Stopwatch _sw = Stopwatch()..start();
File? _logFile;

/// Catat ke console dan ke file boot_log.txt.
Future<void> _log(String msg) async {
  final line =
      '[${DateTime.now().toIso8601String()}] +${_sw.elapsedMilliseconds}ms $msg\n';
  debugPrint(line);
  try {
    _logFile ??= await _resolveLogFile();
    await _logFile!.writeAsString(line, mode: FileMode.append, flush: true);
  } catch (_) {}
}

Future<File> _resolveLogFile() async {
  final dir = await getExternalStorageDirectory() ??
      await getApplicationDocumentsDirectory();
  return File('${dir.path}/boot_log.txt');
}

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: binding);
  await _log('main start');

  FlutterError.onError = (details) {
    _log('FlutterError: ${details.exceptionAsString()}\n${details.stack}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    _log('Uncaught: $error\n$stack');
    return true;
  };

  try {
    await AppPrefs.instance.load();
    await _log('prefs done');

    await initRouter().timeout(const Duration(seconds: 15));
    await _log('router done');

    runApp(const SmartFoodApp());
    await _log('runApp called');
  } catch (e, s) {
    await _log('INIT ERROR: $e\n$s');
    runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: SelectableText('Error saat start:\n\n$e\n\n$s'),
        ),
      ),
    ));
    FlutterNativeSplash.remove();
  }
}