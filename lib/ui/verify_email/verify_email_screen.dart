import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/ui/verify_email/verify_email_view_model.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';
import 'package:dashboard/ui/widgets/otp_input.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final ok = await context.read<VerifyEmailViewModel>().verify(_code.text);
    if (ok && mounted) {
      context.go('/dashboard');
    } else if (mounted) {
      _code.clear(); // kode salah: kosongkan kotak supaya bisa langsung ketik ulang
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<VerifyEmailViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go('/login'),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.mark_email_read_outlined,
                          size: 38, color: scheme.onPrimaryContainer),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Verifikasi email',
                    textAlign: TextAlign.center,
                    style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Masukkan kode 6 digit yang dikirim ke',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  Text(
                    vm.email,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 24),
                  if (vm.error != null) ...[
                    ErrorBanner(message: vm.error!),
                    const SizedBox(height: 14),
                  ],
                  if (vm.info != null) ...[
                    Text(vm.info!,
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(color: scheme.primary)),
                    const SizedBox(height: 14),
                  ],
                  OtpInput(
                    controller: _code,
                    enabled: !vm.loading,
                    onChanged: (_) => setState(() {}),
                    onCompleted: (_) => _submit(),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: (vm.loading || _code.text.length != 6) ? null : _submit,
                    child: vm.loading ? const ButtonSpinner() : const Text('Verifikasi'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: vm.canResend ? vm.resend : null,
                    child: Text(vm.secondsLeft > 0
                        ? 'Kirim ulang kode (${vm.secondsLeft} dtk)'
                        : 'Kirim ulang kode'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
