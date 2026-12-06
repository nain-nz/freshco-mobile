import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/data/models/product.dart';
import 'package:dashboard/ui/admin/admin_format.dart';
import 'package:dashboard/ui/admin/admin_header.dart';
import 'package:dashboard/ui/admin/admin_product_view_model.dart';
import 'package:dashboard/ui/admin/admin_products_screen.dart' show statusColor;
import 'package:dashboard/ui/widgets/app_widgets.dart';
import 'package:dashboard/ui/widgets/code_dialog.dart';

class AdminProductScreen extends StatelessWidget {
  const AdminProductScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminProductViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final d = vm.detail;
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
                caption: 'Detail produk',
                title: d?.product.serial ?? '',
                onBack: () => context.canPop() ? context.pop() : context.go('/admin'),
                trailing: d == null
                    ? null
                    : StatusPill(
                        label: ProductStatus.label(d.product.status),
                        color: statusColor(d.product.status)),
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
              if (d != null) ...[
                AdminGroup(children: [
                  AdminKv(
                    label: 'Pemilik',
                    value: d.product.ownerUsername ?? 'Belum diklaim',
                    muted: d.product.ownerUsername == null,
                  ),
                  if (d.product.claimedAt != null)
                    AdminKv(label: 'Diklaim', value: fmtDateTime(d.product.claimedAt!)),
                  AdminKv(label: 'Dibuat', value: fmtDateTime(d.product.createdAt)),
                ]),
                const SizedBox(height: 12),
                _Actions(vm: vm, d: d),

                // ---------- pemilik & tagihan: hanya produk yang sudah diklaim ----------
                if (d.product.status != ProductStatus.available) ...[
                const SizedBox(height: 18),
                const SectionHeader(title: 'Pemilik'),
                const SizedBox(height: 8),
                if (d.product.ownerId == null)
                  const AppCard(child: Text('Pemilik tidak ditemukan.'))
                else ...[
                  AdminGroup(children: [
                    InkWell(
                      onTap: () => context.push('/admin/user/${d.product.ownerId}'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(
                          children: [
                            InitialsAvatar(name: d.product.ownerUsername ?? '-', radius: 17),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(d.product.ownerUsername ?? '-',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.bodyMedium
                                          ?.copyWith(fontWeight: FontWeight.w700)),
                                  Text(d.product.ownerEmail ?? '',
                                      maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
                          ],
                        ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  Text('Sentuh nama untuk membuka detail pengguna', style: muted),
                ],

                // ---------- tagihan ----------
                const SizedBox(height: 18),
                const SectionHeader(title: 'Tagihan'),
                const SizedBox(height: 8),
                if (d.order == null)
                  const AppCard(child: Text('Belum ada tagihan.'))
                else ...[
                  Text('Harga produk ${fmtRupiah(d.order!.total)}', style: muted),
                  const SizedBox(height: 8),
                  AdminGroup(children: [
                    for (final p in d.payments)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.title,
                                      style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                                  Text(fmtRupiah(p.amount), style: text.bodyMedium),
                                  if (p.fee > 0 && !p.isSubscription)
                                    Text('termasuk langganan ${fmtRupiah(p.fee)}', style: muted),
                                  Text(
                                    p.isPaid && p.paidAt != null
                                        ? 'Lunas ${kDateTimeShort.format(p.paidAt!)} (${p.methodLabel})'
                                        : 'Jatuh tempo ${kDayMonth.format(p.dueDate)}/${p.dueDate.year}',
                                    style: muted,
                                  ),
                                ],
                              ),
                            ),
                            if (p.isPaid)
                              const StatusPill(label: 'Lunas', color: Colors.green)
                            else
                              FilledButton.tonal(
                                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                                onPressed: vm.busy
                                    ? null
                                    : () async {
                                        final ok = await confirmDialog(
                                          context,
                                          title: 'Terima pembayaran cash?',
                                          message: '${p.title} '
                                              '${fmtRupiah(p.amount)} sudah kamu terima langsung dari owner.',
                                          yes: 'Terima',
                                        );
                                        if (ok) await vm.confirmCash(p);
                                      },
                                child: const Text('Terima cash'),
                              ),
                          ],
                        ),
                      ),
                  ]),
                ],
                ],

                // ---------- hapus (hanya produk yang belum diklaim) ----------
                if (d.product.status == ProductStatus.available) ...[
                  const SizedBox(height: 18),
                  _DeleteCard(vm: vm, d: d),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol aksi sesuai status produk; produk yang sudah dimiliki tidak bisa dihapus.
class _Actions extends StatelessWidget {
  const _Actions({required this.vm, required this.d});

  final AdminProductViewModel vm;
  final AdminProductDetail d;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final status = d.product.status;
    final style = OutlinedButton.styleFrom(minimumSize: const Size(0, 44));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (status == ProductStatus.available)
              OutlinedButton.icon(
                style: style,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reset kode klaim'),
                onPressed: vm.busy
                    ? null
                    : () async {
                        final ok = await confirmDialog(
                          context,
                          title: 'Reset kode klaim?',
                          message: 'Kode lama (stiker lama) tidak berlaku lagi.',
                          yes: 'Reset',
                        );
                        if (!ok) return;
                        final code = await vm.resetClaim();
                        if (code != null && context.mounted) {
                          await showCodeDialog(
                            context,
                            title: 'Kode klaim baru',
                            code: code,
                            note: 'Hanya tampil sekali. Cetak ulang stikernya.',
                          );
                        }
                      },
              ),
            if (status == ProductStatus.active)
              OutlinedButton.icon(
                style: style,
                icon: const Icon(Icons.block_rounded),
                label: const Text('Suspend'),
                onPressed: vm.busy
                    ? null
                    : () async {
                        final ok = await confirmDialog(
                          context,
                          title: 'Suspend produk?',
                          message: 'Pemilik tidak bisa melihat atau mengontrol box.',
                          yes: 'Suspend',
                        );
                        if (ok) await vm.setStatus(ProductStatus.suspended);
                      },
              ),
            if (status == ProductStatus.suspended || status == ProductStatus.pendingPayment)
              OutlinedButton.icon(
                style: style,
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: const Text('Aktifkan'),
                onPressed: vm.busy ? null : () => vm.setStatus(ProductStatus.active),
              ),
          ],
        ),
        if (status != ProductStatus.available) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.lock_outline_rounded, size: 16, color: scheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(child: Text('Produk sudah dimiliki, tidak bisa dihapus.', style: muted)),
            ],
          ),
        ],
      ],
    );
  }
}

/// Kartu merah "Hapus produk" untuk produk yang belum diklaim.
class _DeleteCard extends StatelessWidget {
  const _DeleteCard({required this.vm, required this.d});

  final AdminProductViewModel vm;
  final AdminProductDetail d;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.error.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Hapus produk',
              style: text.titleSmall?.copyWith(color: scheme.error, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            'Produk ini belum diklaim, jadi masih bisa dihapus. '
            'Serial dan kode klaimnya tidak berlaku lagi.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 44),
              foregroundColor: scheme.error,
              side: BorderSide(color: scheme.error.withValues(alpha: 0.6)),
            ),
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Hapus produk'),
            onPressed: vm.busy
                ? null
                : () async {
                    final ok = await confirmDialog(
                      context,
                      title: 'Hapus produk?',
                      message: '${d.product.serial} akan dihapus permanen.',
                      yes: 'Hapus',
                    );
                    if (ok && await vm.delete() && context.mounted) {
                      context.canPop() ? context.pop() : context.go('/admin');
                    }
                  },
          ),
        ],
      ),
    );
  }
}
