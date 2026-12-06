import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/ui/admin/admin_header.dart';
import 'package:dashboard/ui/admin/admin_products_screen.dart';
import 'package:dashboard/ui/admin/admin_products_view_model.dart';
import 'package:dashboard/ui/admin/admin_users_screen.dart';

/// Halaman utama admin: header (kotak biru + tombol menu) dan dua tab,
/// Produk dan Pengguna. Tiap tab menyimpan state-nya sendiri.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminProductsViewModel>();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: AdminHeader(
                username: vm.adminName,
                email: vm.adminEmail,
                onLogout: () async {
                  if (!await _confirmLogout(context)) return;
                  await vm.logout();
                  if (context.mounted) context.go('/login');
                },
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _index,
                children: const [AdminProductsTab(), AdminUsersTab()],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _AdminNav(
        index: _index,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}

/// Dialog "Keluar?" (teks sama dengan halaman Setting user).
Future<bool> _confirmLogout(BuildContext context) async {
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

class _AdminNav extends StatelessWidget {
  const _AdminNav({required this.index, required this.onTap});

  final int index;
  final ValueChanged<int> onTap;

  static const _items = <(String, IconData)>[
    ('Produk', Icons.inventory_2_outlined),
    ('Pengguna', Icons.group_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: Container(
          height: 66,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    label: _items[i].$1,
                    child: InkWell(
                      onTap: () => onTap(i),
                      borderRadius: BorderRadius.circular(22),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: i == index
                              ? scheme.primary.withValues(alpha: 0.12)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(_items[i].$2,
                                size: 22,
                                color: i == index ? scheme.primary : scheme.onSurfaceVariant),
                            const SizedBox(height: 3),
                            Text(
                              _items[i].$1,
                              style: text.labelSmall?.copyWith(
                                fontSize: 11,
                                fontWeight: i == index ? FontWeight.w700 : FontWeight.w600,
                                color: i == index ? scheme.primary : scheme.onSurfaceVariant,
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
    );
  }
}
