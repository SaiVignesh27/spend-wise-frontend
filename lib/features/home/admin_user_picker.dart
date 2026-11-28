import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/network/app_providers.dart';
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
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (_, __) => Center(
        child: OutlinedButton.icon(
          onPressed: () => ref.invalidate(adminUsersProvider),
          icon: const Icon(Icons.refresh),
          label: const Text('Could not load users · Retry'),
        ),
      ),
      data: (rows) {
        final availableRows = rows.where((row) {
          final excludedId = excludeUserId ?? currentUserId;
          return '${(row as Map)['id']}' != excludedId;
        }).toList();
        if (availableRows.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child:
                  Text('Create a user account first to view their expenses.'),
            ),
          );
        }
        return Card(
          child: Column(
            children: [
              for (var index = 0; index < availableRows.length; index++)
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.indigo.withValues(alpha: 0.1),
                    child: Text(
                      '${(availableRows[index] as Map)['fullName'] ?? 'U'}'
                          .substring(0, 1)
                          .toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.indigo,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  title: Text(
                      '${(availableRows[index] as Map)['fullName'] ?? ''}'),
                  subtitle:
                      Text('${(availableRows[index] as Map)['email'] ?? ''}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => onSelected(
                    Map<String, dynamic>.from(availableRows[index] as Map),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
