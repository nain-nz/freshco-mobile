import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/core/constants.dart';
import 'package:dashboard/data/models/user.dart';
import 'package:dashboard/ui/admin/admin_format.dart';
import 'package:dashboard/ui/profile/profile_view_model.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';
import 'package:dashboard/ui/widgets/profile_fields.dart';

/// Halaman Profil: header logo + nama aplikasi, lalu tab Profil | Edit | Password.
/// Dibuka dari menu akun (ikon profil di Dashboard dan Setting).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const int _tabProfile = 0;
  static const int _tabEdit = 1;
  static const int _tabPassword = 2;

  int _tab = _tabProfile;

  final _editKey = GlobalKey<FormState>();
  final _passKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _currentPw = TextEditingController();
  final _newPw = TextEditingController();
  DateTime? _birth;
  String? _editError;
  bool _hideCurrent = true;
  bool _hideNew = true;

  @override
  void initState() {
    super.initState();
    _fillFromUser(context.read<ProfileViewModel>().user);
  }

  @override
  void dispose() {
    _username.dispose();
    _phone.dispose();
    _address.dispose();
    _currentPw.dispose();
    _newPw.dispose();
    super.dispose();
  }

  void _fillFromUser(User? u) {
    _username.text = u?.username ?? '';
    _phone.text = u?.phone ?? '';
    _address.text = u?.address ?? '';
    _birth = u?.birthDate;
    _editError = null;
  }

  void _toast(String message, {bool error = false}) {
    if (!mounted) return;
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: error ? scheme.error : null,
      ));
  }

  Future<void> _pickBirth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birth ?? DateTime(now.year - 20, now.month, now.day),
      firstDate: DateTime(1920),
      lastDate: now,
      helpText: 'Tanggal lahir',
    );
    if (picked != null) setState(() => _birth = picked);
  }

  void _cancelEdit() {
    FocusScope.of(context).unfocus();
    setState(() {
      _fillFromUser(context.read<ProfileViewModel>().user);
      _tab = _tabProfile;
    });
  }

  Future<void> _saveProfile() async {
    if (!_editKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final vm = context.read<ProfileViewModel>();
    final err = await vm.updateProfile(
      username: _username.text,
      phone: _phone.text,
      birthDate: formatApiDate(_birth!),
      address: _address.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() => _editError = err);
      return;
    }
    setState(() {
      _fillFromUser(vm.user);
      _tab = _tabProfile;
    });
    _toast('Profil disimpan');
  }

  Future<void> _savePassword() async {
    if (!_passKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final r = await context
        .read<ProfileViewModel>()
        .changePassword(_currentPw.text, _newPw.text);
    if (!mounted) return;
    if (!r.ok) {
      _toast(r.message, error: true);
      return;
    }
    _currentPw.clear();
    _newPw.clear();
    setState(() => _tab = _tabProfile);
    _toast(r.message);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ---------- header: logo + nama aplikasi ----------
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Kembali',
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () =>
                        context.canPop() ? context.pop() : context.go('/dashboard'),
                  ),
                  const AppLogo(size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      AppConstants.appName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
            // ---------- tab Profil | Edit | Password ----------
            _ProfileTabs(index: _tab, onChanged: (i) => setState(() => _tab = i)),
            Expanded(
              child: IndexedStack(
                index: _tab,
                children: [
                  _buildProfileTab(vm.user),
                  _buildEditTab(vm),
                  _buildPasswordTab(vm),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _tab == _tabEdit
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border(
                  top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: vm.saving ? null : _cancelEdit,
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: vm.saving ? null : _saveProfile,
                          child: vm.saving
                              ? const ButtonSpinner()
                              : const Text('Simpan'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : null,
    );
  }

  // ===================== tab Profil =====================
  Widget _buildProfileTab(User? u) {
    final scheme = Theme.of(context).colorScheme;
    final rows = <(String, String, String)>[
      ('user', 'Username', u?.username ?? '-'),
      ('mail', 'Email', u?.email ?? '-'),
      ('phone', 'Nomor HP', _orDash(u?.phone)),
      ('calendar', 'Tanggal lahir', u?.birthDate == null ? '-' : fmtDate(u!.birthDate!)),
      ('map', 'Alamat', _orDash(u?.address)),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      children: [
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) Divider(color: scheme.outlineVariant.withValues(alpha: 0.4)),
                _InfoRow(icon: rows[i].$1, label: rows[i].$2, value: rows[i].$3),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _orDash(String? s) => (s == null || s.trim().isEmpty) ? '-' : s;

  // ===================== tab Edit =====================
  Widget _buildEditTab(ProfileViewModel vm) {
    final u = vm.user;
    return Form(
      key: _editKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        children: [
          if (_editError != null) ...[
            ErrorBanner(message: _editError!),
            const SizedBox(height: 16),
          ],
          _Labeled(
            'Username',
            TextFormField(
              controller: _username,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Username',
                prefixIcon: FieldIcon('user'),
              ),
              validator: (v) {
                final s = v?.trim() ?? '';
                if (s.length < 3) return 'Username minimal 3 karakter';
                if (s.length > 50) return 'Username maksimal 50 karakter';
                return null;
              },
            ),
          ),
          _Labeled(
            'Email',
            TextFormField(
              key: ValueKey('email-${u?.email}'),
              initialValue: u?.email ?? '',
              enabled: false,
              decoration: const InputDecoration(
                prefixIcon: FieldIcon('mail'),
                suffixIcon: FieldIcon('lock'),
                helperText: 'Email tidak dapat diubah.',
              ),
            ),
          ),
          _Labeled(
            'Nomor HP',
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              inputFormatters: [phoneInputFormatter],
              maxLength: 20,
              decoration: const InputDecoration(
                hintText: 'Nomor HP',
                counterText: '',
                prefixIcon: FieldIcon('phone'),
              ),
              validator: validatePhone,
            ),
          ),
          _Labeled('Tanggal lahir', _buildBirthField(u)),
          _Labeled(
            'Alamat lengkap',
            TextFormField(
              controller: _address,
              keyboardType: TextInputType.streetAddress,
              textCapitalization: TextCapitalization.words,
              minLines: 2,
              maxLines: 3,
              maxLength: 255,
              decoration: const InputDecoration(
                hintText: 'Alamat lengkap',
                counterText: '',
                // Ikon rata atas, sejajar dengan baris pertama teks.
                prefixIcon: Align(
                  alignment: Alignment.topCenter,
                  widthFactor: 1.0,
                  heightFactor: 1.0,
                  child: Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: SvgIcon('map', size: 22),
                  ),
                ),
              ),
              validator: validateAddress,
            ),
          ),
        ],
      ),
    );
  }

  /// Tanggal lahir: terkunci (abu-abu, bergembok) selama masa tunggu 7 hari sejak
  /// perubahan terakhir; selain itu bisa dipilih lewat pemilih tanggal.
  Widget _buildBirthField(User? u) {
    final scheme = Theme.of(context).colorScheme;
    final locked = u?.birthDateLocked ?? false;
    final until = u?.birthDateLockedUntil;
    String? helper;
    if (locked && until != null) {
      helper = 'Baru bisa diubah lagi pada ${fmtDate(until)}.';
    } else if (u?.birthDate != null) {
      helper = 'Setelah diubah, tanggal lahir baru bisa diubah lagi setelah 7 hari.';
    }
    return FormField<DateTime>(
      initialValue: _birth,
      validator: (_) => _birth == null ? 'Tanggal lahir wajib diisi' : null,
      builder: (state) => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: locked ? null : _pickBirth,
        child: InputDecorator(
          decoration: InputDecoration(
            hintText: 'Tanggal lahir',
            prefixIcon: const FieldIcon('calendar'),
            suffixIcon: locked ? const FieldIcon('lock') : null,
            helperText: helper,
            helperMaxLines: 2,
            errorText: state.errorText,
            enabled: !locked,
          ),
          isEmpty: _birth == null,
          child: Text(
            _birth == null ? '' : fmtDate(_birth!),
            style: locked
                ? TextStyle(color: scheme.onSurface.withValues(alpha: 0.5))
                : null,
          ),
        ),
      ),
    );
  }

  // ===================== tab Password =====================
  Widget _buildPasswordTab(ProfileViewModel vm) {
    return Form(
      key: _passKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
        children: [
          _Labeled(
            'Password saat ini',
            TextFormField(
              controller: _currentPw,
              obscureText: _hideCurrent,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                hintText: 'Password saat ini',
                prefixIcon: const FieldIcon('lock'),
                suffixIcon: IconButton(
                  icon: Icon(_hideCurrent
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _hideCurrent = !_hideCurrent),
                ),
              ),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Password saat ini wajib diisi' : null,
            ),
          ),
          _Labeled(
            'Password baru',
            TextFormField(
              controller: _newPw,
              obscureText: _hideNew,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _savePassword(),
              decoration: InputDecoration(
                hintText: 'Minimal 6 karakter',
                prefixIcon: const FieldIcon('lock'),
                suffixIcon: IconButton(
                  icon: Icon(_hideNew
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _hideNew = !_hideNew),
                ),
              ),
              validator: (v) =>
                  (v == null || v.length < 6) ? 'Password minimal 6 karakter' : null,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: vm.saving ? null : _savePassword,
            child: vm.saving ? const ButtonSpinner() : const Text('Simpan password'),
          ),
        ],
      ),
    );
  }
}

/// Tab Profil | Edit | Password (garis bawah pada tab aktif).
class _ProfileTabs extends StatelessWidget {
  const _ProfileTabs({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const List<(String, String)> _items = <(String, String)>[
    ('Profil', 'user'),
    ('Edit', 'pencil'),
    ('Password', 'lock'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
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

/// Satu baris data di tab Profil: ikon, label kecil, nilai.
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

  final String icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(child: SvgIcon(icon, size: 19, color: scheme.primary)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                const SizedBox(height: 2),
                Text(value,
                    style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Label kecil di atas field + jarak ke field berikutnya.
class _Labeled extends StatelessWidget {
  const _Labeled(this.label, this.child);

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 6),
            child: Text(label,
                style: text.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
          ),
          child,
        ],
      ),
    );
  }
}
