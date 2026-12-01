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
      loading: () => ListView(
        padding: const EdgeInsets.all(20),
        children: const [SwSkeletonList(count: 5)],
      ),
      error: (_, __) => SwLoadError(
          message: 'Could not load users.',
          onRetry: () => ref.invalidate(adminUsersProvider)),
      data: (rows) {
        final availableRows = rows.where((row) {
          return '${(row as Map)['id']}' != excludeUserId;
        }).toList();
        return RefreshIndicator(
          onRefresh: () => ref.refresh(adminUsersProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              SwFadeIn(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('User directory',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink)),
                          const SizedBox(height: 2),
                          Text('${availableRows.length} accounts',
                              style: const TextStyle(
                                  color: AppColors.textMuted, fontSize: 13)),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        useSafeArea: true,
                        builder: (_) => const AdminCreateUserForm(),
                      ),
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Text('Add user'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (availableRows.isEmpty)
                const SwEmptyCard(message: 'No user accounts found.')
              else
                for (var i = 0; i < availableRows.length; i++)
                  SwFadeIn(
                    index: i,
                    child: _UserRow(
                      row: Map<String, dynamic>.from(availableRows[i] as Map),
                      onAction: (user, action) {
                        if (action == 'edit') {
                          _editAdminUser(context, ref, user);
                        } else {
                          _changeAdminUserStatus(context, ref, user, action);
                        }
                      },
                      onTap: () => openAdminAccount(
                          context, Map<String, dynamic>.from(availableRows[i] as Map)),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _UserRow extends StatelessWidget {
  const _UserRow({
    required this.row,
    required this.onAction,
    required this.onTap,
  });

  final Map<String, dynamic> row;
  final void Function(Map<String, dynamic> user, String action) onAction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = row['status'] != 'INACTIVE';
    final name = '${row['fullName'] ?? ''}'.trim();
    final initial = name.isEmpty ? 'U' : name.characters.first.toUpperCase();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SwCard(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                gradient: AppColors.brandGradient,
                shape: BoxShape.circle,
              ),
              child: Text(initial,
                  style: const TextStyle(
                      color: AppColors.surface,
                      fontSize: 17,
                      fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name.isEmpty ? 'SpendWise user' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.ink, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('${row['email'] ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 12)),
                  const SizedBox(height: 8),
                  _StatusChip(active: active),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Account actions',
              onSelected: (action) =>
                  onAction(Map<String, dynamic>.from(row), action),
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Text('Edit details / reset password'),
                ),
                PopupMenuItem(
                  value: active ? 'INACTIVE' : 'ACTIVE',
                  child: Text(active ? 'Deactivate user' : 'Reactivate user'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.success : AppColors.textMuted;
    final background = active ? AppColors.successSoft : AppColors.canvasAlt;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(active ? 'Active' : 'Inactive',
              style: TextStyle(
                  color: color, fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      ),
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
  final _adminPassword = TextEditingController();
  bool _obscureAdminPassword = true;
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
    _adminPassword.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final resettingPassword = _newPassword.text.isNotEmpty;
    try {
      await ref.read(apiClientProvider).put(
        '/admin/users/${widget.user['id']}',
        data: {
          'fullName': _name.text.trim(),
          'email': _email.text.trim(),
          if (resettingPassword) 'newPassword': _newPassword.text,
          if (resettingPassword) 'adminCurrentPassword': _adminPassword.text,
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
                    style: TextStyle(color: AppColors.textMuted)),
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
                    prefixIcon: Icon(Icons.person_outline_rounded),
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
                    prefixIcon: Icon(Icons.email_rounded),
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
                    prefixIcon: Icon(Icons.lock_reset_rounded),
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? null
                      : validatePasswordPolicy(value),
                  onChanged: (_) => setState(() => _errorMessage = null),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    'At least 8 characters, with uppercase, lowercase, a number and a special character.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _confirmPassword,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm new password',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                  ),
                  validator: (value) {
                    if (_newPassword.text.isEmpty) return null;
                    return value == _newPassword.text
                        ? null
                        : 'Passwords do not match';
                  },
                ),
                if (_newPassword.text.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('admin-current-password'),
                    controller: _adminPassword,
                    obscureText: _obscureAdminPassword,
                    decoration: InputDecoration(
                      labelText: 'Your password',
                      prefixIcon: const Icon(Icons.verified_user_outlined),
                      suffixIcon: IconButton(
                        tooltip: _obscureAdminPassword
                            ? 'Show password'
                            : 'Hide password',
                        onPressed: () => setState(
                            () => _obscureAdminPassword = !_obscureAdminPassword),
                        icon: Icon(
                          _obscureAdminPassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    validator: (value) => value == null || value.isEmpty
                        ? 'Enter your password to confirm this reset'
                        : null,
                    onChanged: (_) => setState(() => _errorMessage = null),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'Your own current password is required to reset another user\'s password.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                  ),
                ],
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
                    style: TextStyle(color: AppColors.textMuted)),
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
                    'Use at least 8 characters with uppercase, lowercase, a number, and a special character.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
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

