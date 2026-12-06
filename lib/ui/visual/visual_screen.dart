import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/core/theme.dart';
import 'package:dashboard/data/models/reading.dart';
import 'package:dashboard/ui/visual/visual_view_model.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:dashboard/ui/visual/box_viewer_html.dart';
import 'package:dashboard/ui/visual/bx_debug.dart';

const int _cellAtas = 2;
const int _cellKiri = 4;
const int _cellKanan = 6;
const int _cellBawah = 8;

/// Rentang legenda (derajat C); sama dengan ujung palet AppTheme.heat.
const double _legendMin = 0;
const double _legendMax = 32;

/// Warna Peltier saat menyala.
const Color _peltierColor = Color(0xFF0284C7);

/// Titik tengah sel (1..9) pada kotak satuan 0..1 (x ke kanan, y ke bawah).
Offset _cellCenter(int cell) {
  final i = cell - 1;
  return Offset((i % 3 + 0.5) / 3, (i ~/ 3 + 0.5) / 3);
}

double _idw(Offset p, List<(Offset, double)> samples) {
  var weighted = 0.0;
  var weights = 0.0;
  for (final (pos, v) in samples) {
    final d2 = (p - pos).distanceSquared;
    if (d2 < 1e-9) return v;
    final w = 1.0 / d2;
    weighted += w * v;
    weights += w;
  }
  return weighted / weights;
}

/// Suhu empat sensor (bisa null kalau belum ada data), bisa dianimasikan.
@immutable
class _Temps {
  const _Temps({this.atas, this.kiri, this.kanan, this.bawah});

  factory _Temps.of(LiveSnapshot l) => _Temps(
        atas: l.suhuAtas,
        kiri: l.suhuKiri,
        kanan: l.suhuKanan,
        bawah: l.suhuBawah,
      );

  final double? atas;
  final double? kiri;
  final double? kanan;
  final double? bawah;

  bool get isEmpty => atas == null && kiri == null && kanan == null && bawah == null;

  /// Pasangan (posisi di grid, nilai terukur) untuk sensor yang punya data.
  List<(Offset, double)> get samples => <(Offset, double)>[
        if (atas != null) (_cellCenter(_cellAtas), atas!),
        if (kiri != null) (_cellCenter(_cellKiri), kiri!),
        if (kanan != null) (_cellCenter(_cellKanan), kanan!),
        if (bawah != null) (_cellCenter(_cellBawah), bawah!),
      ];

  /// (nama, posisi di kotak satuan, nilai terukur) sensor yang punya data.
  List<(String, Offset, double)> get sensors => <(String, Offset, double)>[
        if (atas != null) ('Atas', _cellCenter(_cellAtas), atas!),
        if (kiri != null) ('Kiri', _cellCenter(_cellKiri), kiri!),
        if (kanan != null) ('Kanan', _cellCenter(_cellKanan), kanan!),
        if (bawah != null) ('Bawah', _cellCenter(_cellBawah), bawah!),
      ];

  /// (label, nilai) sensor yang punya data.
  List<(String, double)> get named => <(String, double)>[
        if (atas != null) ('Atas', atas!),
        if (kiri != null) ('Kiri', kiri!),
        if (kanan != null) ('Kanan', kanan!),
        if (bawah != null) ('Bawah', bawah!),
      ];

  static double? _lerpNullable(double? a, double? b, double t) =>
      (a == null || b == null) ? b : a + (b - a) * t;

  static _Temps lerp(_Temps a, _Temps b, double t) => _Temps(
        atas: _lerpNullable(a.atas, b.atas, t),
        kiri: _lerpNullable(a.kiri, b.kiri, t),
        kanan: _lerpNullable(a.kanan, b.kanan, t),
        bawah: _lerpNullable(a.bawah, b.bawah, t),
      );

  @override
  bool operator ==(Object other) =>
      other is _Temps &&
      other.atas == atas &&
      other.kiri == kiri &&
      other.kanan == kanan &&
      other.bawah == bawah;

  @override
  int get hashCode => Object.hash(atas, kiri, kanan, bawah);
}

class _TempsTween extends Tween<_Temps> {
  _TempsTween({super.begin, super.end});

  @override
  _Temps lerp(double t) => _Temps.lerp(begin!, end!, t);
}

// Halaman
class VisualScreen extends StatelessWidget {
  const VisualScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<VisualViewModel>();
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: NotificationListener<ScrollNotification>(
          // DEBUG sementara: cetak posisi gulir Flutter ke terminal.
          onNotification: (n) {
            if (n is ScrollUpdateNotification && vm.show3d) {
              bxLog('Flutter ListView scroll: pixels=${n.metrics.pixels.toStringAsFixed(1)} delta=${n.scrollDelta?.toStringAsFixed(1)} dragDetails=${n.dragDetails != null}');
            }
            return false;
          },
          child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Text('Visual suhu',
                style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            _VisualTabs(
              is3d: vm.show3d,
              onChanged: vm.setShow3d,
            ),
            const SizedBox(height: 16),
            if (vm.show3d) const _Box3D() else _Heatmap(live: vm.live),
          ],
        ),
        ),
      ),
    );
  }
}

/// Tab Heatmap | Model 3D, gayanya sama dengan tab Profil | Edit | Password.
class _VisualTabs extends StatelessWidget {
  const _VisualTabs({required this.is3d, required this.onChanged});

  final bool is3d;
  final ValueChanged<bool> onChanged;

  static const List<(String, String)> _items = <(String, String)>[
    ('Heatmap', 'thermometer'),
    ('Model 3D', 'box'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final index = is3d ? 1 : 0;

    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _items.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == index,
                label: _items[i].$1,
                child: InkWell(
                  onTap: () => onChanged(i == 1),
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: i == index ? scheme.primary : Colors.transparent,
                          width: 3,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgIcon(
                          _items[i].$2,
                          size: 18,
                          color: i == index ? scheme.primary : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          _items[i].$1,
                          style: text.labelLarge?.copyWith(
                            fontWeight: i == index ? FontWeight.w700 : FontWeight.w600,
                            color: i == index ? scheme.primary : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// Heatmap
class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.live});

  final LiveSnapshot live;

  @override
  Widget build(BuildContext context) {
    final temps = _Temps.of(live);

    if (temps.isEmpty) {
      return const AppCard(
        child: EmptyState(
          icon: Icons.thermostat_rounded,
          message: 'Menunggu data sensor suhu...',
        ),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final avg = temps.named.map((e) => e.$2).reduce((a, b) => a + b) /
        temps.named.length;

    return Column(
      children: [
        TweenAnimationBuilder<_Temps>(
          tween: _TempsTween(end: temps),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, animated, _) =>
              _TempMap(temps: animated, peltierOn: live.cooling?.peltier),
        ),
        const SizedBox(height: 8),
        Text(
          'Ketuk peta untuk melihat suhu di titik itu',
          style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        _StatRow(temps: temps),
        const SizedBox(height: 12),
        _HeatLegend(avg: avg),
      ],
    );
  }
}

/// Peta suhu: medan warna halus (interpolasi) tanpa garis grid. Ketuk / geser
/// di peta untuk melihat suhu di titik itu; dekat sensor akan menempel ke
/// sensor dan menampilkan nilai terukurnya.
class _TempMap extends StatefulWidget {
  const _TempMap({required this.temps, required this.peltierOn});

  final _Temps temps;
  final bool? peltierOn; // null = belum ada data

  @override
  State<_TempMap> createState() => _TempMapState();
}

class _TempMapState extends State<_TempMap> {
  /// Medan digambar sedikit lebih besar dari area tampil lalu dipotong, supaya
  /// tepi hasil blur tidak memudar.
  static const double _bleed = 24;

  /// Jarak (kotak satuan) di bawah ini dianggap mengetuk sensor.
  static const double _snap = 0.09;

  Offset? _pick; // titik terpilih pada kotak satuan 0..1

  void _select(Offset local, Size size) {
    var u = Offset(
      (local.dx / size.width).clamp(0.0, 1.0).toDouble(),
      (local.dy / size.height).clamp(0.0, 1.0).toDouble(),
    );
    final s = _nearestSensor(u);
    if (s != null) u = s.$2;
    setState(() => _pick = u);
  }

  (String, Offset, double)? _nearestSensor(Offset u) {
    (String, Offset, double)? best;
    var bestD = _snap;
    for (final s in widget.temps.sensors) {
      final d = (s.$2 - u).distance;
      if (d < bestD) {
        bestD = d;
        best = s;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final temps = widget.temps;
    final sensors = temps.sensors;
    final scheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (context, c) {
            final size = Size(c.maxWidth, c.maxHeight);
            final pick = _pick;
            final pickSensor = pick == null ? null : _nearestSensor(pick);
            final pickValue = pick == null
                ? null
                : (pickSensor?.$3 ?? _idw(pick, temps.samples));

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _select(d.localPosition, size),
              onPanUpdate: (d) => _select(d.localPosition, size),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: -_bleed,
                    top: -_bleed,
                    right: -_bleed,
                    bottom: -_bleed,
                    child: ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(sigmaX: 9, sigmaY: 9),
                      child: CustomPaint(
                        painter: _HeatFieldPainter(temps: temps, bleed: _bleed),
                      ),
                    ),
                  ),
                  // titik sensor
                  for (final s in sensors)
                    Positioned(
                      left: s.$2.dx * size.width - 7,
                      top: s.$2.dy * size.height - 7,
                      child: IgnorePointer(
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(color: AppTheme.heat(s.$3), width: 3),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: Colors.white.withValues(alpha: 0.35),
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  // status Peltier
                  Positioned(
                    left: 12,
                    top: 12,
                    child: IgnorePointer(
                      child: _PeltierChip(on: widget.peltierOn),
                    ),
                  ),
                  // titik terpilih + info
                  if (pick != null && pickValue != null) ...[
                    Positioned(
                      left: pick.dx * size.width - 11,
                      top: pick.dy * size.height - 11,
                      child: IgnorePointer(
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppTheme.heat(pickValue),
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const <BoxShadow>[
                              BoxShadow(color: Colors.black26, blurRadius: 8),
                            ],
                          ),
                        ),
                      ),
                    ),
                    _pickTip(
                      size: size,
                      pick: pick,
                      scheme: scheme,
                      label: pickSensor?.$1 ?? 'Titik ini · perkiraan',
                      value: pickValue,
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _pickTip({
    required Size size,
    required Offset pick,
    required ColorScheme scheme,
    required String label,
    required double value,
  }) {
    const w = 132.0;
    final px = pick.dx * size.width;
    final py = pick.dy * size.height;
    final left = (px - w / 2).clamp(8.0, size.width - w - 8).toDouble();
    final below = pick.dy < 0.62;
    final text = Theme.of(context).textTheme;

    final tip = IgnorePointer(
      child: Container(
        width: w,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const <BoxShadow>[
            BoxShadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 3)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '${value.toStringAsFixed(1)}°C',
              style: text.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                fontFeatures: const <ui.FontFeature>[ui.FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );

    return below
        ? Positioned(left: left, top: py + 18, child: tip)
        : Positioned(left: left, bottom: size.height - py + 18, child: tip);
  }
}

/// Menggambar medan suhu: tiap petak kecil diwarnai dari nilai IDW di titik
/// tengahnya, lalu dihaluskan oleh blur sehingga tampak seperti kamera termal.
class _HeatFieldPainter extends CustomPainter {
  _HeatFieldPainter({required this.temps, required this.bleed});

  final _Temps temps;
  final double bleed;

  static const int _n = 40;

  @override
  void paint(Canvas canvas, Size size) {
    final samples = temps.samples;
    if (samples.isEmpty) return;

    final cw = size.width / _n;
    final ch = size.height / _n;
    final innerW = size.width - 2 * bleed;
    final innerH = size.height - 2 * bleed;
    final paint = Paint()..isAntiAlias = false;

    for (var y = 0; y < _n; y++) {
      for (var x = 0; x < _n; x++) {
        // posisi petak -> koordinat kotak satuan area tampil (boleh di luar 0..1)
        final p = Offset(
          ((x + 0.5) * cw - bleed) / innerW,
          ((y + 0.5) * ch - bleed) / innerH,
        );
        paint.color = AppTheme.heat(_idw(p, samples));
        // +0.7 px: tumpang tindih tipis agar tidak ada celah antar petak
        canvas.drawRect(Rect.fromLTWH(x * cw, y * ch, cw + 0.7, ch + 0.7), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HeatFieldPainter old) =>
      old.temps != temps || old.bleed != bleed;
}

/// Chip status Peltier di pojok peta.
class _PeltierChip extends StatelessWidget {
  const _PeltierChip({required this.on});

  final bool? on; // null = belum ada data

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final isOn = on == true;
    final color = isOn ? _peltierColor : scheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(999),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgIcon('snowflake', size: 16, color: color),
          const SizedBox(width: 7),
          Text(
            'Peltier',
            style: text.labelMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 7),
          StatusPill(
            label: on == null ? '--' : (isOn ? 'ON' : 'OFF'),
            color: color,
            showDot: false,
          ),
        ],
      ),
    );
  }
}

/// Tiga kartu ringkasan: terdingin, rata-rata, selisih.
class _StatRow extends StatelessWidget {
  const _StatRow({required this.temps});

  final _Temps temps;

  @override
  Widget build(BuildContext context) {
    if (temps.isEmpty) return const SizedBox.shrink();
    final named = temps.named;
    final values = named.map((e) => e.$2).toList();
    final minE = named.reduce((a, b) => a.$2 <= b.$2 ? a : b);
    final maxV = values.reduce((a, b) => a > b ? a : b);
    final avg = values.reduce((a, b) => a + b) / values.length;

    return Row(
      children: [
        Expanded(
          child: _StatTile(
            label: 'Terdingin',
            value: minE.$2,
            sub: minE.$1,
            dot: AppTheme.heat(minE.$2),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            label: 'Rata-rata',
            value: avg,
            sub: '${values.length} sensor',
            dot: AppTheme.heat(avg),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            label: 'Selisih',
            value: maxV - minE.$2,
            sub: 'maks - min',
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.sub,
    this.dot,
  });

  final String label;
  final double value;
  final String sub;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (dot != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${value.toStringAsFixed(1)}°',
            style: text.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: const <ui.FontFeature>[ui.FontFeature.tabularFigures()],
            ),
          ),
          Text(
            sub,
            style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Legenda skala warna + penanda posisi suhu rata-rata saat ini.
class _HeatLegend extends StatelessWidget {
  const _HeatLegend({required this.avg});

  final double avg;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    const span = _legendMax - _legendMin;
    final frac = ((avg - _legendMin) / span).clamp(0.0, 1.0).toDouble();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Skala suhu',
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              Text(
                'Rata-rata ${avg.toStringAsFixed(1)}°',
                style: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, c) => SizedBox(
              height: 22,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 6,
                    height: 10,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          colors: <Color>[
                            for (final s in AppTheme.heatStops) s.$2,
                          ],
                          stops: <double>[
                            for (final s in AppTheme.heatStops)
                              (s.$1 - _legendMin) / span,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: frac * c.maxWidth - 9,
                    top: 2,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: scheme.onSurface, width: 3),
                        boxShadow: const <BoxShadow>[
                          BoxShadow(color: Colors.black26, blurRadius: 4),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final t in const <int>[0, 8, 16, 24, 32])
                Text('$t°',
                    style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
            ],
          ),
        ],
      ),
    );
  }
}

// Model 3D (assets/models/box.glb)
class _Box3D extends StatefulWidget {
  // Sengaja tanpa data live dan const: widget ini tidak ikut dibangun ulang tiap
  // data sensor masuk, supaya iframe model-viewer tidak dimuat ulang.
  const _Box3D();

  @override
  State<_Box3D> createState() => _Box3DState();
}

class _Box3DState extends State<_Box3D> {
  static const String _asset = 'assets/models/box.glb';
  late final Future<bool> _hasModel = _check();

  @override
  void initState() {
    super.initState();
    startBxDebug();
  }

  Future<bool> _check() async {
    try {
      await rootBundle.load(_asset);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(8),
      child: SizedBox(
        height: 420,
        child: FutureBuilder<bool>(
          future: _hasModel,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.data != true) {
              return const EmptyState(
                icon: Icons.view_in_ar_outlined,
                message:
                    'Model 3D belum tersedia.\nLetakkan file box.glb di assets/models/ '
                    'dan daftarkan di pubspec.yaml.',
              );
            }
            // Ketuk komponen pada model untuk melihat namanya (lihat box_viewer_html.dart).
            return ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ModelViewer(
                key: const ValueKey('box3d-viewer'),
                src: kIsWeb ? 'assets/$_asset' : _asset,
                alt: 'Model 3D box penyimpanan makanan',
                autoRotate: false,
                cameraControls: true,
                cameraOrbit: '35deg 50deg auto',
                backgroundColor: Colors.transparent,
                innerModelViewerHtml: kBoxViewerHtml,
              ),
            );
          },
        ),
      ),
    );
  }
}

