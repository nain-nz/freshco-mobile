import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/core/constants.dart';
import 'package:dashboard/ui/login/login_view_model.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';
import 'package:dashboard/ui/widgets/auth_layout.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final result =
        await context.read<LoginViewModel>().login(_email.text, _password.text);
    if (!mounted) return;
    if (result == LoginOutcome.success) {
      context.go('/dashboard');
    } else if (result == LoginOutcome.needsVerification) {
      // server sudah mengirim kode baru ke email
      context.go('/verify-email?email=${Uri.encodeQueryComponent(_email.text.trim())}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LoginViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return AuthLayout(
      formKey: _formKey,
      title: 'Masuk',
      children: [
        Text.rich(
          TextSpan(
            text: 'Selamat datang di ',
            children: [
              TextSpan(
                text: AppConstants.appName,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style: text.bodyMedium
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        const _FreshChips(),
        const SizedBox(height: 22),
        if (vm.error != null) ...[
          ErrorBanner(message: vm.error!),
          const SizedBox(height: 16),
        ],
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(
            hintText: 'Email',
            prefixIcon: FieldIcon('mail'),
          ),
          validator: (v) {
            final s = v?.trim() ?? '';
            if (s.isEmpty) return 'Email wajib diisi';
            if (!s.contains('@')) {
              return 'Format email tidak valid';
            }
            return null;
          },
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _password,
          obscureText: _obscure,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _submit(),
          autofillHints: const [AutofillHints.password],
          decoration: InputDecoration(
            hintText: 'Password',
            prefixIcon: const FieldIcon('lock'),
            suffixIcon: IconButton(
              icon: Icon(_obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined),
              onPressed: () =>
                  setState(() => _obscure = !_obscure),
            ),
          ),
          validator: (v) => (v == null || v.isEmpty)
              ? 'Password wajib diisi'
              : null,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => context.go('/forgot-password'),
            child: const Text('Lupa password?'),
          ),
        ),
        const SizedBox(height: 8),
        AuthButton(
          label: 'Masuk',
          loading: vm.loading,
          onPressed: _submit,
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Belum punya akun?',
                style: text.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant)),
            TextButton(
              onPressed: () => context.go('/register'),
              child: const Text('Daftar'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Tiga chip kecil dengan lebar sama: dingin, segar, terpantau.
class _FreshChips extends StatelessWidget {
  const _FreshChips();

  @override
  Widget build(BuildContext context) {
    Widget chip(String icon, String label, Color color) => Expanded(
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: color.withAlpha(28),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withAlpha(60)),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SvgIcon(icon, size: 17, color: color),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    return Row(
      children: [
        chip('snowflake', 'Dingin', const Color(0xFF0284C7)),
        const SizedBox(width: 8),
        chip('leaf', 'Segar', const Color(0xFF16A34A)),
        const SizedBox(width: 8),
        chip('package-check', 'Terpantau', const Color(0xFF0369A1)),
      ],
    );
  }
}
