import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/core/app_prefs.dart';
import 'package:dashboard/data/models/product.dart';
import 'package:dashboard/data/models/setting.dart';
import 'package:dashboard/ui/settings/settings_view_model.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';
import 'package:dashboard/ui/widgets/outline_toggle.dart';
import 'package:dashboard/ui/widgets/theme_segment.dart';

/// Biru header (sama dengan kotak selamat datang di Dashboard).
const Color _brand = Color(0xFF1D6BFF);
const Color _brandLight = Color(0xFF0A84FF);

String _fmt(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

/// Halaman Setting. Tidak ada tombol Simpan: toggle langsung dikirim saat disentuh,
/// isian angka dikirim saat selesai diisi. Pesan hanya muncul kalau gagal.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    // jangan memanggil load() langsung di initState: notifyListeners() di tengah
    // proses build memicu error '!_dirty'. Tunda sampai frame pertama selesai.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SettingsViewModel>().load();
    });
  }

  void _toast(ActionResult r) {
    if (!mounted || !r.shouldNotify) return;
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(r.message),
        backgroundColor: r.ok ? null : scheme.error,
      ));
  }

  /// Kirim perubahan; popup hanya kalau gagal (atau berhasil dengan catatan).
  Future<void> _apply(Future<ActionResult> Function(SettingsViewModel vm) call) async {
    final r = await call(context.read<SettingsViewModel>());
    _toast(r);
  }

  Future<bool> _commitNumber(Future<ActionResult> Function(SettingsViewModel vm) call) async {
    final r = await call(context.read<SettingsViewModel>());
    _toast(r);
    return r.ok;
  }

  /// Mematikan fan hanya boleh kalau Peltier sudah mati (sisi panas Peltier butuh
  /// didinginkan fan). Kalau Peltier masih menyala, tampilkan popup dan batalkan.
  Future<void> _onFanToggle(bool turnOn, AppSettings current) async {
    if (!turnOn && current.peltierEnabled) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.warning_amber_rounded),
          title: const Text('Matikan Peltier dulu'),
          content: const Text(
            'Fan tidak bisa dimatikan selagi Peltier menyala, karena sisi panas '
            'Peltier bisa terlalu panas. Matikan Peltier terlebih dahulu, lalu '
            'matikan fan.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Mengerti'),
            ),
          ],
        ),
      );
      return;
    }
    await _apply((vm) => vm.update(fanEnabled: turnOn));
  }

  Future<void> _onAccountMenu(String v) async {
    final vm = context.read<SettingsViewModel>();
    switch (v) {
      case 'profile':
        await context.push('/profile');
        vm.refreshAccount(); // username di header bisa berubah
      case 'logout':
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
        if (ok != true) return;
        await vm.logout();
        if (mounted) context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SettingsViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final st = vm.settings;
    final product = vm.product;
    final saved = st;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            _AccountHeader(
              name: vm.user?.username ?? '-',
              email: vm.user?.email ?? '',
              unread: vm.unreadCount,
              onBell: () => context.push('/alerts').then((_) => vm.refreshUnread()),
              onMenu: _onAccountMenu,
            ),

            // ---------- produk ----------
            if (product != null) ...[
              const _GroupTitle('Produk'),
              _Card(
                children: [
                  _SettingRow(
                    icon: 'package',
                    tint: scheme.primary,
                    title: product.serial,
                    subtitle: 'Kamu pemilik produk ini',
                    trailing: StatusPill(
                      label: ProductStatus.label(product.status),
                      color: product.isActive ? Colors.green : Colors.orange,
                    ),
                  ),
                  _SettingRow(
                    icon: 'receipt-text',
                    tint: const Color(0xFFB45309),
                    title: 'Tagihan',
                    trailing: SvgIcon('chevron-right', size: 20, color: scheme.onSurfaceVariant),
                    onTap: () => context.push('/billing'),
                  ),
                ],
              ),
            ],

            if (vm.loading && st == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              ),

            if (vm.error != null) ...[
              const SizedBox(height: 16),
              ErrorBanner(message: vm.error!, onRetry: vm.load),
            ],

            // ---------- kontrol box ----------
            if (saved != null) ...[
              const _GroupTitle('Kontrol box'),
              _Card(
                children: [
                  _SettingRow(
                    icon: 'snowflake',
                    tint: const Color(0xFF2A78D6),
                    title: 'Peltier',
                    subtitle: 'Pendingin box',
                    value: saved.peltierEnabled,
                    onChanged: (v) => _apply((vm) => vm.update(peltierEnabled: v)),
                  ),
                  _SettingRow(
                    icon: 'fan',
                    tint: const Color(0xFF1BAF7A),
                    title: 'Fan',
                    subtitle: 'Kipas sirkulasi udara',
                    value: saved.fanEnabled,
                    onChanged: (v) => _onFanToggle(v, saved),
                  ),
                ],
              ),

              // ---------- alert ----------
              const _GroupTitle('Alert'),
              _Card(
                children: [
                  _SettingRow(
                    icon: 'thermometer',
                    tint: const Color(0xFFEB6834),
                    title: 'Alert suhu',
                    subtitle: 'Suhu rata-rata melewati batas suhu',
                    value: saved.alertTempEnabled,
                    onChanged: (v) => _apply((vm) => vm.update(alertTempEnabled: v)),
                  ),
                  _NumberRow(
                    label: 'Batas suhu',
                    hint: 'Rentang 1 – 60',
                    unit: '°C',
                    value: saved.tempThresholdC,
                    enabled: saved.alertTempEnabled,
                    validate: (v) => (v < 1 || v > 60) ? 'Harus 1 – 60' : null,
                    onCommit: (v) => _commitNumber((vm) => vm.update(tempThresholdC: v)),
                  ),
                  _SettingRow(
                    icon: 'flame',
                    tint: const Color(0xFF6250D6),
                    title: 'Alert gas',
                    subtitle: 'Nilai ADC gas melewati ambang',
                    value: saved.alertGasEnabled,
                    onChanged: (v) => _apply((vm) => vm.update(alertGasEnabled: v)),
                  ),
                  _NumberRow(
                    label: 'Ambang gas',
                    hint: 'Rentang 1 – 4095',
                    unit: 'ADC',
                    value: saved.gasThreshold,
                    enabled: saved.alertGasEnabled,
                    validate: (v) => (v < 1 || v > 4095) ? 'Harus 1 – 4095' : null,
                    onCommit: (v) => _commitNumber((vm) => vm.update(gasThreshold: v)),
                  ),
                  _SettingRow(
                    icon: 'scale',
                    tint: const Color(0xFF008300),
                    title: 'Alert berat berkurang',
                    subtitle: 'Ada yang mengambil isi box',
                    value: saved.alertWeightDownEnabled,
                    onChanged: (v) => _apply((vm) => vm.update(alertWeightDownEnabled: v)),
                  ),
                  _SettingRow(
                    icon: 'scale',
                    tint: const Color(0xFF008300),
                    title: 'Alert berat bertambah',
                    subtitle: 'Ada yang menambah isi box',
                    value: saved.alertWeightUpEnabled,
                    onChanged: (v) => _apply((vm) => vm.update(alertWeightUpEnabled: v)),
                  ),
                  _NumberRow(
                    label: 'Toleransi berat',
                    hint: vm.live.berat == null
                        ? 'Sensor: belum ada data'
                        : 'Berat sensor sekarang: ${_fmt(vm.live.berat!)} g',
                    unit: 'g',
                    value: saved.weightToleranceG,
                    enabled: saved.alertWeightDownEnabled || saved.alertWeightUpEnabled,
                    validate: (v) => v < 0 ? 'Tidak boleh negatif' : null,
                    onCommit: (v) => _commitNumber((vm) => vm.update(weightToleranceG: v)),
                  ),
                ],
              ),
            ],

            // ---------- tampilan (disimpan di HP) ----------
            const _GroupTitle('Tampilan'),
            _Card(
              children: [
                ValueListenableBuilder<ThemeMode>(
                  valueListenable: AppPrefs.instance.themeMode,
                  builder: (context, mode, _) => Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tema',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 10),
                        ThemeSegment(
                          mode: mode,
                          onChanged: AppPrefs.instance.setThemeMode,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header akun (sama seperti kotak selamat datang di Dashboard)
// ---------------------------------------------------------------------------

class _AccountHeader extends StatelessWidget {
  const _AccountHeader({
    required this.name,
    required this.email,
    required this.unread,
    required this.onBell,
    required this.onMenu,
  });

  final String name;
  final String email;
  final int unread;
  final VoidCallback onBell;
  final ValueChanged<String> onMenu;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 14, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[_brand, _brandLight],
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Setting',
                  style: text.bodyMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(color: Colors.white),
                ),
              ],
            ),
          ),
          // lonceng
          Semantics(
            button: true,
            label: 'Notifikasi',
            child: InkWell(
              onTap: onBell,
              customBorder: const CircleBorder(),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const SvgIcon('bell', size: 26, color: Colors.white),
                    if (unread > 0)
                      Positioned(
                        top: -1,
                        right: -1,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF4D4F),
                            shape: BoxShape.circle,
                            border: Border.all(color: _brand, width: 1.5),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          // avatar + menu akun
          PopupMenuButton<String>(
            tooltip: 'Akun',
            offset: const Offset(0, 52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            onSelected: onMenu,
            itemBuilder: (_) => <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(email, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: 'profile',
                child: _MenuRow('user', 'Profil'),
              ),
              const PopupMenuDivider(),
              PopupMenuItem<String>(
                value: 'logout',
                child: _MenuRow(
                  'log-out',
                  'Keluar',
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
            child: Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const Center(
                child: SvgIcon('user', size: 26, color: Color(0xFF6B7FD7)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.label, {this.color});

  final String icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SvgIcon(icon, size: 20, color: color),
        const SizedBox(width: 12),
        Text(label, style: TextStyle(color: color)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Kelompok, kartu, baris
// ---------------------------------------------------------------------------

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 22, 6, 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
      ),
    );
  }
}

/// Kartu berisi baris-baris yang dipisah garis tipis. Bentuk membulat memotong riak sentuh.
class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: scheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Baris dengan ikon berwarna, judul, keterangan, dan kontrol di kanan. Kalau diberi
/// [value] + [onChanged], di kanan tampil toggle dan seluruh baris bisa disentuh.
class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.tint,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.value,
    this.onChanged,
  });

  final String icon;
  final Color tint;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool? value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final isToggle = value != null && onChanged != null;

    return InkWell(
      onTap: isToggle ? () => onChanged!(!value!) : onTap,
      // baris toggle: tanpa riak/sorot biru (di Chrome terlihat seperti kilatan)
      splashFactory: isToggle ? NoSplash.splashFactory : null,
      splashColor: isToggle ? Colors.transparent : null,
      highlightColor: isToggle ? Colors.transparent : null,
      hoverColor: isToggle ? Colors.transparent : null,
      focusColor: isToggle ? Colors.transparent : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 62),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(child: SvgIcon(icon, size: 19, color: tint)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isToggle)
                OutlineToggle(value: value!, onChanged: onChanged)
              else if (trailing != null)
                trailing!,
            ],
          ),
        ),
      ),
    );
  }
}

/// Baris isian angka: label dan keterangan di kiri, kotak angka dengan satuan di kanan.
/// Disimpan saat menekan Selesai atau saat keluar dari isian. Angka tidak valid ditandai
/// merah dan tidak dikirim; saat keluar dari isian nilainya kembali ke yang tersimpan.
class _NumberRow extends StatefulWidget {
  const _NumberRow({
    required this.label,
    required this.hint,
    required this.unit,
    required this.value,
    required this.validate,
    required this.onCommit,
    this.enabled = true,
  });

  final String label;
  final String hint;
  final String unit;

  /// Nilai tersimpan.
  final double value;
  final bool enabled;

  /// Pesan kesalahan untuk angka [v], atau null kalau valid.
  final String? Function(double v) validate;

  /// Mengirim [v]; true = berhasil.
  final Future<bool> Function(double v) onCommit;

  @override
  State<_NumberRow> createState() => _NumberRowState();
}

class _NumberRowState extends State<_NumberRow> {
  late final TextEditingController _ctrl = TextEditingController(text: _fmt(widget.value));
  final FocusNode _focus = FocusNode();
  String? _error;
  bool _committing = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus) {
        // sentuh isian = seluruh angka terpilih, jadi langsung bisa ditimpa/dihapus
        _ctrl.selection = TextSelection(baseOffset: 0, extentOffset: _ctrl.text.length);
      } else {
        _commit(leaving: true);
      }
    });
  }

  @override
  void didUpdateWidget(covariant _NumberRow old) {
    super.didUpdateWidget(old);
    // nilai tersimpan berubah dari luar (dimuat ulang / dikembalikan): ikuti, kecuali sedang diketik
    if (old.value != widget.value && !_focus.hasFocus) {
      _ctrl.text = _fmt(widget.value);
      _error = null;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  double? _parse() => double.tryParse(_ctrl.text.trim().replaceAll(',', '.'));

  String? _check() {
    final v = _parse();
    if (v == null) return 'Isi angka yang valid';
    return widget.validate(v);
  }

  // Saat mengetik/menghapus jangan tampilkan galat dulu (mis. menghapus "8" lalu
  // mengetik "10" tidak boleh langsung merah). Cukup hapus galat lama; validasi
  // dilakukan saat Selesai ditekan atau saat keluar dari isian.
  void _onChanged(String _) {
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _commit({bool leaving = false}) async {
    if (!mounted || _committing) return;
    final err = _check();
    if (err != null) {
      if (leaving) {
        // keluar dengan isian tidak valid: kembali ke nilai tersimpan
        setState(() {
          _error = null;
          _ctrl.text = _fmt(widget.value);
        });
      } else {
        setState(() => _error = err);
      }
      return;
    }
    final v = _parse()!;
    setState(() => _error = null);
    if ((v - widget.value).abs() < 1e-9) return;
    _committing = true;
    final ok = await widget.onCommit(v);
    _committing = false;
    if (!ok && mounted) _ctrl.text = _fmt(widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hasError = _error != null;

    // Gaya sama dengan form login (isi abu tipis, border berubah saat fokus).
    // Kalau angka tidak valid, border jadi merah.
    final errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: scheme.error, width: 1.4),
    );
    final box = SizedBox(
      width: 112,
      child: TextField(
        controller: _ctrl,
        focusNode: _focus,
        enabled: widget.enabled,
        textAlign: TextAlign.end,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.done,
        inputFormatters: [
          // angka dengan paling banyak satu pemisah desimal; boleh dikosongkan
          FilteringTextInputFormatter.allow(RegExp(r'^[0-9]*[.,]?[0-9]*$')),
        ],
        onChanged: _onChanged,
        // melepas fokus memicu penyimpanan (lihat listener di initState)
        onSubmitted: (_) {
          final err = _check();
          if (err != null) {
            setState(() => _error = err); // tetap di isian, tampilkan galat
          } else {
            _focus.unfocus();
          }
        },
        style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          suffixText: widget.unit,
          suffixStyle: text.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
          enabledBorder: hasError ? errorBorder : null,
          focusedBorder: hasError ? errorBorder : null,
        ),
      ),
    );

    return Opacity(
      opacity: widget.enabled ? 1 : 0.42,
      child: Padding(
        // 16 + 38 (ikon) + 12 = sejajar dengan judul baris lain
        padding: const EdgeInsets.fromLTRB(66, 10, 16, 10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.label,
                      style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                    ),
                    Text(
                      _error ?? widget.hint,
                      style: text.bodySmall?.copyWith(
                        color: hasError ? scheme.error : scheme.onSurfaceVariant,
                        fontWeight: hasError ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              box,
            ],
          ),
        ),
      ),
    );
  }
}
