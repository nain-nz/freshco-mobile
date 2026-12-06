import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/core/theme.dart';
import 'package:dashboard/data/models/product.dart';
import 'package:dashboard/ui/billing/billing_view_model.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';

/// Hari keterlambatan (0 = belum telat / jatuh tempo hari ini), dihitung per tanggal.
int _daysLate(DateTime due) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final dueDay = DateTime(due.year, due.month, due.day);
  final d = today.difference(dueDay).inDays;
  return d > 0 ? d : 0;
}

String _fmtDue(DateTime d) => '${kDayMonth.format(d)}/${d.year}';

/// Telat = belum lunas, bukan pembayaran produk (seq 0), dan sudah lewat tanggal jatuh tempo.
bool _isOverdue(PaymentItem p) => !p.isPaid && p.seq > 0 && _daysLate(p.dueDate) > 0;

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  static const int _tabSchedule = 0;
  static const int _tabHistory = 1;

  int _tab = _tabSchedule;

  /// Membuka halaman QRIS; setelah kembali, tagihan dimuat ulang (mungkin sudah lunas).
  Future<void> _pay(PaymentItem item) async {
    final vm = context.read<BillingViewModel>();
    await context.push('/qris', extra: item);
    if (mounted) await vm.load();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BillingViewModel>();
    final b = vm.billing;
    final o = b?.order;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tagihan'),
        // Tombol back hanya kalau produk sudah aktif (belum aktif = terkunci di halaman ini).
        leading: vm.unlocked
            ? IconButton(
                tooltip: 'Kembali',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => context.canPop() ? context.pop() : context.go('/dashboard'),
              )
            : null,
        automaticallyImplyLeading: false,
        actions: [
          if (!vm.unlocked)
            IconButton(
              tooltip: 'Keluar',
              icon: const SvgIcon('log-out'),
              onPressed: () async {
                await vm.logout();
                if (context.mounted) context.go('/login');
              },
            ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: vm.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              if (vm.loading && b == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (vm.error != null) ...[
                ErrorBanner(message: vm.error!, onRetry: vm.load),
                const SizedBox(height: 16),
              ],
              if (b != null && o != null) ...[
                _Summary(billing: b),
                const SizedBox(height: 16),
                if (!vm.unlocked) ...[
                  _Notice(status: b.productStatus),
                  const SizedBox(height: 16),
                ],
                _BillingTabs(index: _tab, onChanged: (i) => setState(() => _tab = i)),
                const SizedBox(height: 16),
                if (_tab == _tabSchedule)
                  ..._scheduleTab(vm, b)
                else
                  ..._historyTab(b),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ===================== tab Jadwal =====================
  List<Widget> _scheduleTab(BillingViewModel vm, Billing b) {
    final next = vm.next;
    if (next == null) {
      return const [
        EmptyState(icon: Icons.check_circle_outline_rounded, message: 'Semua tagihan sudah lunas'),
      ];
    }
    final later = b.payments.where((p) => !p.isPaid && p.id != next.id).toList();
    return [
      _NextCard(item: next, onPay: () => _pay(next)),
      if (later.isNotEmpty) ...[
        const SizedBox(height: 20),
        const SectionHeader(title: 'Tagihan selanjutnya'),
        const SizedBox(height: 10),
        _PaymentList(items: later),
      ],
    ];
  }

  // ===================== tab Riwayat =====================
  List<Widget> _historyTab(Billing b) {
    final paid = b.payments.where((p) => p.isPaid).toList()
      ..sort((a, c) => (c.paidAt ?? c.dueDate).compareTo(a.paidAt ?? a.dueDate));
    if (paid.isEmpty) {
      return const [
        EmptyState(icon: Icons.receipt_long_rounded, message: 'Belum ada pembayaran'),
      ];
    }
    return [_PaymentList(items: paid)];
  }
}

// ===================== ringkasan =====================

class _Summary extends StatelessWidget {
  const _Summary({required this.billing});

  final Billing billing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final o = billing.order!;
    final suspended = billing.productStatus == ProductStatus.suspended;
    final bg = suspended ? scheme.errorContainer : scheme.primaryContainer;
    final fg = suspended ? scheme.onErrorContainer : scheme.onPrimaryContainer;
    final bar = suspended ? scheme.error : scheme.primary;
    final paid = billing.paidTotal;
    final remaining = (o.total - paid).clamp(0, o.total).toInt();
    final progress = o.total == 0 ? 0.0 : (paid / o.total).clamp(0.0, 1.0).toDouble();
    final statusColor = billing.productStatus == ProductStatus.active
        ? AppTheme.positive
        : suspended
            ? AppTheme.negative
            : AppTheme.warning;

    return AppCard(
      color: bg,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusPill(label: 'Bayar langsung', color: scheme.primary, showDot: false),
              const Spacer(),
              StatusPill(label: ProductStatus.label(billing.productStatus), color: statusColor),
            ],
          ),
          const SizedBox(height: 16),
          Text('Sisa tagihan produk',
              style: text.labelLarge?.copyWith(color: fg.withValues(alpha: 0.75))),
          const SizedBox(height: 2),
          Text(
            remaining == 0 ? 'Lunas' : fmtRupiah(remaining),
            style: text.headlineLarge?.copyWith(
              color: fg,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              color: bar,
              backgroundColor: scheme.surface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Terbayar ${fmtRupiah(paid)}',
                  style: text.bodySmall?.copyWith(color: fg, fontWeight: FontWeight.w600)),
              Text('dari ${fmtRupiah(o.total)}',
                  style: text.bodySmall?.copyWith(color: fg, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final suspended = status == ProductStatus.suspended;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          SvgIcon('lock', color: scheme.onSecondaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              suspended
                  ? 'Produk ditangguhkan karena ada tagihan yang telat. '
                      'Lunasi tagihan yang jatuh tempo untuk membukanya kembali.'
                  : 'Produk aktif setelah pembayaran lunas. Selama itu data dan kontrol box terkunci.',
              style: TextStyle(color: scheme.onSecondaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

// ===================== tab Jadwal | Riwayat =====================

/// Tab Jadwal | Riwayat (gaya sama dengan tab di halaman Profil).
class _BillingTabs extends StatelessWidget {
  const _BillingTabs({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const List<(String, String)> _items = <(String, String)>[
    ('Jadwal', 'calendar'),
    ('Riwayat', 'receipt-text'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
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
                  onTap: () => onChanged(i),
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: i == index ? scheme.primary : Colors.transparent,
                          width: 3,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgIcon(
                          _items[i].$2,
                          size: 18,
                          color: i == index ? scheme.primary : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          _items[i].$1,
                          style: text.labelLarge?.copyWith(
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
    );
  }
}

// ===================== tagihan berikutnya =====================

class _NextCard extends StatelessWidget {
  const _NextCard({required this.item, required this.onPay});

  final PaymentItem item;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final daysLate = _daysLate(item.dueDate);
    final overdue = _isOverdue(item);
    final failed = item.status == 'expired' || item.status == 'failed';

    final Color color = (overdue || failed) ? AppTheme.negative : AppTheme.warning;
    final String pill = overdue ? 'Telat' : (failed ? item.statusLabel() : 'Belum bayar');
    final String due = overdue
        ? 'Telat $daysLate hari · sejak ${kDayMonth.format(item.dueDate)}'
        : (daysLate == 0 && !item.dueDate.isAfter(DateTime.now())
            ? 'Jatuh tempo hari ini'
            : 'Jatuh tempo ${_fmtDue(item.dueDate)}');
    final String label = item.title;

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(overdue ? 'Tagihan tertunggak' : 'Tagihan berikutnya',
                        style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(due,
                        style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              StatusPill(label: pill, color: color),
            ],
          ),
          // Rincian hanya untuk tagihan lama yang menggabungkan cicilan + langganan; selain itu satu baris.
          if (item.fee > 0 && !item.isSubscription) ...[
            const SizedBox(height: 12),
            Divider(color: scheme.outlineVariant),
            _Line(icon: 'receipt-text', label: label, value: item.base),
            _Line(icon: 'rotate-ccw', label: 'Langganan bulanan', value: item.fee),
          ] else ...[
            const SizedBox(height: 12),
            Divider(color: scheme.outlineVariant),
            _Line(
              icon: item.isSubscription ? 'rotate-ccw' : 'receipt-text',
              label: label,
              value: item.amount,
            ),
          ],
          Divider(color: scheme.outlineVariant),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total bayar',
                    style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                Text(
                  fmtRupiah(item.amount),
                  style: text.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            icon: SvgIcon('qr-code', color: scheme.onPrimary),
            onPressed: onPay,
            label: const Text('Bayar dengan QRIS'),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SvgIcon('info', size: 16, color: scheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Bayar cash? Serahkan ke admin. Setelah admin mengonfirmasi, tarik layar '
                  'ke bawah untuk memuat ulang.',
                  style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Satu baris rincian: ikon, label, nominal.
class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.label, required this.value});

  final String icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SvgIcon(icon, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(label,
                style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
          ),
          Text(fmtRupiah(value),
              style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// ===================== daftar tagihan =====================

class _PaymentList extends StatelessWidget {
  const _PaymentList({required this.items});

  final List<PaymentItem> items;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(),
            _PaymentRow(item: items[i]),
          ],
        ],
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.item});

  final PaymentItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final overdue = _isOverdue(item);
    final failed = !item.isPaid && (item.status == 'expired' || item.status == 'failed');

    final Color color = item.isPaid
        ? AppTheme.positive
        : (overdue || failed)
            ? AppTheme.negative
            : scheme.onSurfaceVariant;
    final String icon =
        item.isPaid ? 'check' : (item.isSubscription ? 'rotate-ccw' : 'clock');

    final String sub = item.isPaid && item.paidAt != null
        ? 'Dibayar ${kDateTimeShort.format(item.paidAt!)}'
            '${item.method == null ? '' : ' · ${item.methodLabel}'}'
        : overdue
            ? 'Jatuh tempo ${kDayMonth.format(item.dueDate)} · telat'
            : 'Jatuh tempo ${kDayMonth.format(item.dueDate)}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Center(child: SvgIcon(icon, size: 18, color: color)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title,
                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(
                    color: overdue || failed ? AppTheme.negative : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(fmtRupiah(item.amount),
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              if (item.isPaid)
                const StatusPill(label: 'Lunas', color: AppTheme.positive, showDot: false)
              else if (overdue)
                const StatusPill(label: 'Telat', color: AppTheme.negative, showDot: false)
              else if (item.fee > 0 && !item.isSubscription)
                Text('+ langganan',
                    style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
            ],
          ),
        ],
      ),
    );
  }
}
