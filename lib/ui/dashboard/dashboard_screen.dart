import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/core/theme.dart';
import 'package:dashboard/data/models/reading.dart';
import 'package:dashboard/ui/dashboard/dashboard_view_model.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';

/// Spektrum warna gauge suhu (0-40 C), sama dengan palet heatmap di halaman Visual.
/// Satu instance dipakai bersama supaya gauge tidak digambar ulang tanpa perlu.
final List<Color> _tempSpectrum = AppTheme.heatSpectrum(0, 40);

/// Biru utama desain dashboard (header, pil ON, bar daya fan).
const Color _brand = Color(0xFF1D6BFF);
const Color _brandLight = Color(0xFF0A84FF);

final DateFormat _kUpdated = DateFormat('dd MMM yyyy, HH:mm');

class _Status {
  const _Status(this.label, this.color);

  final String label;
  final Color color;
}

/// Status suhu rata-rata dibanding batas suhu alert. null kalau data atau batas belum ada.
_Status? _tempStatus(double? avg, double? limit) {
  if (avg == null || limit == null) return null;
  if (avg > limit) return const _Status('Melewati batas', AppTheme.negative);
  if (avg > limit - 3) return const _Status('Mendekati batas', AppTheme.warning);
  return const _Status('Normal', AppTheme.positive);
}

/// Batas warna kuning gauge gas: sekitar 70% dari ambang alert, dibulatkan ke 100.
double _gasWarnLevel(double limit) => (limit * 0.7 / 100).round() * 100.0;

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.svg, this.label, {this.color});

  final String svg;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          SvgIcon(svg, size: 20, color: color),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: color)),
        ],
      );
}

/// Menu akun: hanya Profil (halaman Profil) dan Keluar.
Future<void> _onAccountMenu(
    BuildContext context, DashboardViewModel vm, String v) async {
  switch (v) {
    case 'profile':
      await context.push('/profile');
      vm.refreshAccount(); // username di header bisa berubah
    case 'logout':
      await vm.logout();
      if (context.mounted) context.go('/login');
  }
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DashboardViewModel>();
    final live = vm.live;
    final st = vm.settings;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final tempLimit = st?.tempThresholdC;
    final gasLimit = st?.gasThreshold ?? 2600;
    final gasWarn = _gasWarnLevel(gasLimit);
    final weightTol = st?.weightToleranceG ?? 50;

    // ---- gas ----
    final Color gasColor;
    if (live.gas == null) {
      gasColor = scheme.primary;
    } else if (live.gas! > gasLimit) {
      gasColor = AppTheme.negative;
    } else if (live.gas! >= gasWarn) {
      gasColor = AppTheme.warning;
    } else {
      gasColor = AppTheme.positive;
    }

    // ---- berat ----
    // berat dinilai di backend (perubahan > toleransi dalam 1 menit = alert)
    final Color weightColor = _brand;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: vm.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              // ---------- kotak selamat datang ----------
              Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 14, 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[_brand, _brandLight],
                  ),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Selamat datang kembali',
                            style: text.bodyMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Halo, ${vm.user?.username ?? '-'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.headlineSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            live.updatedAt == null
                                ? 'Menunggu data...'
                                : 'Terakhir update: ${_kUpdated.format(live.updatedAt!)}',
                            style: text.bodySmall?.copyWith(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    // lonceng
                    Semantics(
                      button: true,
                      label: 'Notifikasi',
                      child: InkWell(
                        onTap: () =>
                            context.push('/alerts').then((_) => vm.refreshUnread()),
                        customBorder: const CircleBorder(),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              const SvgIcon('bell', size: 26, color: Colors.white),
                              if (vm.unreadCount > 0)
                                Positioned(
                                  top: -1,
                                  right: -1,
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFF4D4F),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: _brand, width: 1.5),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    // avatar + menu akun
                    PopupMenuButton<String>(
                      tooltip: 'Akun',
                      offset: const Offset(0, 52),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      onSelected: (v) => _onAccountMenu(context, vm, v),
                      itemBuilder: (_) => <PopupMenuEntry<String>>[
                        PopupMenuItem<String>(
                          enabled: false,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(vm.user?.username ?? '-',
                                  style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text(vm.user?.email ?? '', style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                        ),
                        const PopupMenuDivider(),
                        const PopupMenuItem<String>(
                          value: 'profile',
                          child: _MenuRow('user', 'Profil'),
                        ),
                        const PopupMenuDivider(),
                        PopupMenuItem<String>(
                          value: 'logout',
                          child: _MenuRow('log-out', 'Keluar', color: scheme.error),
                        ),
                      ],
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: SvgIcon('user', size: 26, color: Color(0xFF6B7FD7)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ---------- status koneksi ----------
              Row(
                children: [
                  Expanded(child: _ConnPill(label: 'Broker', ok: live.mqttConnected)),
                  const SizedBox(width: 10),
                  Expanded(child: _ConnPill(label: 'Sensor', ok: live.sensorOnline)),
                  const SizedBox(width: 10),
                  Expanded(child: _ConnPill(label: 'Cooling', ok: live.coolingOnline)),
                ],
              ),
              const SizedBox(height: 12),

              if (!live.mqttConnected) ...[
                ErrorBanner(
                  message: 'Tidak terhubung ke broker MQTT, data realtime berhenti.',
                  onRetry: vm.reconnect,
                ),
                const SizedBox(height: 12),
              ],
              if (vm.error != null) ...[
                ErrorBanner(message: vm.error!, onRetry: vm.refresh),
                const SizedBox(height: 12),
              ],

              // ---------- suhu: gauge utama + 4 titik ----------
              _TempHero(live: live, limit: tempLimit),
              const SizedBox(height: 12),

              // ---------- gas dan berat ----------
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _MetricCard(
                      svg: 'flame',
                      iconColor: const Color(0xFFF97316),
                      title: 'Gas',
                      value: live.gas,
                      min: 0,
                      max: 4095,
                      unit: 'ADC',
                      marker: null,
                      color: gasColor,
                      footnote: 'Ambang ${fmtValue(gasLimit, decimals: 0)} ADC',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      svg: 'scale',
                      iconColor: _brand,
                      title: 'Berat',
                      value: live.berat,
                      min: 0,
                      max: 5000,
                      unit: 'g',
                      marker: null,
                      color: weightColor,
                      footnote: 'Toleransi ± ${fmtValue(weightTol, decimals: 0)} g',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ---------- status pendingin ----------
              _CoolingCard(
                live: live,
                peltierEnabled: st?.peltierEnabled,
                fanEnabled: st?.fanEnabled,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pil status koneksi: centang hijau = aktif, silang merah = putus
// ---------------------------------------------------------------------------
class _ConnPill extends StatelessWidget {
  const _ConnPill({required this.label, required this.ok});

  final String label;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Semantics(
      label: '$label ${ok ? 'aktif' : 'putus'}',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SvgIcon(
                ok ? 'check' : 'x',
                size: 18,
                color: ok ? AppTheme.positive : AppTheme.negative,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kartu suhu utama
// ---------------------------------------------------------------------------
class _TempHero extends StatelessWidget {
  const _TempHero({required this.live, required this.limit});

  final LiveSnapshot live;
  final double? limit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final avg = live.suhuRata;
    // warna gauge ikut suhu: sejuk kebiruan saat dingin, hangat saat naik
    final tint = avg == null ? scheme.primary : AppTheme.heat(avg);
    final status = _tempStatus(avg, limit);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        children: [
          Row(
            children: [
              const SvgIcon('thermometer', size: 24, color: _brand),
              const SizedBox(width: 10),
              Text('Suhu Utama',
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, c) {
              final size = c.maxWidth.clamp(180.0, 250.0).toDouble();
              return CircularGauge(
                value: avg,
                min: 0,
                max: 40,
                unit: '°C',
                inlineUnit: true,
                subtitle: limit == null
                    ? null
                    : 'Batas alert: ${limit == limit!.roundToDouble() ? limit!.toStringAsFixed(0) : limit!.toStringAsFixed(1)}°C',
                size: size,
                stroke: size * 0.045,
                ticks: 0,
                marker: null,
                color: tint,
                colors: _tempSpectrum,
                caption: status?.label,
                captionColor: status?.color,
              );
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _ZoneChip(label: 'Atas', value: live.suhuAtas)),
              const SizedBox(width: 8),
              Expanded(child: _ZoneChip(label: 'Kiri', value: live.suhuKiri)),
              const SizedBox(width: 8),
              Expanded(child: _ZoneChip(label: 'Kanan', value: live.suhuKanan)),
              const SizedBox(width: 8),
              Expanded(child: _ZoneChip(label: 'Bawah', value: live.suhuBawah)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ZoneChip extends StatelessWidget {
  const _ZoneChip({required this.label, required this.value});

  final String label;
  final double? value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final color = value == null ? scheme.onSurfaceVariant : AppTheme.heat(value!);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(label,
              style: text.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value == null ? '--' : '${fmtValue(value)}°C',
              style: text.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kartu gas / berat
// ---------------------------------------------------------------------------
class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.svg,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.unit,
    required this.marker,
    required this.color,
    required this.footnote,
    this.statusLabel,
  });

  final String svg;
  final Color iconColor;
  final String title;
  final double? value;
  final double min;
  final double max;
  final String unit;
  final double? marker;
  final Color color;
  final String footnote;
  final String? statusLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              SvgIcon(svg, size: 22, color: iconColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, c) {
              final size = c.maxWidth.clamp(100.0, 150.0).toDouble();
              return CircularGauge(
                value: value,
                min: min,
                max: max,
                unit: unit,
                decimals: 0,
                size: size,
                stroke: size * 0.05,
                marker: marker,
                color: color,
              );
            },
          ),
          const SizedBox(height: 8),
          if (statusLabel != null) ...[
            StatusPill(label: statusLabel!, color: color),
            const SizedBox(height: 6),
          ],
          Text(
            footnote,
            style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kartu pendingin
// ---------------------------------------------------------------------------
class _CoolingCard extends StatelessWidget {
  const _CoolingCard({
    required this.live,
    required this.peltierEnabled,
    required this.fanEnabled,
  });

  final LiveSnapshot live;
  final bool? peltierEnabled;
  final bool? fanEnabled;

  @override
  Widget build(BuildContext context) {
    final cooling = live.cooling;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Pendingin'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _CoolingTile(
                  svg: 'snowflake',
                  label: 'Peltier',
                  on: cooling?.peltier,
                  disabled: peltierEnabled == false,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _CoolingTile(
                  svg: 'fan',
                  label: 'Fan',
                  on: cooling?.fan,
                  spin: true,
                  disabled: fanEnabled == false,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Baris status Peltier / Fan: ikon, nama, dan pil ON / OFF.
/// Ikon fan berputar saat menyala.
class _CoolingTile extends StatefulWidget {
  const _CoolingTile({
    required this.svg,
    required this.label,
    required this.on,
    this.spin = false,
    this.disabled = false,
  });

  final String svg;
  final String label;
  final bool? on; // null = belum ada data
  final bool spin;

  /// true = dinonaktifkan dari Setting (tampil OFF).
  final bool disabled;

  @override
  State<_CoolingTile> createState() => _CoolingTileState();
}

class _CoolingTileState extends State<_CoolingTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _CoolingTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  /// Berputar hanya saat fan menyala (tidak menghabiskan baterai saat OFF).
  void _sync() {
    final run = widget.spin && widget.on == true && !widget.disabled;
    if (run && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!run && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final isOn = widget.on == true && !widget.disabled;
    final iconColor = isOn ? _brand : scheme.onSurfaceVariant;

    Widget icon = SvgIcon(widget.svg, size: 24, color: iconColor);
    if (widget.spin) {
      icon = RotationTransition(turns: _ctrl, child: icon);
    }

    // Nonaktif dari Setting tetap ditampilkan sebagai OFF (tidak ada label NONAKTIF).
    final String pillText =
        widget.disabled ? 'OFF' : (widget.on == null ? '--' : (isOn ? 'ON' : 'OFF'));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          icon,
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: isOn ? _brand : scheme.outlineVariant.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              pillText,
              style: text.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: isOn ? Colors.white : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
