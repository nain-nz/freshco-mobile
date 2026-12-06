import 'package:flutter/material.dart';

import 'package:dashboard/ui/widgets/app_widgets.dart';

/// Tombol ikon filter (corong); titik kecil muncul saat filter bukan default.
/// Dipakai Grafik dan Riwayat supaya tampilannya sama persis.
class FilterIconButton extends StatelessWidget {
  const FilterIconButton({
    super.key,
    required this.active,
    required this.onTap,
    this.label = 'Filter',
  });

  final bool active;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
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
          child: Stack(
            alignment: Alignment.center,
            children: [
              const SvgIcon('funnel', size: 22),
              if (active)
                Positioned(
                  top: 9,
                  right: 9,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: scheme.surfaceContainerLow, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
