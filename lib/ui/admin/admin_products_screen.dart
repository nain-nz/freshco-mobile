import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/data/models/product.dart';
import 'package:dashboard/ui/admin/admin_format.dart';
import 'package:dashboard/ui/admin/admin_products_view_model.dart';
import 'package:dashboard/ui/admin/admin_search_field.dart';
import 'package:dashboard/ui/admin/admin_table.dart';
import 'package:dashboard/ui/widgets/app_dropdown.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';
import 'package:dashboard/ui/widgets/code_dialog.dart';

Color statusColor(String status) {
  switch (status) {
    case ProductStatus.active:
      return Colors.green;
    case ProductStatus.suspended:
      return Colors.red;
    case ProductStatus.pendingPayment:
      return Colors.orange;
    default:
      return Colors.grey;
  }
}

/// Tab Produk: filter status (dropdown) + tombol Tambah produk, pencarian, tabel produk.
class AdminProductsTab extends StatelessWidget {
  const AdminProductsTab({super.key});

  Future<void> _create(BuildContext context) async {
    final vm = context.read<AdminProductsViewModel>();
    final created = await vm.create();
    if (created == null || !context.mounted) return;
    await showCodeDialog(
      context,
      title: 'Produk dibuat',
      subtitle: 'Serial: ${created.serial}\nKode klaim untuk stiker di box:',
      code: created.claimCode,
      note: 'Kode klaim hanya tampil sekali. Catat atau cetak sebagai stiker sekarang. '
          'Kalau hilang sebelum diklaim, buka detail produk lalu tekan Reset kode klaim. '
          'Serial ${created.serial} dimasukkan ke firmware kedua ESP32 (dipakai di topic MQTT).',
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminProductsViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final list = vm.filtered;

    return RefreshIndicator(
      onRefresh: vm.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: AppDropdown<String?>(
                  icon: Icons.filter_list_rounded,
                  value: vm.statusFilter,
                  onChanged: vm.setStatusFilter,
                  items: [
                    AppDropdownItem<String?>(
                        value: null, label: 'Semua status', count: vm.countFor(null)),
                    for (final s in const [
                      ProductStatus.available,
                      ProductStatus.pendingPayment,
                      ProductStatus.active,
                      ProductStatus.suspended,
                    ])
                      AppDropdownItem<String?>(
                          value: s, label: ProductStatus.label(s), count: vm.countFor(s)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 48,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    // tema memberi lebar minimum tak terhingga; di dalam Row harus 0
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: vm.creating ? null : () => _create(context),
                  icon: vm.creating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.add_rounded, size: 20),
                  label: const Text('Tambah produk'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AdminSearchField(hint: 'Cari serial, username, email', onSearch: vm.search),
          const SizedBox(height: 10),
          if (vm.error != null) ...[
            ErrorBanner(message: vm.error!, onRetry: vm.load),
            const SizedBox(height: 10),
          ],
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('${list.length} produk',
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
          ),
          if (vm.loading && vm.products.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (list.isEmpty && vm.error == null)
            EmptyState(
              icon: Icons.inventory_2_outlined,
              message: vm.products.isEmpty
                  ? 'Belum ada produk. Tekan Tambah produk.'
                  : 'Tidak ada produk dengan status ini.',
            )
          else if (list.isNotEmpty)
            AdminTable(
              firstLabel: 'Serial',
              firstWidth: 112,
              columns: const [
                AdminColumn('Pemilik', 150),
                AdminColumn('Status', 175),
                AdminColumn('Tagihan', 80, align: Alignment.centerRight),
              ],
              rows: [
                for (final p in list)
                  AdminRow(
                    onTap: () async {
                      await context.push('/admin/product/${p.id}');
                      if (context.mounted) vm.load();
                    },
                    first: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.serial,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
                        Text(fmtDayMonth(p.createdAt),
                            style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                    cells: [
                      p.ownerUsername == null
                          ? Text('Belum diklaim',
                              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant))
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.ownerUsername!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
                                Text(p.ownerEmail ?? '-',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.labelSmall
                                        ?.copyWith(color: scheme.onSurfaceVariant)),
                              ],
                            ),
                      StatusPill(
                          label: ProductStatus.label(p.status), color: statusColor(p.status)),
                      p.paymentCount > 0
                          ? Text('${p.paidCount}/${p.paymentCount}',
                              style: text.bodySmall?.copyWith(fontWeight: FontWeight.w700))
                          : Text('–', style: text.bodySmall),
                    ],
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
