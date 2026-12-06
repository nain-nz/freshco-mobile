import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/ui/reset_password/reset_password_view_model.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';
import 'package:dashboard/ui/widgets/auth_layout.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final ok = await context
        .read<ResetPasswordViewModel>()
        .submit(_code.text, _password.text);
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password berhasil diubah, silakan masuk')),
      );
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ResetPasswordViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return AuthLayout(
      formKey: _formKey,
      title: 'Atur password baru',
      onBack: () => context.go('/forgot-password'),
      children: [
        Text(
          'Masukkan kode 6 digit yang dikirim ke ${vm.email}, lalu password barumu.',
          textAlign: TextAlign.center,
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        if (vm.error != null) ...[
          ErrorBanner(message: vm.error!),
          const SizedBox(height: 16),
        ],
        if (vm.info != null) ...[
          Text(vm.info!, style: text.bodyMedium?.copyWith(color: scheme.primary)),
          const SizedBox(height: 16),
        ],
        TextFormField(
          controller: _code,
          keyboardType: TextInputType.number,
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          autofillHints: const [AutofillHints.oneTimeCode],
          decoration: const InputDecoration(
            counterText: '',
            hintText: 'Kode 6 digit',
            prefixIcon: Icon(Icons.pin_outlined),
          ),
          validator: (v) =>
              (v == null || v.length != 6) ? 'Kode harus 6 digit' : null,
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _password,
          obscureText: _obscure,
          decoration: InputDecoration(
            hintText: 'Password baru (minimal 6 karakter)',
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
        TextFormField(
          controller: _confirm,
          obscureText: _obscure,
          onFieldSubmitted: (_) => _submit(),
          decoration: const InputDecoration(
            hintText: 'Ulangi password baru',
            prefixIcon: FieldIcon('lock'),
          ),
          validator: (v) => v != _password.text ? 'Password tidak sama' : null,
        ),
        const SizedBox(height: 24),
        AuthButton(
          label: 'Simpan password',
          loading: vm.loading,
          onPressed: _submit,
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: vm.canResend ? vm.resend : null,
          child: Text(vm.secondsLeft > 0
              ? 'Kirim ulang kode (${vm.secondsLeft} dtk)'
              : 'Kirim ulang kode'),
        ),
      ],
    );
  }
}
