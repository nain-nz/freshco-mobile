import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'package:dashboard/core/constants.dart';

// Format
final DateFormat kDateTimeFull = DateFormat('dd/MM/yyyy HH:mm:ss');
final DateFormat kDateTimeShort = DateFormat('dd/MM HH:mm');
final DateFormat kTimeOnly = DateFormat('HH:mm:ss');
final DateFormat kHourMinute = DateFormat('HH:mm');
final DateFormat kDayMonth = DateFormat('dd/MM');

/// Angka dengan jumlah desimal tetap, atau "--" kalau belum ada data.
String fmtValue(double? v, {int decimals = 1}) =>
    v == null ? '--' : v.toStringAsFixed(decimals);

/// Rupiah dengan titik pemisah ribuan, mis. 10000 -> Rp10.000
String fmtRupiah(int v) =>
    'Rp${v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.')}';

/// Inisial (maks. dua huruf) untuk avatar.
String initialsFor(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    final p = parts.first;
    return (p.length >= 2 ? p.substring(0, 2) : p).toUpperCase();
  }
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

class SvgIcon extends StatelessWidget {
  const SvgIcon(this.name, {super.key, this.size = 22, this.color});

  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ??
        IconTheme.of(context).color ??
        Theme.of(context).colorScheme.onSurface;
    return SvgPicture.asset(
      'assets/icons/$name.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(c, BlendMode.srcIn),
    );
  }
}

/// Ikon SVG untuk prefixIcon/suffixIcon di InputDecoration. InputDecorator
/// memaksa anaknya minimal 48x48, jadi [SvgIcon] tanpa pembungkus ikut melebar.
/// [Center] (dengan widthFactor/heightFactor 1) melonggarkan batas itu supaya
/// ukuran ikon tetap [size] tanpa melebar ke seluruh field.
class FieldIcon extends StatelessWidget {
  const FieldIcon(this.name, {super.key, this.size = 22});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => Center(
        // widthFactor/heightFactor 1: lebar-tinggi mengikuti ikon (bukan melebar
        // memenuhi field); minimal 48x48 tetap dijaga oleh InputDecorator.
        widthFactor: 1,
        heightFactor: 1,
        child: SvgIcon(name, size: size),
      );
}

/// Permukaan membulat dengan border tipis, dipakai di semua halaman.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color,
    this.gradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  /// Gradien latar (digambar di atas [color]).
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final decoration = BoxDecoration(
      color: color ?? scheme.surfaceContainerLow,
      gradient: gradient,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
    );

    if (onTap == null) {
      return Container(
        decoration: decoration,
        child: Material(
          type: MaterialType.transparency,
          child: Padding(padding: padding, child: child),
        ),
      );
    }
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: decoration,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Judul bagian + aksi opsional di kanan.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Text(
              action!,
              style: text.labelLarge
                  ?.copyWith(color: scheme.primary, fontWeight: FontWeight.w600),
            ),
          ),
      ],
    );
  }
}

/// Tombol ikon membulat dengan titik merah (belum dibaca), dipakai untuk lonceng.
class IconBadgeButton extends StatelessWidget {
  const IconBadgeButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.showDot = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, color: scheme.onSurface, size: 24),
            if (showDot)
              Positioned(
                top: 12,
                right: 13,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: scheme.error,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.surface, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Avatar bulat berisi inisial (tanpa gambar jaringan).
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.name, this.radius = 22});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: radius,
      backgroundColor: scheme.secondaryContainer,
      child: Text(
        initialsFor(name),
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontSize: radius * 0.62,
              color: scheme.onSecondaryContainer,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

/// Pil kecil berwarna (status online/offline, ON/OFF, target).
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.showDot = true,
  });

  final String label;
  final Color color;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: text.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Kotak pesan error (merah lembut) dengan tombol "Coba lagi" opsional.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: scheme.onErrorContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: TextStyle(color: scheme.onErrorContainer)),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}

/// Tampilan kosong (belum ada data).
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 44, color: scheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Logo aplikasi (assets/images/logo.svg). Kalau file belum ada, tampil ikon pengganti.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Image.asset(
      AppConstants.logoAsset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (context, error, stackTrace) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.kitchen_rounded,
          size: size * 0.5,
          color: scheme.onPrimaryContainer,
        ),
      ),
    );
  }
}

/// Spinner kecil untuk di dalam tombol.
class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2.4),
      );
}

// Gauge melingkar modern (270 derajat)

class CircularGauge extends StatelessWidget {
  const CircularGauge({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.unit,
    required this.color,
    this.decimals = 1,
    this.marker,
    this.size = 150,
    this.stroke = 14,
    this.colors,
    this.caption,
    this.captionColor,
    this.ticks = 0,
    this.inlineUnit = false,
    this.subtitle,
    this.duration = const Duration(milliseconds: 900),
  });

  final double? value;
  final double min;
  final double max;
  final String unit;
  final Color color;
  final int decimals;

  /// Tanda kecil pada busur (mis. target suhu).
  final double? marker;
  final double size;
  final double stroke;
  final List<Color>? colors;
  final String? caption;
  final Color? captionColor;
  final int ticks;

  /// true = satuan ditulis satu baris dengan angka ("26.2°C").
  final bool inlineUnit;

  /// Teks kecil di bawah angka, mis. "Target: 8°C". Dipakai bersama [inlineUnit].
  final String? subtitle;
  final Duration duration;

  double _fraction(double v) =>
      ((v - min) / (max - min)).clamp(0.0, 1.0).toDouble();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final v = value;
    final chipColor = captionColor ?? color;

    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: v ?? min),
        duration: duration,
        curve: Curves.easeOutCubic,
        builder: (context, shown, _) {
          return Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(size, size),
                painter: _GaugePainter(
                  hasValue: v != null,
                  fraction: _fraction(shown),
                  markerFraction: marker == null ? null : _fraction(marker!),
                  color: color,
                  colors: colors,
                  track: scheme.onSurface.withValues(alpha: 0.08),
                  tick: scheme.onSurfaceVariant,
                  markerColor: scheme.onSurface,
                  stroke: stroke,
                  ticks: ticks,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (inlineUnit)
                    Text.rich(
                      TextSpan(
                        text: v == null ? '--' : fmtValue(shown, decimals: decimals),
                        children: [
                          TextSpan(
                            text: unit,
                            style: TextStyle(fontSize: size * 0.12),
                          ),
                        ],
                      ),
                      style: text.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: size * 0.2,
                        height: 1.0,
                        letterSpacing: -0.5,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    )
                  else
                    Text(
                      v == null ? '--' : fmtValue(shown, decimals: decimals),
                      style: text.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: size * 0.21,
                        height: 1.0,
                        letterSpacing: -0.5,
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  SizedBox(height: size * 0.02),
                  Text(
                    inlineUnit ? (subtitle ?? '') : unit,
                    style: text.labelLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: inlineUnit ? FontWeight.w500 : FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (caption != null)
                Align(
                  alignment: const Alignment(0, 0.86),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: chipColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      caption!,
                      style: text.labelSmall?.copyWith(
                        color: chipColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({
    required this.hasValue,
    required this.fraction,
    required this.markerFraction,
    required this.color,
    required this.colors,
    required this.track,
    required this.tick,
    required this.markerColor,
    required this.stroke,
    required this.ticks,
  });

  final bool hasValue;
  final double fraction;
  final double? markerFraction;
  final Color color;
  final List<Color>? colors;
  final Color track;
  final Color tick;
  final Color markerColor;
  final double stroke;
  final int ticks;

  static const double _start = 3 * math.pi / 4;
  static const double _sweep = 3 * math.pi / 2;

  /// Ruang di tepi untuk knob, glow, dan tanda target supaya tidak terpotong.
  static const double _margin = 8;

  Offset _at(Offset c, double radius, double angle) => Offset(
        c.dx + radius * math.cos(angle),
        c.dy + radius * math.sin(angle),
      );

  /// Warna gradien pada posisi [f] (0..1) di sepanjang skala.
  Color _sample(double f) {
    final cs = colors;
    if (cs == null || cs.isEmpty) return color;
    if (cs.length == 1) return cs.first;
    final x = f.clamp(0.0, 1.0).toDouble() * (cs.length - 1);
    final int i = x.floor().clamp(0, cs.length - 2).toInt();
    return Color.lerp(cs[i], cs[i + 1], x - i)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = (size.shortestSide - stroke) / 2 - _margin;
    final rect = Rect.fromCircle(center: c, radius: r);

    // garis skala (di sisi dalam busur)
    if (ticks > 0) {
      final r1 = r - stroke / 2 - 8;
      for (var i = 0; i <= ticks; i++) {
        final major = i % 5 == 0;
        final a = _start + _sweep * i / ticks;
        canvas.drawLine(
          _at(c, r1, a),
          _at(c, r1 - (major ? 9 : 5), a),
          Paint()
            ..color = tick.withValues(alpha: major ? 0.5 : 0.25)
            ..strokeWidth = major ? 2 : 1.2
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // jalur
    canvas.drawArc(
      rect,
      _start,
      _sweep,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );

    final sweep = _sweep * fraction;
    final head = _sample(fraction);

    if (hasValue && sweep > 0.01) {
      final Shader shader = colors != null
          ? SweepGradient(
              startAngle: 0,
              endAngle: _sweep,
              colors: colors!,
              transform: const GradientRotation(_start),
            ).createShader(rect)
          : SweepGradient(
              startAngle: 0,
              endAngle: sweep,
              colors: <Color>[Color.lerp(color, Colors.white, 0.4)!, color],
              transform: const GradientRotation(_start),
            ).createShader(rect);

      // glow lembut di bawah busur
      canvas.drawArc(
        rect,
        _start,
        sweep,
        false,
        Paint()
          ..color = head.withValues(alpha: 0.38)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, stroke * 0.6),
      );
      // busur utama
      canvas.drawArc(
        rect,
        _start,
        sweep,
        false,
        Paint()
          ..shader = shader
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
    }

    // tanda target / ambang
    final m = markerFraction;
    if (m != null) {
      final a = _start + _sweep * m;
      final inner = r - stroke / 2 - 3;
      final outer = r + stroke / 2 + 4;
      canvas.drawLine(
        _at(c, inner, a),
        _at(c, outer, a),
        Paint()
          ..color = markerColor
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(_at(c, outer, a), 3, Paint()..color = markerColor);
    }

    // knob di ujung busur
    if (hasValue) {
      final p = _at(c, r, _start + sweep);
      canvas.drawCircle(
        p.translate(0, 1.5),
        stroke * 0.72,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.drawCircle(p, stroke * 0.68, Paint()..color = Colors.white);
      canvas.drawCircle(p, stroke * 0.36, Paint()..color = head);
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter old) =>
      old.hasValue != hasValue ||
      old.fraction != fraction ||
      old.markerFraction != markerFraction ||
      old.color != color ||
      old.colors != colors ||
      old.track != track ||
      old.tick != tick ||
      old.markerColor != markerColor ||
      old.stroke != stroke ||
      old.ticks != ticks;
}

// Grafik tren (garis rata-rata + pita min/max, sentuh untuk lihat nilai)
class TrendChart extends StatefulWidget {
  const TrendChart({
    super.key,
    required this.values,
    required this.labels,
    this.mins,
    this.maxs,
    this.unit = '',
    this.decimals = 1,
    this.color,
    this.height = 220,
  });

  final List<double> values;
  final List<String> labels;
  final List<double>? mins;
  final List<double>? maxs;
  final String unit;
  final int decimals;
  final Color? color;
  final double height;

  @override
  State<TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<TrendChart> {
  static const double _left = 40;
  static const double _right = 8;
  int? _selected;

  void _select(double dx, double width) {
    final n = widget.values.length;
    if (n == 0) return;
    final plotW = width - _left - _right;
    final step = n > 1 ? plotW / (n - 1) : 0;
    final int i =
        n > 1 ? ((dx - _left) / step).round().clamp(0, n - 1).toInt() : 0;
    setState(() => _selected = i);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final color = widget.color ?? scheme.primary;
    final n = widget.values.length;
    final sel = (_selected != null && _selected! < n) ? _selected : null;

    String readout;
    if (sel == null) {
      readout = 'Sentuh grafik untuk melihat nilai';
    } else {
      readout = '${widget.labels[sel]}  ·  rata-rata '
          '${widget.values[sel].toStringAsFixed(widget.decimals)}${widget.unit}';
      if (widget.mins != null && widget.maxs != null) {
        readout += '  (min ${widget.mins![sel].toStringAsFixed(widget.decimals)}'
            ', maks ${widget.maxs![sel].toStringAsFixed(widget.decimals)})';
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          readout,
          style: text.bodySmall?.copyWith(
            color: sel == null ? scheme.onSurfaceVariant : scheme.onSurface,
            fontWeight: sel == null ? FontWeight.w400 : FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: widget.height,
          child: LayoutBuilder(
            builder: (context, c) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _select(d.localPosition.dx, c.maxWidth),
              onHorizontalDragUpdate: (d) => _select(d.localPosition.dx, c.maxWidth),
              child: CustomPaint(
                size: Size(c.maxWidth, widget.height),
                painter: _TrendPainter(
                  values: widget.values,
                  mins: widget.mins,
                  maxs: widget.maxs,
                  selected: sel,
                  decimals: widget.decimals,
                  line: color,
                  grid: scheme.outlineVariant.withValues(alpha: 0.4),
                  labelColor: scheme.onSurfaceVariant,
                  dotFill: scheme.surface,
                ),
              ),
            ),
          ),
        ),
        if (n > 1) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: _left, right: _right),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(widget.labels.first,
                    style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
                if (n > 2)
                  Text(widget.labels[n ~/ 2],
                      style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
                Text(widget.labels.last,
                    style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.values,
    required this.mins,
    required this.maxs,
    required this.selected,
    required this.decimals,
    required this.line,
    required this.grid,
    required this.labelColor,
    required this.dotFill,
  });

  final List<double> values;
  final List<double>? mins;
  final List<double>? maxs;
  final int? selected;
  final int decimals;
  final Color line;
  final Color grid;
  final Color labelColor;
  final Color dotFill;

  static const double _left = 40;
  static const double _right = 8;
  static const double _pad = 10;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final lows = mins ?? values;
    final highs = maxs ?? values;
    var lo = lows.reduce(math.min);
    var hi = highs.reduce(math.max);
    if ((hi - lo).abs() < 0.0001) {
      lo -= 1;
      hi += 1;
    }
    final margin = (hi - lo) * 0.08;
    lo -= margin;
    hi += margin;

    final plotW = size.width - _left - _right;
    final plotH = size.height - _pad * 2;
    final n = values.length;
    final step = n > 1 ? plotW / (n - 1) : 0.0;

    double xAt(int i) => n > 1 ? _left + i * step : _left + plotW / 2;
    double yAt(double v) => _pad + plotH * (1 - (v - lo) / (hi - lo));

    // grid + label sumbu Y
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = _pad + plotH * i / 3;
      canvas.drawLine(Offset(_left, y), Offset(size.width - _right, y), gridPaint);
      final v = hi - (hi - lo) * i / 3;
      final tp = TextPainter(
        text: TextSpan(
          text: v.toStringAsFixed(decimals),
          style: TextStyle(fontSize: 10, color: labelColor),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(_left - tp.width - 6, y - tp.height / 2));
    }

    // pita min-maks
    if (mins != null && maxs != null && n > 1) {
      final band = Path()..moveTo(xAt(0), yAt(maxs![0]));
      for (var i = 1; i < n; i++) {
        band.lineTo(xAt(i), yAt(maxs![i]));
      }
      for (var i = n - 1; i >= 0; i--) {
        band.lineTo(xAt(i), yAt(mins![i]));
      }
      band.close();
      canvas.drawPath(band, Paint()..color = line.withValues(alpha: 0.12));
    }

    // garis rata-rata
    final linePath = Path();
    for (var i = 0; i < n; i++) {
      final p = Offset(xAt(i), yAt(values[i]));
      if (i == 0) {
        linePath.moveTo(p.dx, p.dy);
      } else {
        linePath.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    if (n <= 30) {
      for (var i = 0; i < n; i++) {
        final p = Offset(xAt(i), yAt(values[i]));
        canvas.drawCircle(p, 3.6, Paint()..color = line);
        canvas.drawCircle(p, 1.6, Paint()..color = dotFill);
      }
    }

    // titik terpilih
    if (selected != null) {
      final x = xAt(selected!);
      canvas.drawLine(
        Offset(x, _pad),
        Offset(x, size.height - _pad),
        Paint()
          ..color = line.withValues(alpha: 0.5)
          ..strokeWidth = 1.5,
      );
      final p = Offset(x, yAt(values[selected!]));
      canvas.drawCircle(p, 6.5, Paint()..color = line);
      canvas.drawCircle(p, 3, Paint()..color = dotFill);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) =>
      old.values != values ||
      old.mins != mins ||
      old.maxs != maxs ||
      old.selected != selected ||
      old.line != line;
}

// Bottom navigation + shell

/// Menu bawah untuk 5 tab utama (penuh selebar layar, tab aktif diberi latar).
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  /// (label, nama file di assets/icons, ikon cadangan kalau svg belum ada).
  static const List<(String, String?, IconData)> _items = <(String, String?, IconData)>[
    ('Dashboard', 'dashboard', Icons.dashboard_rounded),
    ('Visual', 'box', Icons.view_in_ar_rounded),
    ('Grafik', 'chart-line', Icons.show_chart_rounded),
    ('Riwayat', 'clock', Icons.history_rounded),
    ('Setting', 'settings', Icons.settings_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    // Bar penuh selebar layar, menempel di bawah (tanpa margin dan sudut membulat).
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == currentIndex,
                      label: _items[i].$1,
                      child: InkWell(
                        onTap: () => onTap(i),
                        borderRadius: BorderRadius.circular(16),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            color: i == currentIndex
                                ? scheme.primary.withValues(alpha: 0.12)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_items[i].$2 != null)
                                SvgIcon(
                                  _items[i].$2!,
                                  size: 22,
                                  color: i == currentIndex
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                )
                              else
                                Icon(
                                  _items[i].$3,
                                  size: 22,
                                  color: i == currentIndex
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                ),
                              const SizedBox(height: 3),
                              Text(
                                _items[i].$1,
                                style: text.labelSmall?.copyWith(
                                  fontSize: 11,
                                  fontWeight: i == currentIndex
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: i == currentIndex
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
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
          ),
        ),
      ),
    );
  }
}

/// Kerangka 5 tab (dipakai StatefulShellRoute di router).
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppBottomNav(
        currentIndex: navigationShell.currentIndex,
        onTap: (i) => navigationShell.goBranch(
          i,
          initialLocation: i == navigationShell.currentIndex,
        ),
      ),
    );
  }
}
