import 'package:flutter/material.dart';

import 'package:dashboard/data/models/user.dart';
import 'package:dashboard/ui/widgets/profile_fields.dart';

/// Dialog ubah username. Mengembalikan username baru, atau null kalau dibatalkan.
Future<String?> askNewUsername(BuildContext context, String current) async {
  final ctrl = TextEditingController(text: current);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Ubah username'),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        maxLength: 50,
        decoration: const InputDecoration(labelText: 'Username baru'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Simpan'),
        ),
      ],
    ),
  );
  return ok == true ? ctrl.text : null;
}

/// Dialog ubah password. Mengembalikan isian, atau null kalau dibatalkan.
/// Pengecekan password baru == ulangan dilakukan oleh pemanggil.
Future<({String current, String next, String confirm})?> askNewPassword(
    BuildContext context) async {
  final current = TextEditingController();
  final next = TextEditingController();
  final confirm = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Ubah password'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: current,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password saat ini'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: next,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password baru'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: confirm,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Ulangi password baru'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Simpan'),
        ),
      ],
    ),
  );
  if (ok != true) return null;
  return (current: current.text, next: next.text, confirm: confirm.text);
}

/// Dialog Data diri (nomor HP, tanggal lahir, alamat). [save] mengembalikan pesan
/// error (dialog tetap terbuka) atau null kalau berhasil (dialog menutup).
/// Mengembalikan true kalau tersimpan.
Future<bool> showDetailsDialog(
  BuildContext context, {
  required User user,
  required Future<String?> Function(String phone, String birthDate, String address) save,
}) async {
  final phone = TextEditingController(text: user.phone ?? '');
  final address = TextEditingController(text: user.address ?? '');
  DateTime? birth = user.birthDate;
  final formKey = GlobalKey<FormState>();
  String? error;
  var saving = false;

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('Data diri'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (error != null) ...[
                  Text(error!, style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
                  const SizedBox(height: 12),
                ],
                ProfileFields(
                  phone: phone,
                  address: address,
                  birthDate: birth,
                  onBirthDate: (d) => setState(() => birth = d),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: saving
                ? null
                : () async {
                    if (!formKey.currentState!.validate()) return;
                    setState(() {
                      saving = true;
                      error = null;
                    });
                    final err = await save(phone.text, formatApiDate(birth!), address.text);
                    if (!ctx.mounted) return;
                    if (err == null) {
                      Navigator.pop(ctx, true);
                    } else {
                      setState(() {
                        saving = false;
                        error = err;
                      });
                    }
                  },
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );
  phone.dispose();
  address.dispose();
  return ok == true;
}
