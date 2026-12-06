import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:dashboard/ui/admin/admin_format.dart';
import 'package:dashboard/ui/admin/admin_search_field.dart';
import 'package:dashboard/ui/admin/admin_table.dart';
import 'package:dashboard/ui/admin/admin_users_view_model.dart';
import 'package:dashboard/ui/widgets/app_dropdown.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';

/// Tab Pengguna: tabel semua pengguna. Sentuh satu baris untuk membuka detailnya.
class AdminUsersTab extends StatelessWidget {
  const AdminUsersTab({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminUsersViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final list = vm.filtered;
    final muted = text.bodySmall?.copyWith(color: scheme.onSurfaceVariant);

    return RefreshIndicator(
      onRefresh: vm.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          AppDropdown<UserFilter>(
            icon: Icons.filter_list_rounded,
            value: vm.filter,
            onChanged: vm.setFilter,
            items: [
              for (final f in UserFilter.values)
                AppDropdownItem<UserFilter>(value: f, label: f.label, count: vm.countFor(f)),
            ],
          ),
          const SizedBox(height: 10),
          AdminSearchField(hint: 'Cari nama, email, atau no. HP', onSearch: vm.search),
          const SizedBox(height: 10),
          if (vm.error != null) ...[
            ErrorBanner(message: vm.error!, onRetry: vm.load),
            const SizedBox(height: 10),
          ],
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('${list.length} pengguna', style: muted),
          ),
          if (vm.loading && vm.users.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (list.isEmpty && vm.error == null)
            const EmptyState(icon: Icons.group_outlined, message: 'Tidak ada pengguna.')
          else if (list.isNotEmpty)
            AdminTable(
              firstLabel: 'Pengguna',
              firstWidth: 128,
              columns: const [
                AdminColumn('No. HP', 130),
                AdminColumn('Terdaftar', 110),
                AdminColumn('', 44, align: Alignment.center),
              ],
              rows: [
                for (final u in list)
                  AdminRow(
                    onTap: () async {
                      await context.push('/admin/user/${u.user.id}');
                      if (context.mounted) vm.load();
                    },
                    first: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(u.user.username,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
                        Text(u.user.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
                      ],
                    ),
                    cells: [
                      (u.user.phone ?? '').isEmpty
                          ? Text('Belum diisi', style: muted)
                          : Text(u.user.phone!, style: text.bodySmall),
                      Text(u.user.createdAt == null ? '-' : fmtDate(u.user.createdAt!),
                          style: muted),
                      Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
                    ],
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
