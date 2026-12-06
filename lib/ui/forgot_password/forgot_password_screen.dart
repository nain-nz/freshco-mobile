import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/ui/forgot_password/forgot_password_view_model.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';
import 'package:dashboard/ui/widgets/auth_layout.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final email = _email.text.trim();
    final ok = await context.read<ForgotPasswordViewModel>().submit(email);
    if (ok && mounted) {
      context.go('/reset-password?email=${Uri.encodeQueryComponent(email)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ForgotPasswordViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return AuthLayout(
      formKey: _formKey,
      title: 'Lupa password',
      onBack: () => context.go('/login'),
      children: [
        Text(
          'Masukkan email akunmu. Kami kirim kode 6 digit untuk mengatur ulang password.',
          textAlign: TextAlign.center,
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        if (vm.error != null) ...[
          ErrorBanner(message: vm.error!),
          const SizedBox(height: 16),
        ],
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _submit(),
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
        const SizedBox(height: 24),
        AuthButton(
          label: 'Kirim kode',
          loading: vm.loading,
          onPressed: _submit,
        ),
      ],
    );
  }
}
