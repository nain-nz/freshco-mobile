import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/core/constants.dart';
import 'package:dashboard/core/time_range.dart';
import 'package:dashboard/data/models/reading.dart';
import 'package:dashboard/data/services/api_service.dart';
import 'package:dashboard/ui/history/history_view_model.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';
import 'package:dashboard/ui/widgets/filter_icon_button.dart';
import 'package:dashboard/ui/widgets/time_filter_sheet.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _toTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _export() async {
    final vm = context.read<HistoryViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      await vm.exportCsv();
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('Gagal mengekspor CSV')));
    }
  }

  Future<void> _openFilter() async {
    final vm = context.read<HistoryViewModel>();
    final result = await showHistoryFilterSheet(
      context,
      initial: vm.filter,
      channels: vm.channels,
    );
    if (result == null) return;
    vm.applyFilter(result.time, result.channels);
    _toTop();
  }

  Future<void> _goTo(int page) async {
    final vm = context.read<HistoryViewModel>();
    _toTop();
    await vm.goToPage(page);
  }

  Future<void> _jump() async {
    final vm = context.read<HistoryViewModel>();
    if (vm.pageCount <= 1) return;
    final target = await showDialog<int>(
      context: context,
      builder: (_) => _JumpDialog(current: vm.page + 1, pageCount: vm.pageCount),
    );
    if (target != null) await _goTo(target - 1);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HistoryViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final componentLabel = vm.allChannels
        ? 'Semua sensor'
        : vm.channels.length == 1
            ? ChannelNames.label(vm.channels.first)
            : '${vm.channels.length} sensor';

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            _toTop();
            await vm.refresh();
          },
          child: SingleChildScrollView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Riwayat',
                        style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    _ExportButton(
                      busy: vm.exporting,
                      onTap: (vm.exporting || vm.total == 0) ? null : _export,
                    ),
                    const SizedBox(width: 8),
                    FilterIconButton(
                      active: vm.filterActive,
                      onTap: _openFilter,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _InfoChip(label: componentLabel),
                    _InfoChip(label: vm.filter.summary()),
                  ],
                ),
                const SizedBox(height: 14),
                if (vm.loading && vm.rows.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: LinearProgressIndicator(),
                  ),
                if (vm.error != null) ...[
                  ErrorBanner(message: vm.error!, onRetry: vm.refresh),
                  const SizedBox(height: 12),
                ],
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${vm.total} baris',
                        style: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                    _LegendDot(color: scheme.primary, label: 'Berubah'),
                    const SizedBox(width: 12),
                    _LegendDot(color: scheme.outline, label: 'Sebelumnya'),
                  ],
                ),
                const SizedBox(height: 8),
                if (vm.loading && vm.rows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (vm.rows.isEmpty)
                  const EmptyState(
                    icon: Icons.inbox_outlined,
                    message: 'Tidak ada data pada filter ini',
                  )
                else ...[
                  _HistoryTable(rows: vm.rows, columns: vm.columns),
                  const SizedBox(height: 14),
                  _PageBar(
                    page: vm.page,
                    pageCount: vm.pageCount,
                    firstRow: vm.firstRow,
                    lastRow: vm.lastRow,
                    total: vm.total,
                    onPrev: (vm.hasPrev && !vm.loading) ? () => _goTo(vm.page - 1) : null,
                    onNext: (vm.hasNext && !vm.loading) ? () => _goTo(vm.page + 1) : null,
                    onJump: vm.loading ? null : _jump,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tabel
// ---------------------------------------------------------------------------

String _shortName(String channel) {
  switch (channel) {
    case ChannelNames.suhuAtas:
      return 'Atas';
    case ChannelNames.suhuKiri:
      return 'Kiri';
    case ChannelNames.suhuKanan:
      return 'Kanan';
    case ChannelNames.suhuBawah:
      return 'Bawah';
    default:
      return ChannelNames.label(channel);
  }
}

String _formatValue(String channel, double? v) {
  if (v == null) return '–';
  final decimals = (channel == ChannelNames.gas || channel == ChannelNames.berat) ? 0 : 2;
  return v.toStringAsFixed(decimals);
}

/// Satu baris per waktu, sensor jadi kolom. Kolom Waktu menempel di kiri; kalau kolom
/// sensor tidak muat, bagian kanan bisa digeser ke samping. Angka yang berubah pada
/// waktu itu berwarna utama dan tebal, nilai lama yang dibawa berwarna abu-abu.
class _HistoryTable extends StatelessWidget {
  const _HistoryTable({required this.rows, required this.columns});

  final List<HistoryRow> rows;
  final List<String> columns;

  static const double _timeW = 86;
  static const double _headH = 54;
  static const double _rowH = 56;
  static const double _minCol = 58;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final headStyle = text.labelMedium?.copyWith(
      fontWeight: FontWeight.w800,
      color: scheme.onSecondaryContainer,
    );
    final unitStyle = text.labelSmall?.copyWith(
      fontWeight: FontWeight.w500,
      color: scheme.onSecondaryContainer.withValues(alpha: 0.8),
    );
    final rowDecoration = BoxDecoration(
      color: scheme.surfaceContainerLow,
      border: Border(
        bottom: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      ),
    );

    return LayoutBuilder(
      builder: (context, c) {
        final colW = math.max(_minCol, (c.maxWidth - _timeW) / columns.length);

        final timeColumn = Column(
          children: [
            Container(
              height: _headH,
              color: scheme.secondaryContainer,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.only(left: 14),
              child: Text('Waktu', style: headStyle),
            ),
            for (final r in rows)
              Container(
                height: _rowH,
                decoration: rowDecoration,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 14),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fmtClockSec(r.time),
                      style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      fmtDateShort(r.time),
                      style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
          ],
        );

        final valueColumns = Column(
          children: [
            Container(
              height: _headH,
              color: scheme.secondaryContainer,
              child: Row(
                children: [
                  for (final ch in columns)
                    SizedBox(
                      width: colW,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(_shortName(ch), style: headStyle),
                            Text(ChannelNames.unit(ch), style: unitStyle),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            for (final r in rows)
              Container(
                height: _rowH,
                decoration: rowDecoration,
                child: Row(
                  children: [
                    for (final ch in columns)
                      SizedBox(
                        width: colW,
                        child: _ValueCell(
                          text: _formatValue(ch, r.cells[ch]?.value),
                          changed: r.cells[ch]?.changed ?? false,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );

        return ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: _timeW, child: timeColumn),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(width: colW * columns.length, child: valueColumns),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ValueCell extends StatelessWidget {
  const _ValueCell({required this.text, required this.changed});

  final String text;
  final bool changed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: changed ? FontWeight.w700 : FontWeight.w400,
                color: changed
                    ? scheme.primary
                    : scheme.onSurfaceVariant.withValues(alpha: 0.75),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bagian kecil
// ---------------------------------------------------------------------------

class _ExportButton extends StatelessWidget {
  const _ExportButton({required this.busy, required this.onTap});

  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: 'Export CSV',
      child: Opacity(
        opacity: onTap == null && !busy ? 0.45 : 1,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
            ),
            alignment: Alignment.center,
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.file_download_outlined, size: 22),
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: scheme.onPrimaryContainer,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Paging: panah sebelumnya/berikutnya, "Hal X dari Y" (sentuh untuk lompat halaman).
class _PageBar extends StatelessWidget {
  const _PageBar({
    required this.page,
    required this.pageCount,
    required this.firstRow,
    required this.lastRow,
    required this.total,
    required this.onPrev,
    required this.onNext,
    required this.onJump,
  });

  final int page;
  final int pageCount;
  final int firstRow;
  final int lastRow;
  final int total;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final VoidCallback? onJump;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        IconButton.outlined(
          onPressed: onPrev,
          tooltip: 'Halaman sebelumnya',
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: pageCount > 1 ? onJump : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  Text(
                    'Hal ${page + 1} dari $pageCount',
                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '$firstRow–$lastRow dari $total baris',
                    style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton.outlined(
          onPressed: onNext,
          tooltip: 'Halaman berikutnya',
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

class _JumpDialog extends StatefulWidget {
  const _JumpDialog({required this.current, required this.pageCount});

  final int current;
  final int pageCount;

  @override
  State<_JumpDialog> createState() => _JumpDialogState();
}

class _JumpDialogState extends State<_JumpDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: '${widget.current}');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  int? get _value {
    final v = int.tryParse(_ctrl.text);
    if (v == null || v < 1 || v > widget.pageCount) return null;
    return v;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Lompat ke halaman'),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) {
          final v = _value;
          if (v != null) Navigator.of(context).pop(v);
        },
        decoration: InputDecoration(
          hintText: 'Angka 1–${widget.pageCount}',
          errorText: _value == null ? 'Masukkan angka 1–${widget.pageCount}' : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _value == null ? null : () => Navigator.of(context).pop(_value),
          child: const Text('Buka'),
        ),
      ],
    );
  }
}
