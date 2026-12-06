import 'package:flutter/material.dart';

import 'package:dashboard/ui/widgets/app_widgets.dart';

/// Pilihan tema tiga segmen berlabel: Terang, Gelap, Sistem.
class ThemeSegment extends StatelessWidget {
  const ThemeSegment({required this.mode, required this.onChanged});

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    Widget item(ThemeMode m, String icon, String label) {
      final on = m == mode;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(m),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 40,
            decoration: BoxDecoration(
              color: on ? scheme.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              boxShadow: on
                  ? <BoxShadow>[
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 3,
                        offset: const Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgIcon(
                  icon,
                  size: 17,
                  color: on ? scheme.onSurface : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: text.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: on ? scheme.onSurface : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          item(ThemeMode.light, 'sun', 'Terang'),
          const SizedBox(width: 4),
          item(ThemeMode.dark, 'moon', 'Gelap'),
          const SizedBox(width: 4),
          item(ThemeMode.system, 'monitor', 'Sistem'),
        ],
      ),
    );
  }
}
