import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:dashboard/ui/qris/qris_view_model.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';

class QrisScreen extends StatelessWidget {
  const QrisScreen({super.key});

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _back(BuildContext context) =>
      context.canPop() ? context.pop() : context.go('/billing');

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<QrisViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final q = vm.qris;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bayar dengan QRIS'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => _back(context),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            if (vm.loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 60),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (!vm.loading && vm.error != null) ...[
              ErrorBanner(message: vm.error!, onRetry: vm.start),
            ],
            if (!vm.loading && q != null) ...[
              Text(
                vm.item.title,
                textAlign: TextAlign.center,
                style: text.titleMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 4),
              Text(
                fmtRupiah(q.amount),
                textAlign: TextAlign.center,
                style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              if (vm.paid)
                _PaidView(onDone: () => _back(context))
              else if (vm.expired)
                _ExpiredView(onRenew: vm.start)
              else ...[
                // QR selalu hitam di atas putih supaya bisa dipindai di tema gelap juga.
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: QrImageView(
                      data: q.qrString,
                      version: QrVersions.auto,
                      size: 240,
                      backgroundColor: Colors.white,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: Colors.black,
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                AppCard(
                  child: Column(
                    children: [
                      Text('Berlaku sampai ${kDateTimeShort.format(q.expiresAt)}',
                          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                      const SizedBox(height: 4),
                      Text(
                        vm.remainingLabel,
                        style: text.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Pembayaran dicek otomatis. Jangan tutup halaman ini setelah membayar.',
                        textAlign: TextAlign.center,
                        style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text('Salin link QR'),
                  onPressed: () async {
                    await vm.copyQr();
                    if (context.mounted) _toast(context, 'Link QR disalin');
                  },
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: vm.checking
                      ? null
                      : () async {
                          final msg = await vm.checkStatus();
                          if (msg != null && context.mounted) _toast(context, msg);
                        },
                  child: vm.checking ? const ButtonSpinner() : const Text('Cek status'),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _PaidView extends StatelessWidget {
  const _PaidView({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        const SizedBox(height: 12),
        const Icon(Icons.check_circle_rounded, size: 96, color: Colors.green),
        const SizedBox(height: 12),
        Text('Pembayaran diterima',
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 24),
        FilledButton(onPressed: onDone, child: const Text('Kembali ke tagihan')),
      ],
    );
  }
}

class _ExpiredView extends StatelessWidget {
  const _ExpiredView({required this.onRenew});

  final VoidCallback onRenew;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        const SizedBox(height: 12),
        Icon(Icons.timer_off_rounded, size: 80, color: scheme.error),
        const SizedBox(height: 12),
        Text('QR kedaluwarsa',
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(
          'QR ini sudah tidak bisa dibayar. Buat QR baru untuk melanjutkan.',
          textAlign: TextAlign.center,
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: onRenew, child: const Text('Buat QR baru')),
      ],
    );
  }
}
