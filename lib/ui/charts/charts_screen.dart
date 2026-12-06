import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/core/constants.dart';
import 'package:dashboard/core/theme.dart';
import 'package:dashboard/data/models/reading.dart';
import 'package:dashboard/ui/charts/charts_view_model.dart';
import 'package:dashboard/ui/charts/multi_line_chart.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';
import 'package:dashboard/ui/widgets/filter_icon_button.dart';
import 'package:dashboard/ui/widgets/time_filter_sheet.dart';

/// Warna garis sensor suhu (urutan sama dengan ChannelNames.temps: atas, kiri, kanan,
/// bawah). Palet terkontrol untuk buta warna; langkah gelap dipakai di tema gelap.
const List<Color> _tempLight = <Color>[
  Color(0xFF2A78D6), // biru
  Color(0xFFEB6834), // oranye
  Color(0xFF1BAF7A), // aqua
  Color(0xFFEDA100), // kuning
];
const List<Color> _tempDark = <Color>[
  Color(0xFF3987E5),
  Color(0xFFD95926),
  Color(0xFF199E70),
  Color(0xFFC98500),
];
const Color _gasLight = Color(0xFF6250D6);
const Color _gasDark = Color(0xFF9085E9);
const Color _beratColor = Color(0xFF008300);

class ChartsScreen extends StatelessWidget {
  const ChartsScreen({super.key});

  /// 'Suhu atas' -> 'Atas' (judul kartu sudah "Suhu").
  String _tempName(String channel) {
    final n = ChannelNames.label(channel).replaceFirst('Suhu ', '');
    return n.isEmpty ? n : n[0].toUpperCase() + n.substring(1);
  }

  List<LinePoint> _points(StatsResult? r) =>
      r == null ? const <LinePoint>[] : [for (final p in r.points) LinePoint(p.time, p.avg)];

  Future<void> _openFilter(BuildContext context, ChartsViewModel vm) async {
    final result = await showTimeFilterSheet(context, initial: vm.filter);
    if (result != null) vm.applyFilter(result);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ChartsViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tempColors = dark ? _tempDark : _tempLight;

    final tempSeries = [
      for (var i = 0; i < ChannelNames.temps.length; i++)
        LineSeries(
          name: _tempName(ChannelNames.temps[i]),
          color: tempColors[i],
          points: _points(vm.results[ChannelNames.temps[i]]),
        ),
    ];
    final gasSeries = [
      LineSeries(
        name: 'Gas',
        color: dark ? _gasDark : _gasLight,
        points: _points(vm.results[ChannelNames.gas]),
      ),
    ];
    final beratSeries = [
      LineSeries(
        name: 'Berat',
        color: _beratColor,
        points: _points(vm.results[ChannelNames.berat]),
      ),
    ];

    // angka utama tiap kartu
    final tempLasts = [
      for (final c in ChannelNames.temps) vm.latest[c],
    ].whereType<double>().toList();
    final tempHero = tempLasts.isEmpty
        ? null
        : tempLasts.reduce((a, b) => a + b) / tempLasts.length;
    final gasHero = vm.latest[ChannelNames.gas];
    final beratHero = vm.latest[ChannelNames.berat];

    // status gas terhadap ambang alert
    final threshold = vm.gasThreshold;
    Widget? gasPill;
    if (gasHero != null && threshold != null) {
      gasPill = gasHero < threshold
          ? const _Pill(label: 'Aman', color: AppTheme.positive, icon: 'check')
          : const _Pill(label: 'Melewati batas', color: AppTheme.negative);
    }

    // perubahan berat dari awal sampai akhir rentang
    Widget? beratPill;
    if (beratSeries.first.points.length >= 2) {
      final d = beratSeries.first.points.last.value - beratSeries.first.points.first.value;
      beratPill = _Pill(
        label: '${d >= 0 ? '+' : '−'}${d.abs().toStringAsFixed(0)} g di rentang ini',
        color: scheme.onSurfaceVariant,
      );
    }

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: vm.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Grafik',
                      style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  FilterIconButton(
                    label: 'Filter waktu',
                    active: !vm.filter.isDefault,
                    onTap: () => _openFilter(context, vm),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (vm.loading && vm.hasData)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: LinearProgressIndicator(),
                ),
              if (vm.error != null) ...[
                ErrorBanner(message: vm.error!, onRetry: vm.load),
                const SizedBox(height: 12),
              ],
              if (vm.loading && !vm.hasData)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (vm.hasData) ...[
                _ChartCard(
                  eyebrow: 'SUHU RATA-RATA',
                  hero: tempHero,
                  vm: vm,
                  series: tempSeries,
                  channels: ChannelNames.temps,
                  unit: '°C',
                  decimals: 1,
                ),
                const SizedBox(height: 12),
                _ChartCard(
                  eyebrow: 'GAS',
                  hero: gasHero,
                  pill: gasPill,
                  vm: vm,
                  series: gasSeries,
                  channels: const [ChannelNames.gas],
                  unit: 'ADC',
                  decimals: 0,
                  threshold: threshold,
                  thresholdLabel: threshold == null
                      ? null
                      : 'Batas alert ${threshold.toStringAsFixed(0)} ADC',
                ),
                const SizedBox(height: 12),
                _ChartCard(
                  eyebrow: 'BERAT ISI BOX',
                  hero: beratHero,
                  pill: beratPill,
                  vm: vm,
                  series: beratSeries,
                  channels: const [ChannelNames.berat],
                  unit: 'g',
                  decimals: 0,
                  footnote: 'Nilai bertahan sampai ada pembacaan baru',
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Label status kecil di kanan atas kartu.
class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color, this.icon});

  final String label;
  final Color color;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            SvgIcon(icon!, size: 14, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: text.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.eyebrow,
    required this.hero,
    required this.vm,
    required this.series,
    required this.channels,
    required this.unit,
    required this.decimals,
    this.pill,
    this.threshold,
    this.thresholdLabel,
    this.footnote,
  });

  final String eyebrow;
  final double? hero;
  final Widget? pill;
  final ChartsViewModel vm;
  final List<LineSeries> series;
  final List<String> channels;
  final String unit;
  final int decimals;
  final double? threshold;
  final String? thresholdLabel;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hasPoints = series.any((s) => s.points.isNotEmpty);
    final single = channels.length == 1;
    final summary = single ? vm.results[channels.first]?.summary : null;
    final muted = text.bodySmall?.copyWith(color: scheme.onSurfaceVariant);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow,
                      style: text.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: fmtValue(hero, decimals: decimals),
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                              letterSpacing: -0.6,
                            ),
                          ),
                          TextSpan(
                            text: ' $unit',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (pill != null) pill!,
            ],
          ),
          const SizedBox(height: 16),
          if (!hasPoints)
            const EmptyState(
              icon: Icons.show_chart_rounded,
              message: 'Belum ada data pada rentang ini',
            )
          else ...[
            MultiLineChart(
              series: series,
              from: vm.from,
              to: vm.to,
              unit: unit,
              decimals: decimals,
              threshold: threshold,
              thresholdLabel: thresholdLabel,
              zoomed: vm.zoomed,
              onZoom: vm.setWindow,
              onResetZoom: vm.resetZoom,
            ),
            const SizedBox(height: 12),
            if (single)
              Text(
                summary == null || summary.count == 0
                    ? 'Rata-rata -- · Min -- · Maks --'
                    : 'Rata-rata ${summary.avg.toStringAsFixed(decimals)} · '
                        'Min ${summary.min.toStringAsFixed(decimals)} · '
                        'Maks ${summary.max.toStringAsFixed(decimals)} $unit',
                style: muted,
              )
            else
              _SummaryTable(
                rows: [
                  for (var i = 0; i < channels.length; i++)
                    _SummaryRow(
                      name: series[i].name,
                      color: series[i].color,
                      summary: vm.results[channels[i]]?.summary,
                    ),
                ],
                decimals: decimals,
              ),
            if (footnote != null) ...[
              const SizedBox(height: 4),
              Text(footnote!, style: muted),
            ],
          ],
        ],
      ),
    );
  }
}

class _SummaryRow {
  const _SummaryRow({required this.name, required this.color, required this.summary});

  final String name;
  final Color? color;
  final StatSummary? summary;
}

/// Ringkasan rata-rata / minimum / maksimum per sensor di bawah grafik.
class _SummaryTable extends StatelessWidget {
  const _SummaryTable({required this.rows, required this.decimals});

  final List<_SummaryRow> rows;
  final int decimals;

  String _v(StatSummary? s, double Function(StatSummary) pick) =>
      (s == null || s.count == 0) ? '--' : pick(s).toStringAsFixed(decimals);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final head = text.labelSmall?.copyWith(color: scheme.onSurfaceVariant);
    final cell = text.bodyMedium?.copyWith(fontWeight: FontWeight.w700);

    Widget numCell(String s, TextStyle? style) => Expanded(
          flex: 3,
          child: Text(s, textAlign: TextAlign.right, style: style),
        );

    return Column(
      children: [
        Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.6)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(flex: 4, child: Text('', style: head)),
            numCell('Rata-rata', head),
            numCell('Min', head),
            numCell('Maks', head),
          ],
        ),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Row(
                    children: [
                      if (r.color != null) ...[
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(color: r.color, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(r.name, style: text.bodyMedium, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
                numCell(_v(r.summary, (s) => s.avg), cell),
                numCell(_v(r.summary, (s) => s.min), cell),
                numCell(_v(r.summary, (s) => s.max), cell),
              ],
            ),
          ),
      ],
    );
  }
}
