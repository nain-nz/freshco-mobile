import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:dashboard/core/safe_notifier.dart';
import 'package:dashboard/data/models/reading.dart';
import 'package:dashboard/data/repositories/sensor_repository.dart';

class VisualViewModel extends ChangeNotifier with SafeNotifier {
  VisualViewModel({required this.sensorRepository}) {
    live = sensorRepository.live;
    _sub = sensorRepository.liveStream.listen((s) {
      live = s;
      notifyListeners();
    });
    unawaited(sensorRepository.connectRealtime());
  }

  final SensorRepository sensorRepository;

  LiveSnapshot live = LiveSnapshot.empty;

  /// false = heatmap, true = model 3D.
  bool show3d = false;

  StreamSubscription<LiveSnapshot>? _sub;

  void setShow3d(bool value) {
    show3d = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
