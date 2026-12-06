import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/ui/alerts/alert_style.dart';
import 'package:dashboard/ui/alerts/alerts_view_model.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';

/// Filter Notifikasi (bottom sheet). Setiap checkbox langsung menyaring daftar di
/// belakangnya, jadi tidak ada tombol Terapkan; ditutup dengan tombol X.
class AlertFilterSheet extends StatelessWidget {
  const AlertFilterSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AlertsViewModel>();
    final text = Theme.of(context).textTheme;
    final brightness = Theme.of(context).brightness;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Filter',
                    style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const SvgIcon('x', size: 20),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _Section(
              label: 'Komponen',
              children: [
                for (final g in kFilterGroups)
                  _CheckRow(
                    label: alertGroupLabel(g),
                    dot: alertAccent(g, brightness),
                    count: vm.countOf(g),
                    value: vm.groups.contains(g),
                    onChanged: (v) => vm.toggleGroup(g, v),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _Section(
              label: 'Status',
              children: [
                _CheckRow(
                  label: 'Hanya yang belum dibaca',
                  count: vm.unreadCount,
                  value: vm.onlyUnread,
                  onChanged: vm.setOnlyUnread,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: text.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 4),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.label,
    required this.count,
    required this.value,
    required this.onChanged,
    this.dot,
  });

  final String label;
  final int count;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => onChanged(!value),
      child: SizedBox(
        height: 46,
        child: Row(
          children: [
            Checkbox(
              value: value,
              onChanged: (v) => onChanged(v ?? false),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            if (dot != null) ...[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
            ] else
              const SizedBox(width: 4),
            Expanded(child: Text(label, style: const TextStyle(fontSize: 15))),
            Text(
              '$count',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}
