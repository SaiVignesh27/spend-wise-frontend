import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/network/app_providers.dart';
import '../../core/widgets/sw_ui.dart';
import '../authentication/auth_provider.dart';

class AdminUserPicker extends ConsumerWidget {
  const AdminUserPicker({
    super.key,
    required this.onSelected,
    this.excludeUserId,
  });

  final ValueChanged<Map<String, dynamic>> onSelected;
  final String? excludeUserId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.watch(adminUsersProvider);
    final currentUserId = '${ref.watch(authProvider).user?['id'] ?? ''}';
    return users.when(
      loading: () => const SwSkeletonList(count: 3),
      error: (_, __) => SwLoadError(
        message: 'Could not load users.',
        onRetry: () => ref.invalidate(adminUsersProvider),
      ),
      data: (rows) {
        final excludedId = excludeUserId ?? currentUserId;
        final availableRows = rows
            .where((row) => '${(row as Map)['id']}' != excludedId)
            .cast<Map>()
            .toList();
        if (availableRows.isEmpty) {
          return const SwEmptyCard(
            icon: Icons.people_outline_rounded,
            message: 'Create a user account first to view their expenses.',
          );
        }
        return SwCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              for (var index = 0; index < availableRows.length; index++) ...[
                if (index > 0) const Divider(height: 1, indent: 72),
                _UserTile(
                  user: availableRows[index],
                  onTap: () => onSelected(
                      Map<String, dynamic>.from(availableRows[index])),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.user, required this.onTap});

  final Map user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = '${user['fullName'] ?? ''}'.trim();
    final initial = name.isEmpty ? 'U' : name[0].toUpperCase();
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: AppColors.primarySoft,
        child: Text(
          initial,
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      title: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style:
            const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${user['email'] ?? ''}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
      ),
      trailing:
          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
    );
  }
}
