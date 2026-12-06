import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/ui/register/register_view_model.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';
import 'package:dashboard/ui/widgets/auth_layout.dart';
import 'package:dashboard/ui/widgets/profile_fields.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  DateTime? _birthDate;
  bool _obscure = true;

  @override
  void dispose() {
    _username.dispose();
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final ok = await context
        .read<RegisterViewModel>()
        .register(
          _username.text,
          _email.text,
          _password.text,
          phone: _phone.text,
          birthDate: _birthDate!,
          address: _address.text,
        );
    if (ok && mounted) {
      context.go('/verify-email?email=${Uri.encodeQueryComponent(_email.text.trim())}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RegisterViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return AuthLayout(
      formKey: _formKey,
      title: 'Buat akun',
      children: [
        Text(
          'Daftar untuk memantau box makananmu',
          textAlign: TextAlign.center,
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        if (vm.error != null) ...[
          ErrorBanner(message: vm.error!),
          const SizedBox(height: 16),
        ],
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
        const SizedBox(height: 14),
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            hintText: 'Email',
            prefixIcon: FieldIcon('mail'),
          ),
          validator: (v) {
            final s = v?.trim() ?? '';
            if (s.isEmpty) return 'Email wajib diisi';
            if (!s.contains('@')) return 'Format email tidak valid';
            return null;
          },
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _password,
          obscureText: _obscure,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            hintText: 'Password (minimal 6 karakter)',
            prefixIcon: const FieldIcon('lock'),
            suffixIcon: IconButton(
              icon: Icon(_obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
          validator: (v) =>
              (v == null || v.length < 6) ? 'Password minimal 6 karakter' : null,
        ),
        const SizedBox(height: 14),
        ProfileFields(
          phone: _phone,
          address: _address,
          birthDate: _birthDate,
          onBirthDate: (d) => setState(() => _birthDate = d),
        ),
        const SizedBox(height: 24),
        AuthButton(
          label: 'Daftar',
          loading: vm.loading,
          onPressed: _submit,
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Sudah punya akun?',
                style: text.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            TextButton(
              onPressed: () => context.go('/login'),
              child: const Text('Masuk'),
            ),
          ],
        ),
      ],
    );
  }
}
