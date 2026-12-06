import 'package:flutter/material.dart';

import 'package:dashboard/core/app_prefs.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';
import 'package:dashboard/ui/widgets/theme_segment.dart';

/// Biru yang sama dengan kotak selamat datang di Dashboard user.
const Color kAdminBrand = Color(0xFF1D6BFF);
const Color kAdminBrandLight = Color(0xFF0A84FF);

/// Kotak header admin (gaya sama dengan header Dashboard user). Di kanan ada
/// tombol menu (titik tiga) berisi tema dan keluar, bukan logo profil.
class AdminHeader extends StatelessWidget {
  const AdminHeader({
    super.key,
    required this.username,
    required this.email,
    required this.onLogout,
  });

  final String username;
  final String email;
  
  /// Dipanggil saat Keluar dipilih di menu. Konfirmasi ditangani pemanggil.
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 14, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[kAdminBrand, kAdminBrandLight],
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Panel admin',
                    style: text.bodyMedium
                        ?.copyWith(color: Colors.white, fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(
                  username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.headlineSmall
                      ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: Colors.white)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            tooltip: 'Menu',
            offset: const Offset(0, 52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            onSelected: (v) {
              if (v == 'logout') onLogout();
            },
            itemBuilder: (ctx) => <PopupMenuEntry<String>>[
              // enabled: false supaya menu tidak menutup saat tema dipilih
              // (pemilih di dalamnya tetap bisa disentuh).
              PopupMenuItem<String>(
                enabled: false,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: SizedBox(
                  width: 256,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                        child: Text(
                          'Tema',
                          style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: Theme.of(ctx).colorScheme.onSurface,
                              ),
                        ),
                      ),
                      ValueListenableBuilder<ThemeMode>(
                        valueListenable: AppPrefs.instance.themeMode,
                        builder: (_, mode, __) => ThemeSegment(
                          mode: mode,
                          onChanged: AppPrefs.instance.setThemeMode,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    SvgIcon('log-out', size: 20, color: Theme.of(ctx).colorScheme.error),
                    const SizedBox(width: 12),
                    Text('Keluar',
                        style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
                  ],
                ),
              ),
            ],
            child: Container(
              width: 46,
              height: 46,
              decoration:
                  const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const Center(
                child: SvgIcon('ellipsis-vertical', size: 22, color: kAdminBrand),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bilah atas halaman detail admin: tombol kembali, keterangan kecil, dan judul.
class AdminDetailBar extends StatelessWidget {
  const AdminDetailBar({
    super.key,
    required this.caption,
    required this.onBack,
    this.title,
    this.trailing,
  });

  final String caption;
  final String? title;
  final Widget? trailing;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        IconBadgeButton(icon: Icons.arrow_back_rounded, onTap: onBack),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(caption.toUpperCase(),
                  style: text.labelSmall
                      ?.copyWith(color: scheme.onSurfaceVariant, letterSpacing: 1)),
              if (title != null)
                Text(title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Baris "label ........ nilai" di dalam kartu detail.
class AdminKv extends StatelessWidget {
  const AdminKv({super.key, required this.label, this.value, this.child, this.muted = false});

  final String label;
  final String? value;
  final Widget? child;

  /// Nilai kosong ("Belum diisi") ditampilkan pudar.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(label,
                style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: child ??
                  Text(
                    value ?? '',
                    textAlign: TextAlign.right,
                    style: text.bodyMedium?.copyWith(
                      fontWeight: muted ? FontWeight.w400 : FontWeight.w600,
                      color: muted ? scheme.onSurfaceVariant : null,
                      height: 1.35,
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu berisi beberapa baris dengan garis pemisah tipis.
class AdminGroup extends StatelessWidget {
  const AdminGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.5)),
            children[i],
          ],
        ],
      ),
    );
  }
}
