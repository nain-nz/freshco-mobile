import 'package:flutter/material.dart';

import 'package:dashboard/core/app_prefs.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';
import 'package:dashboard/ui/widgets/theme_segment.dart';

/// Menu admin (bottom sheet): pilihan tema dan Keluar. Mengembalikan true kalau
/// pengguna menekan Keluar, null kalau sheet ditutup. Konfirmasi keluar ditangani
/// oleh [confirmAdminLogout].
Future<bool?> showAdminMenuSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _AdminMenuSheet(),
  );
}

/// Dialog "Keluar?" (teks sama dengan halaman Setting user).
Future<bool> confirmAdminLogout(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Keluar?'),
      content: const Text('Kamu harus login lagi untuk memakai aplikasi.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Keluar'),
        ),
      ],
    ),
  );
  return ok == true;
}

class _AdminMenuSheet extends StatelessWidget {
  const _AdminMenuSheet();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
              child: Text('Tema',
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            ),
            ValueListenableBuilder<ThemeMode>(
              valueListenable: AppPrefs.instance.themeMode,
              builder: (_, mode, __) => ThemeSegment(
                mode: mode,
                onChanged: AppPrefs.instance.setThemeMode,
              ),
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.5)),
            InkWell(
              onTap: () => Navigator.pop(context, true),
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 16),
                child: Row(
                  children: [
                    SvgIcon('log-out', size: 20, color: scheme.error),
                    const SizedBox(width: 12),
                    Text('Keluar',
                        style: text.bodyLarge?.copyWith(
                            color: scheme.error, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
