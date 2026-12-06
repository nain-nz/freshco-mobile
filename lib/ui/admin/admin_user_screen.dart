import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/data/models/product.dart';
import 'package:dashboard/ui/admin/admin_format.dart';
import 'package:dashboard/ui/admin/admin_header.dart';
import 'package:dashboard/ui/admin/admin_products_screen.dart' show statusColor;
import 'package:dashboard/ui/admin/admin_user_view_model.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';

/// Detail satu pengguna: data diri (HP, tanggal lahir, alamat) dan produknya.
class AdminUserScreen extends StatelessWidget {
  const AdminUserScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminUserViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final d = vm.detail;
    final u = d?.user;
    final muted = text.bodySmall?.copyWith(color: scheme.onSurfaceVariant);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: vm.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              AdminDetailBar(
                caption: 'Detail pengguna',
                onBack: () => context.canPop() ? context.pop() : context.go('/admin'),
              ),
              const SizedBox(height: 14),
              if (vm.error != null) ...[
                ErrorBanner(message: vm.error!, onRetry: vm.load),
                const SizedBox(height: 14),
              ],
              if (vm.loading && d == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (u != null) ...[
                Row(
                  children: [
                    InitialsAvatar(name: u.username, radius: 27),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(u.username,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                          Text(u.email, style: muted),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                AdminGroup(children: [
                  AdminKv(
                    label: 'No. HP',
                    value: (u.phone ?? '').isEmpty ? 'Belum diisi' : u.phone,
                    muted: (u.phone ?? '').isEmpty,
                  ),
                  AdminKv(
                    label: 'Tgl lahir',
                    value: u.birthDate == null ? 'Belum diisi' : fmtBirth(u.birthDate!),
                    muted: u.birthDate == null,
                  ),
                  AdminKv(
                    label: 'Alamat',
                    value: (u.address ?? '').isEmpty ? 'Belum diisi' : u.address,
                    muted: (u.address ?? '').isEmpty,
                  ),
                  AdminKv(
                    label: 'Terdaftar',
                    value: u.createdAt == null ? '-' : fmtDateTime(u.createdAt!),
                  ),
                  AdminKv(
                    label: 'Email',
                    child: u.emailVerified
                        ? const StatusPill(label: 'Terverifikasi', color: Colors.green)
                        : const StatusPill(label: 'Belum verifikasi', color: Colors.orange),
                  ),
                ]),
                const SizedBox(height: 18),
                const SectionHeader(title: 'Produk'),
                const SizedBox(height: 8),
                if (d!.products.isEmpty)
                  const AppCard(child: Text('Belum punya produk.'))
                else
                  AdminGroup(children: [
                    for (final p in d.products)
                      InkWell(
                        onTap: () => context.push('/admin/product/${p.id}'),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p.serial,
                                        style: text.bodyMedium
                                            ?.copyWith(fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                              StatusPill(
                                  label: ProductStatus.label(p.status),
                                  color: statusColor(p.status)),
                              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
                            ],
                          ),
                        ),
                      ),
                  ]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
