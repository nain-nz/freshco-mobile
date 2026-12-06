import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:dashboard/core/theme.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';

class LinePoint {
  const LinePoint(this.time, this.value);

  final DateTime time;
  final double value;
}

class LineSeries {
  const LineSeries({required this.name, required this.color, required this.points});

  final String name;
  final Color color;

  /// Terurut menurut waktu.
  final List<LinePoint> points;
}

/// Grafik garis satu atau beberapa seri pada satu sumbu. Sumbu X = waktu nyata dari
/// [from] sampai [to] (bukan urutan titik), jadi rentang yang belum ada datanya
/// terlihat kosong. Sensor hanya mengirim saat nilainya berubah, jadi garis dibuat
/// bertangga: nilai bertahan sampai ada pembacaan baru.
///
/// Desain: semua garis 2px sama tebal, sumbu Y berangka bulat, satu seri diberi
/// area tipis, titik di ujung kanan, dan nilai saat disentuh tampil di pita atas
/// grafik (bukan menutupi garis). [threshold] menggambar garis batas (mis. alert gas).
class MultiLineChart extends StatefulWidget {
  const MultiLineChart({
    super.key,
    required this.series,
    required this.from,
    required this.to,
    this.unit = '',
    this.decimals = 1,
    this.height = 260,
    this.threshold,
    this.thresholdLabel,
    this.zoomed = false,
    this.onZoom,
    this.onResetZoom,
  });

  final List<LineSeries> series;
  final DateTime from;
  final DateTime to;
  final String unit;
  final int decimals;
  final double height;
  final double? threshold;
  final String? thresholdLabel;

  /// Sedang di-zoom: geser satu jari menggeser jendela waktu (bukan menunjuk nilai).
  final bool zoomed;

  /// Dipanggil dengan jendela waktu baru saat dicubit (dua jari) atau digeser.
  final void Function(DateTime from, DateTime to)? onZoom;

  /// Kembali ke rentang penuh (tombol Reset atau ketuk dua kali).
  final VoidCallback? onResetZoom;

  @override
  State<MultiLineChart> createState() => _MultiLineChartState();
}

class _MultiLineChartState extends State<MultiLineChart> {
  DateTime? _selected;

  // cubit dua jari
  final Map<int, Offset> _pointers = <int, Offset>{};
  double _width = 0;
  double _pinchD0 = 1;
  double _pinchSpanMs = 1;
  double _pinchFocalMs = 0;

  double get _plotW => _width - _MultiPainter.left - _MultiPainter.right;

  @override
  void didUpdateWidget(covariant MultiLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    final sel = _selected;
    if (sel != null && (sel.isBefore(widget.from) || sel.isAfter(widget.to))) {
      _selected = null; // penanda di luar jendela baru
    }
  }

  double _fracOf(double dx) {
    if (_plotW <= 0) return 0;
    return ((dx - _MultiPainter.left) / _plotW).clamp(0.0, 1.0).toDouble();
  }

  void _select(double dx) {
    if (_plotW <= 0) return;
    final spanMs = widget.to.difference(widget.from).inMilliseconds;
    final ms = (spanMs * _fracOf(dx)).round();
    setState(() => _selected = widget.from.add(Duration(milliseconds: ms)));
  }

  void _startPinch() {
    final pts = _pointers.values.toList();
    _pinchD0 = math.max(24.0, (pts[0].dx - pts[1].dx).abs());
    _pinchSpanMs =
        math.max(1, widget.to.difference(widget.from).inMilliseconds).toDouble();
    final frac = _fracOf((pts[0].dx + pts[1].dx) / 2);
    _pinchFocalMs = widget.from.millisecondsSinceEpoch.toDouble() + _pinchSpanMs * frac;
  }

  void _updatePinch() {
    final cb = widget.onZoom;
    if (cb == null) return;
    final pts = _pointers.values.toList();
    final d = math.max(24.0, (pts[0].dx - pts[1].dx).abs());
    final newSpan = _pinchSpanMs / (d / _pinchD0);
    final frac = _fracOf((pts[0].dx + pts[1].dx) / 2);
    final f = _pinchFocalMs - newSpan * frac;
    cb(
      DateTime.fromMillisecondsSinceEpoch(f.round()),
      DateTime.fromMillisecondsSinceEpoch((f + newSpan).round()),
    );
  }

  void _pan(double dx) {
    final cb = widget.onZoom;
    if (cb == null || _plotW <= 0) return;
    final spanMs = widget.to.difference(widget.from).inMilliseconds;
    final shift = Duration(milliseconds: (-dx / _plotW * spanMs).round());
    cb(widget.from.add(shift), widget.to.add(shift));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final multi = widget.series.length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (multi)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 16,
              runSpacing: 6,
              children: [
                for (final s in widget.series)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 12,
                        height: 3,
                        decoration: BoxDecoration(
                          color: s.color,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        s.name,
                        style: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        SizedBox(
          height: widget.height,
          child: LayoutBuilder(
            builder: (context, c) {
              _width = c.maxWidth;
              return Stack(
                fit: StackFit.expand,
                children: [
                  Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) {
                      _pointers[e.pointer] = e.localPosition;
                      if (_pointers.length == 2) _startPinch();
                    },
                    onPointerMove: (e) {
                      if (!_pointers.containsKey(e.pointer)) return;
                      _pointers[e.pointer] = e.localPosition;
                      if (_pointers.length == 2) _updatePinch();
                    },
                    onPointerUp: (e) => _pointers.remove(e.pointer),
                    onPointerCancel: (e) => _pointers.remove(e.pointer),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (d) {
                        if (_pointers.length < 2) _select(d.localPosition.dx);
                      },
                      onDoubleTap: widget.onResetZoom,
                      onHorizontalDragUpdate: (d) {
                        if (_pointers.length >= 2) return; // sedang mencubit
                        if (widget.zoomed) {
                          _pan(d.delta.dx);
                        } else {
                          _select(d.localPosition.dx);
                        }
                      },
                      child: CustomPaint(
                        size: Size(c.maxWidth, widget.height),
                        painter: _MultiPainter(
                          series: widget.series,
                          from: widget.from,
                          to: widget.to,
                          selected: _selected,
                          decimals: widget.decimals,
                          unit: widget.unit,
                          threshold: widget.threshold,
                          thresholdLabel: widget.thresholdLabel,
                          thresholdColor: AppTheme.warning,
                          grid: scheme.outlineVariant.withValues(alpha: 0.45),
                          axis: scheme.outlineVariant,
                          labelColor: scheme.onSurfaceVariant,
                          ink: scheme.onSurface,
                          surface: scheme.surfaceContainerLow,
                          band: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ),
                  if (widget.zoomed && widget.onResetZoom != null)
                    Positioned(
                      top: 40,
                      right: 14,
                      child: Material(
                        color: scheme.surfaceContainerHighest,
                        shape: const StadiumBorder(),
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: widget.onResetZoom,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SvgIcon('rotate-ccw', size: 13, color: scheme.onSurface),
                                const SizedBox(width: 5),
                                Text(
                                  'Reset',
                                  style: text.labelSmall?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MultiPainter extends CustomPainter {
  _MultiPainter({
    required this.series,
    required this.from,
    required this.to,
    required this.selected,
    required this.decimals,
    required this.unit,
    required this.threshold,
    required this.thresholdLabel,
    required this.thresholdColor,
    required this.grid,
    required this.axis,
    required this.labelColor,
    required this.ink,
    required this.surface,
    required this.band,
  });

  static const double left = 38;
  static const double right = 10;
  static const double top = 46; // pita nilai (30) + jarak
  static const double bottom = 38; // ruang label waktu
  static const double bandH = 30;

  final List<LineSeries> series;
  final DateTime from;
  final DateTime to;
  final DateTime? selected;
  final int decimals;
  final String unit;
  final double? threshold;
  final String? thresholdLabel;
  final Color thresholdColor;
  final Color grid;
  final Color axis;
  final Color labelColor;
  final Color ink;
  final Color surface;
  final Color band;

  bool get _multi => series.length > 1;

  TextPainter _tp(String s, TextStyle st) => TextPainter(
        text: TextSpan(text: s, style: st),
        textDirection: TextDirection.ltr,
      )..layout();

  /// Skala sumbu Y dengan angka bulat (1, 2, 2.5, 5 x 10^n), paling banyak [maxTicks] garis.
  ({double lo, double hi, double step}) _niceScale(double lo, double hi, {int maxTicks = 5}) {
    if (hi - lo < 1e-9) {
      lo -= 1;
      hi += 1;
    }
    const mult = <double>[1, 2, 2.5, 5];
    var base = math.pow(10, (math.log((hi - lo) / maxTicks) / math.ln10).floor() - 1).toDouble();
    for (var i = 0; i < 40; i++) {
      for (final m in mult) {
        final step = m * base;
        final l = (lo / step + 1e-9).floorToDouble() * step;
        final h = (hi / step - 1e-9).ceilToDouble() * step;
        final n = ((h - l) / step).round() + 1;
        if (n <= maxTicks) return (lo: l, hi: h, step: step);
      }
      base *= 10;
    }
    return (lo: lo, hi: hi, step: (hi - lo) / 4);
  }

  String _yLabel(double v, double step) {
    final tenth = step * 10;
    final dec = step >= 1 && (step - step.roundToDouble()).abs() < 1e-9
        ? 0
        : ((tenth - tenth.roundToDouble()).abs() < 1e-9 ? 1 : 2);
    return v.toStringAsFixed(dec);
  }

  String get _unitShort => unit == '°C' ? '°' : (unit.isEmpty ? '' : ' $unit');

  String _fmt(double? v) => v == null ? '-' : '${v.toStringAsFixed(decimals)}$_unitShort';

  double? _valueAt(LineSeries s, DateTime t) {
    double? v;
    for (final p in s.points) {
      if (p.time.isAfter(t)) break;
      v = p.value;
    }
    return v;
  }

  /// Tanda waktu di sumbu X, rata ke jam/hari lokal.
  ({List<DateTime> ticks, bool twoLine, bool dayOnly}) _timeTicks(double plotW) {
    final span = to.difference(from);
    final maxTicks = math.max(2, (plotW / 40).floor());
    const short = <Duration>[
      Duration(minutes: 5),
      Duration(minutes: 10),
      Duration(minutes: 15),
      Duration(minutes: 30),
      Duration(hours: 1),
      Duration(hours: 2),
      Duration(hours: 3),
      Duration(hours: 6),
    ];
    const long = <Duration>[
      Duration(hours: 6),
      Duration(hours: 12),
      Duration(days: 1),
      Duration(days: 2),
      Duration(days: 7),
    ];
    final within24 = span <= const Duration(hours: 24);
    final steps = within24 ? short : long;
    var step = steps.last;
    for (final s in steps) {
      if (span.inMinutes / s.inMinutes <= maxTicks) {
        step = s;
        break;
      }
    }
    final stepM = step.inMinutes;
    final midnight = DateTime(from.year, from.month, from.day);
    final offM = from.difference(midnight).inMinutes;
    var t = midnight.add(Duration(minutes: ((offM + stepM - 1) ~/ stepM) * stepM));
    while (t.isBefore(from)) {
      t = t.add(step);
    }
    final ticks = <DateTime>[];
    while (!t.isAfter(to)) {
      ticks.add(t);
      t = t.add(step);
    }
    return (
      ticks: ticks,
      twoLine: !within24 && step < const Duration(days: 1),
      dayOnly: !within24 && step >= const Duration(days: 1),
    );
  }

  /// Titik yang tampil di jendela from..to. Nilai terakhir sebelum [from] dibawa ke
  /// tepi kiri supaya garis bertangga tidak mulai dari kosong saat di-zoom.
  List<LinePoint> _visible(LineSeries s) {
    final out = <LinePoint>[];
    LinePoint? carry;
    for (final p in s.points) {
      if (p.time.isAfter(to)) break;
      if (!p.time.isAfter(from)) {
        carry = p;
        continue;
      }
      out.add(p);
    }
    if (carry != null) out.insert(0, LinePoint(from, carry.value));
    return out;
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(left, top, size.width - right, size.height - bottom);
    if (plot.width <= 0 || plot.height <= 0) return;

    final vis = <List<LinePoint>>[for (final s in series) _visible(s)];
    var lo = double.infinity;
    var hi = double.negativeInfinity;
    for (final pts in vis) {
      for (final p in pts) {
        lo = math.min(lo, p.value);
        hi = math.max(hi, p.value);
      }
    }
    if (lo.isInfinite) return;
    if (threshold != null) {
      lo = math.min(lo, threshold!);
      hi = math.max(hi, threshold!);
    }
    final scale = _niceScale(lo, hi);
    final yLo = scale.lo;
    final yHi = scale.hi;

    final spanMs = math.max(1, to.difference(from).inMilliseconds);
    double xOf(DateTime t) {
      final f = (t.millisecondsSinceEpoch - from.millisecondsSinceEpoch) / spanMs;
      return plot.left + f.clamp(0.0, 1.0) * plot.width;
    }

    double yOf(double v) => plot.bottom - (v - yLo) / (yHi - yLo) * plot.height;

    final labelStyle = TextStyle(color: labelColor, fontSize: 10.5, height: 1.25);

    // garis bantu + angka sumbu Y (garis dasar sedikit lebih tegas)
    final gridPaint = Paint()
      ..strokeWidth = 1
      ..color = grid;
    final basePaint = Paint()
      ..strokeWidth = 1
      ..color = axis;
    final nTicks = ((yHi - yLo) / scale.step).round();
    for (var i = 0; i <= nTicks; i++) {
      final v = yLo + scale.step * i;
      final y = yOf(v);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), i == 0 ? basePaint : gridPaint);
      final tp = _tp(_yLabel(v, scale.step), labelStyle);
      tp.paint(canvas, Offset(plot.left - 8 - tp.width, y - tp.height / 2));
    }

    // label waktu di bawah grafik
    final xt = _timeTicks(plot.width);
    for (final t in xt.ticks) {
      final String label;
      if (xt.dayOnly) {
        label = '${_two(t.day)}/${_two(t.month)}';
      } else if (xt.twoLine) {
        label = '${_two(t.day)}/${_two(t.month)}\n${_two(t.hour)}:${_two(t.minute)}';
      } else {
        label = '${_two(t.hour)}:${_two(t.minute)}';
      }
      final tp = TextPainter(
        text: TextSpan(text: label, style: labelStyle),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      var dx = xOf(t) - tp.width / 2;
      dx = dx.clamp(0.0, math.max(0.0, size.width - tp.width)).toDouble();
      tp.paint(canvas, Offset(dx, plot.bottom + 8));
    }

    // garis batas (mis. ambang alert gas)
    if (threshold != null) {
      final y = yOf(threshold!);
      canvas.drawLine(
        Offset(plot.left, y),
        Offset(plot.right, y),
        Paint()
          ..color = thresholdColor
          ..strokeWidth = 1.5,
      );
      if (thresholdLabel != null) {
        final tp = _tp(
          thresholdLabel!,
          TextStyle(color: thresholdColor, fontSize: 10.5, fontWeight: FontWeight.w600),
        );
        tp.paint(canvas, Offset(plot.left + 4, y - tp.height - 3));
      }
    }

    // seri: garis bertangga 2px (nilai bertahan sampai ada pembacaan baru)
    for (var si = 0; si < series.length; si++) {
      final s = series[si];
      final pts = vis[si];
      if (pts.isEmpty) continue;
      final path = Path();
      var prevY = 0.0;
      for (var i = 0; i < pts.length; i++) {
        final x = xOf(pts[i].time);
        final y = yOf(pts[i].value);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, prevY);
          path.lineTo(x, y);
        }
        prevY = y;
      }
      path.lineTo(xOf(to), prevY);

      if (!_multi) {
        final area = Path.from(path)
          ..lineTo(xOf(to), plot.bottom)
          ..lineTo(xOf(pts.first.time), plot.bottom)
          ..close();
        canvas.drawPath(
          area,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(0, plot.top),
              Offset(0, plot.bottom),
              <Color>[s.color.withValues(alpha: 0.18), s.color.withValues(alpha: 0.0)],
            ),
        );
      }

      canvas.drawPath(
        path,
        Paint()
          ..color = s.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }

    // titik di ujung kanan (nilai terbaru), diberi cincin warna permukaan
    for (var si = 0; si < series.length; si++) {
      if (vis[si].isEmpty) continue;
      final o = Offset(xOf(to), yOf(vis[si].last.value));
      canvas.drawCircle(o, 6.5, Paint()..color = surface);
      canvas.drawCircle(o, 4.5, Paint()..color = series[si].color);
    }

    // pita nilai di atas grafik
    final bandRect = RRect.fromLTRBR(plot.left, 0, plot.right, bandH, const Radius.circular(10));
    canvas.drawRRect(bandRect, Paint()..color = band);

    final sel = selected;
    if (sel == null) {
      final tp = _tp('Sentuh grafik untuk melihat nilai', labelStyle.copyWith(fontSize: 11));
      tp.paint(canvas, Offset(plot.left + 10, (bandH - tp.height) / 2));
      return;
    }

    // garis penanda + titik tiap seri pada waktu yang disentuh
    final sx = xOf(sel);
    canvas.drawLine(Offset(sx, bandH + 4), Offset(sx, plot.bottom), basePaint);
    for (final s in series) {
      final v = _valueAt(s, sel);
      if (v == null) continue;
      final o = Offset(sx, yOf(v));
      canvas.drawCircle(o, 6.5, Paint()..color = surface);
      canvas.drawCircle(o, 4.5, Paint()..color = s.color);
    }

    // isi pita: waktu, lalu nilai tiap seri
    final timeTp = _tp(
      kDateTimeShort.format(sel),
      TextStyle(color: labelColor, fontSize: 11, fontWeight: FontWeight.w600),
    );
    final vals = <TextPainter>[
      for (final s in series)
        _tp(_fmt(_valueAt(s, sel)),
            TextStyle(color: ink, fontSize: 11, fontWeight: FontWeight.w700)),
    ];
    const dotR = 3.5;
    const gap = 10.0;
    const dotGap = 5.0;
    var total = timeTp.width;
    for (final v in vals) {
      total += gap + (_multi ? dotR * 2 + dotGap : 0) + v.width;
    }
    final avail = plot.width - 20;
    final k = total > avail ? avail / total : 1.0;

    canvas.save();
    canvas.translate(plot.left + 10, bandH / 2);
    canvas.scale(k);
    var x = 0.0;
    timeTp.paint(canvas, Offset(x, -timeTp.height / 2));
    x += timeTp.width;
    for (var i = 0; i < vals.length; i++) {
      x += gap;
      if (_multi) {
        canvas.drawCircle(Offset(x + dotR, 0), dotR, Paint()..color = series[i].color);
        x += dotR * 2 + dotGap;
      }
      vals[i].paint(canvas, Offset(x, -vals[i].height / 2));
      x += vals[i].width;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MultiPainter old) => true;
}
