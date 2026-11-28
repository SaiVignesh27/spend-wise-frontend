import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/network/api_client.dart';
import '../../core/network/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/sw_ui.dart';
import 'admin_account_screen.dart';
class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({
    super.key,
    required this.excludeUserId,
    required this.onOpenExpenses,
    required this.onOpenInsights,
  });
  final String excludeUserId;
  final ValueChanged<Map<String, dynamic>> onOpenExpenses;
  final ValueChanged<Map<String, dynamic>> onOpenInsights;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.watch(adminUsersProvider);
    return users.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => SwLoadError(
          message: 'Could not load users.',
          onRetry: () => ref.invalidate(adminUsersProvider)),
      data: (rows) {
        final availableRows = rows.where((row) {
          return '${(row as Map)['id']}' != excludeUserId;
        }).toList();
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('User directory',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800)),
                ),
                FilledButton.icon(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (_) => const AdminCreateUserForm(),
                  ),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Add user'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (availableRows.isEmpty)
              const SwEmptyCard(message: 'No user accounts found.')
            else
              Card(
                child: Column(
                  children: [
                    for (final row in availableRows)
                      ListTile(
                        leading: CircleAvatar(
                            child: Text('${(row as Map)['fullName'] ?? 'U'}'
                                .substring(0, 1)
                                .toUpperCase())),
                        title: Text('${row['fullName'] ?? ''}'),
                        subtitle: Text(
                            '${row['email'] ?? ''} · ${row['status'] ?? 'ACTIVE'}'),
                        trailing: PopupMenuButton<String>(
                          tooltip: 'Account actions',
                          onSelected: (action) {
                            final user = Map<String, dynamic>.from(row);
                            if (action == 'edit') {
                              _editAdminUser(context, ref, user);
                            } else {
                              _changeAdminUserStatus(
                                  context, ref, user, action);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit details / reset password'),
                            ),
                            PopupMenuItem(
                              value: row['status'] == 'INACTIVE'
                                  ? 'ACTIVE'
                                  : 'INACTIVE',
                              child: Text(row['status'] == 'INACTIVE'
                                  ? 'Reactivate user'
                                  : 'Deactivate user'),
                            ),
                          ],
                        ),
                        onTap: () => openAdminAccount(
                            context, Map<String, dynamic>.from(row)),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

Future<void> _changeAdminUserStatus(
  BuildContext context,
  WidgetRef ref,
  Map<String, dynamic> user,
  String status,
) async {
  final isDeactivating = status == 'INACTIVE';
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(isDeactivating ? 'Deactivate user?' : 'Reactivate user?'),
      content: Text(isDeactivating
          ? 'This user will no longer be able to sign in. Their expenses, budgets, and history will be preserved.'
          : 'This user will be able to sign in again. They will need to log in with their existing credentials.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(isDeactivating ? 'Deactivate' : 'Reactivate'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  try {
    await ref.read(apiClientProvider).put(
      '/admin/users/${user['id']}/status',
      data: {'status': status},
    );
    ref.invalidate(adminUsersProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(isDeactivating ? 'User deactivated.' : 'User reactivated.'),
        ),
      );
    }
  } on DioException catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(apiError(error))),
    );
  }
}

Future<void> _editAdminUser(
  BuildContext context,
  WidgetRef ref,
  Map<String, dynamic> user,
) async {
  final updated = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => AdminEditUserForm(user: user),
  );
  if (updated == true) ref.invalidate(adminUsersProvider);
}

class AdminEditUserForm extends ConsumerStatefulWidget {
  const AdminEditUserForm({required this.user, super.key});

  final Map<String, dynamic> user;

  @override
  ConsumerState<AdminEditUserForm> createState() => _AdminEditUserFormState();
}

class _AdminEditUserFormState extends ConsumerState<AdminEditUserForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _saving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: '${widget.user['fullName'] ?? ''}');
    _email = TextEditingController(text: '${widget.user['email'] ?? ''}');
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(apiClientProvider).put(
        '/admin/users/${widget.user['id']}',
        data: {
          'fullName': _name.text.trim(),
          'email': _email.text.trim(),
          if (_newPassword.text.isNotEmpty) 'newPassword': _newPassword.text,
        },
      );
      if (mounted) Navigator.pop(context, true);
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = apiError(error);
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            22, 18, 22, 18 + MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Edit user account',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                const Text(
                    'Update identity details or set a new password without the user\'s current password.',
                    style: TextStyle(color: AppColors.muted)),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  _AdminFormError(message: _errorMessage!),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a name'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (value) => value == null ||
                          !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(value.trim())
                      ? 'Enter a valid email'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _newPassword,
                  obscureText: true,
                  maxLength: 72,
                  decoration: const InputDecoration(
                    labelText: 'New password (optional)',
                    prefixIcon: Icon(Icons.lock_reset_outlined),
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? null
                      : validatePasswordPolicy(value),
                  onChanged: (_) {
                    if (_errorMessage != null) {
                      setState(() => _errorMessage = null);
                    }
                  },
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    'At least 6 characters, with uppercase, lowercase, a number, and a special character.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirmPassword,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm new password',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (value) {
                    if (_newPassword.text.isEmpty) return null;
                    return value == _newPassword.text
                        ? null
                        : 'Passwords do not match';
                  },
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Save user'),
                ),
              ],
            ),
          ),
        ),
      );
}

class _AdminFormError extends StatelessWidget {
  const _AdminFormError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(message,
            style: const TextStyle(
                color: AppColors.danger, fontWeight: FontWeight.w600)),
      );
}

class AdminCreateUserForm extends ConsumerStatefulWidget {
  const AdminCreateUserForm({super.key});

  @override
  ConsumerState<AdminCreateUserForm> createState() =>
      _AdminCreateUserFormState();
}

class _AdminCreateUserFormState extends ConsumerState<AdminCreateUserForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(apiClientProvider).post('/admin/users', data: {
        'fullName': _name.text.trim(),
        'email': _email.text.trim(),
        'password': _password.text,
      });
      ref.invalidate(adminUsersProvider);
      if (mounted) Navigator.pop(context);
    } on DioException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(apiError(error))),
      );
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            22, 18, 22, 18 + MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Create user account',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                const Text(
                    'Choose a sign-in password and share it securely with the new user.',
                    style: TextStyle(color: AppColors.muted)),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a name'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                  validator: (value) => value == null || !value.contains('@')
                      ? 'Enter a valid email'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  maxLength: 72,
                  decoration:
                      const InputDecoration(labelText: 'Initial password'),
                  validator: validatePasswordPolicy,
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    'Use at least 6 characters with uppercase, lowercase, a number, and a special character.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Create account'),
                ),
              ],
            ),
          ),
        ),
      );
}

