import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/data/models/alert.dart';
import 'package:dashboard/ui/alerts/alert_filter_sheet.dart';
import 'package:dashboard/ui/alerts/alert_style.dart';
import 'package:dashboard/ui/alerts/alerts_view_model.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';
import 'package:dashboard/ui/widgets/filter_icon_button.dart';

/// Halaman Notifikasi: daftar dikelompokkan per hari, filter (komponen + belum
/// dibaca), dan mode hapus (checkbox di kanan, tombol Batal/Hapus di bawah).
class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  Future<void> _openFilter(BuildContext context) {
    final vm = context.read<AlertsViewModel>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => ChangeNotifierProvider<AlertsViewModel>.value(
        value: vm,
        child: const AlertFilterSheet(),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final vm = context.read<AlertsViewModel>();
    final n = vm.selected.length;
    if (n == 0) return;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus $n notifikasi?'),
        content: const Text('Notifikasi yang dihapus tidak bisa dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final deleted = await vm.deleteSelected();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            deleted != null
                ? '$deleted notifikasi dihapus'
                : (vm.deleteError ?? 'Gagal menghapus notifikasi'),
          ),
        ),
      );
  }

  PreferredSizeWidget _normalBar(BuildContext context, AlertsViewModel vm) {
    final scheme = Theme.of(context).colorScheme;
    return AppBar(
      title: const Text('Notifikasi'),
      actions: [
        FilterIconButton(
          active: vm.filterActive,
          onTap: () => _openFilter(context),
        ),
        const SizedBox(width: 8),
        _SquareButton(
          svg: 'trash',
          label: 'Hapus notifikasi',
          color: scheme.error,
          onTap: vm.alerts.isEmpty ? null : () => vm.startSelecting(),
        ),
        const SizedBox(width: 16),
      ],
    );
  }

  PreferredSizeWidget _selectBar(BuildContext context, AlertsViewModel vm) {
    return AppBar(
      leading: IconButton(
        tooltip: 'Batal',
        icon: const SvgIcon('x'),
        onPressed: vm.deleting ? null : vm.cancelSelecting,
      ),
      title: Text('${vm.selected.length} dipilih'),
      actions: [
        FilledButton.tonal(
          onPressed: (vm.visible.isEmpty || vm.deleting) ? null : vm.toggleSelectAll,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 38),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text(vm.allVisibleSelected ? 'Batal pilih' : 'Pilih semua'),
        ),
        const SizedBox(width: 16),
      ],
    );
  }

  Widget _subHeader(BuildContext context, AlertsViewModel vm) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    if (vm.alerts.isEmpty) return const SizedBox.shrink();

    if (vm.selecting) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Pilih notifikasi yang ingin dihapus',
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      );
    }

    final unread = vm.unreadCount;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: unread > 0
                ? Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$unread',
                          style: TextStyle(
                            color: scheme.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const TextSpan(text: ' belum dibaca'),
                      ],
                    ),
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  )
                : Text(
                    'Semua sudah dibaca',
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
          ),
          if (unread > 0)
            FilledButton.tonalIcon(
              onPressed: vm.acknowledgeAll,
              icon: const SvgIcon('check-check', size: 18),
              label: const Text('Tandai semua dibaca'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 38),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }

  Widget _list(BuildContext context, AlertsViewModel vm) {
    if (vm.loading && vm.alerts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final visible = vm.visible;
    final now = DateTime.now();
    final children = <Widget>[];

    if (vm.error != null) {
      children
        ..add(ErrorBanner(message: vm.error!, onRetry: vm.load))
        ..add(const SizedBox(height: 12));
    }
    if (vm.alerts.isEmpty && vm.error == null) {
      children.add(const EmptyState(
        icon: Icons.notifications_off_outlined,
        message: 'Belum ada notifikasi. Semua aman.',
      ));
    } else if (visible.isEmpty && vm.alerts.isNotEmpty) {
      children
        ..add(const EmptyState(
          icon: Icons.filter_alt_off_outlined,
          message: 'Tidak ada notifikasi pada filter ini',
        ))
        ..add(Center(
          child: TextButton(
            onPressed: vm.resetFilter,
            child: const Text('Atur ulang filter'),
          ),
        ));
    }

    String? lastDay;
    for (final a in visible) {
      final day = alertDayLabel(a.time, now);
      if (day != lastDay) {
        children.add(_DayHeader(label: day));
        lastDay = day;
      }
      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _AlertTile(
            alert: a,
            now: now,
            selecting: vm.selecting,
            selected: vm.selected.contains(a.id),
            onTap: () => vm.selecting ? vm.toggleSelected(a) : vm.acknowledge(a),
            onLongPress: vm.selecting ? null : () => vm.startSelecting(a),
          ),
        ),
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: children,
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AlertsViewModel>();

    return PopScope(
      // Saat mode hapus, tombol kembali hanya keluar dari mode itu.
      canPop: !vm.selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !vm.deleting) vm.cancelSelecting();
      },
      child: Scaffold(
        appBar: vm.selecting ? _selectBar(context, vm) : _normalBar(context, vm),
        body: Column(
          children: [
            _subHeader(context, vm),
            Expanded(
              child: RefreshIndicator(
                onRefresh: vm.load,
                child: _list(context, vm),
              ),
            ),
          ],
        ),
        bottomNavigationBar: vm.selecting
            ? _DeleteBar(
                count: vm.selected.length,
                deleting: vm.deleting,
                onCancel: vm.cancelSelecting,
                onDelete: () => _confirmDelete(context),
              )
            : null,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bagian kecil
// ---------------------------------------------------------------------------

/// Tombol ikon persegi membulat (ukuran sama dengan [FilterIconButton]).
class _SquareButton extends StatelessWidget {
  const _SquareButton({
    required this.svg,
    required this.label,
    required this.onTap,
    this.color,
  });

  final String svg;
  final String label;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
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
            child: SvgIcon(svg, size: 22, color: color ?? scheme.onSurface),
          ),
        ),
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 14, 2, 9),
      child: Row(
        children: [
          Text(
            label.toUpperCase(),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
          ),
          const SizedBox(width: 10),
          const Expanded(child: Divider()),
        ],
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({
    required this.alert,
    required this.now,
    required this.selecting,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final Alert alert;
  final DateTime now;
  final bool selecting;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final accent = alertAccent(alert.group, Theme.of(context).brightness);
    final unread = !alert.acknowledged;
    final valueText = alertValueText(alert);

    final bg = unread ? accent.withValues(alpha: 0.08) : scheme.surfaceContainerLow;
    final border = selected
        ? scheme.primary
        : unread
            ? accent.withValues(alpha: 0.30)
            : scheme.outlineVariant.withValues(alpha: 0.6);

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: border, width: selected ? 1.6 : 1),
        ),
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: unread ? 0.15 : 0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: SvgIcon(
                    alertIconName(alert.group),
                    size: 22,
                    color: unread ? accent : accent.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              alert.label,
                              style: text.titleSmall?.copyWith(
                                fontWeight: unread ? FontWeight.w800 : FontWeight.w500,
                                color: unread ? scheme.onSurface : scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              alertTimeLabel(alert.time, now),
                              style: text.labelSmall?.copyWith(
                                color: unread ? scheme.onSurface : scheme.onSurfaceVariant,
                                fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (unread && !selecting) ...[
                            const SizedBox(width: 6),
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: scheme.error,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              alertChannelLabel(alert),
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ),
                          if (valueText.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: unread
                                    ? accent.withValues(alpha: 0.14)
                                    : scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                valueText,
                                style: text.labelMedium?.copyWith(
                                  color: unread ? accent : scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                if (selecting) ...[
                  const SizedBox(width: 8),
                  Checkbox(
                    value: selected,
                    onChanged: (_) => onTap(),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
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

class _DeleteBar extends StatelessWidget {
  const _DeleteBar({
    required this.count,
    required this.deleting,
    required this.onCancel,
    required this.onDelete,
  });

  final int count;
  final bool deleting;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: OutlinedButton(
                    onPressed: deleting ? null : onCancel,
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: FilledButton.icon(
                    onPressed: (count == 0 || deleting) ? null : onDelete,
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.error,
                      foregroundColor: scheme.onError,
                    ),
                    icon: deleting
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: scheme.onError,
                            ),
                          )
                        : const SvgIcon('trash', size: 20),
                    label: Text(count == 0 ? 'Hapus' : 'Hapus ($count)'),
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
