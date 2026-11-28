import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/network/api_client.dart';
import '../../core/network/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/sw_ui.dart';
import '../authentication/auth_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.adminMode = false});
  final bool adminMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user ?? const <String, dynamic>{};
    final salaries = adminMode ? null : ref.watch(salariesProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text('Profile',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        SwFadeIn(child: _ProfileHeader(user: user)),
        if (salaries != null) ...[
          const SizedBox(height: 26),
          const SwFadeIn(
              index: 1, child: SwSectionHeader(title: 'Salary details')),
          const SizedBox(height: 10),
          SwFadeIn(
              index: 2, child: _salaryBody(context, ref, salaries)),
        ],
        const SizedBox(height: 26),
        const SwFadeIn(index: 3, child: SwSectionHeader(title: 'Account')),
        const SizedBox(height: 10),
        SwFadeIn(
          index: 4,
          child: SwCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading:
                  const Icon(Icons.manage_accounts_outlined, color: AppColors.indigo),
              title: const Text('Edit account',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
              onTap: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                builder: (_) => ProfileForm(user: user),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SwFadeIn(
          index: 5,
          child: OutlinedButton.icon(
            onPressed: () async {
              try {
                await ref.read(authProvider.notifier).signOut();
              } on DioException {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Signed out locally, but the server could not revoke this session.'),
                    ),
                  );
                }
              } finally {
                if (context.mounted) context.go('/login');
              }
            },
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _salaryBody(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<dynamic>> salaries,
  ) =>
      salaries.when(
        loading: () => const SwSkeletonList(count: 1),
        error: (_, __) => Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            onPressed: () => ref.invalidate(salariesProvider),
            child: const Text('Could not load salary details · Retry'),
          ),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            return SwCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                      'Add your take-home salary to track your balance.',
                      style: TextStyle(color: AppColors.muted, height: 1.4)),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    onPressed: () => _openSalaryForm(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Add salary'),
                  ),
                ],
              ),
            );
          }
          final salary = Map<String, dynamic>.from(rows.first as Map);
          return _SalaryCard(
            salary: salary,
            onTap: () => _showSalaryDetails(context, salary),
            onEdit: () => _openSalaryForm(context, salary),
          );
        },
      );
}

void _openSalaryForm(BuildContext context, [Map<String, dynamic>? salary]) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => SalaryForm(salary: salary),
  );
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user});

  final Map<String, dynamic> user;

  @override
  Widget build(BuildContext context) {
    final name = '${user['fullName'] ?? 'SpendWise user'}';
    final initial =
        name.trim().isEmpty ? 'S' : name.trim().substring(0, 1).toUpperCase();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.navy, AppColors.indigo],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white.withValues(alpha: 0.18),
            child: Text(initial,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('${user['email'] ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SalaryCard extends StatelessWidget {
  const _SalaryCard({
    required this.salary,
    required this.onTap,
    required this.onEdit,
  });

  final Map<String, dynamic> salary;
  final VoidCallback onTap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.teal, AppColors.indigo],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Take-home salary',
                          style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w600)),
                    ),
                    IconButton(
                      tooltip: 'Edit salary',
                      icon: const Icon(Icons.edit_outlined, color: Colors.white),
                      onPressed: onEdit,
                    ),
                  ],
                ),
                SwAnimatedMoney(
                  value: salary['takeHomeSalary'],
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Text(
                  'Gross ${formatMoney(salary['grossSalary'])} · Effective ${formatDate(salary['effectiveFrom'])}',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      );
}

class ProfileForm extends ConsumerStatefulWidget {
  const ProfileForm({required this.user, super.key});

  final Map<String, dynamic> user;

  @override
  ConsumerState<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _saving = false;
  bool _showPasswords = false;
  String? _formError;
  String? _currentPasswordError;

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
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(authProvider.notifier).updateProfile(
            fullName: _name.text.trim(),
            email: _email.text.trim(),
            currentPassword:
                _newPassword.text.isEmpty ? null : _currentPassword.text,
            newPassword: _newPassword.text.isEmpty ? null : _newPassword.text,
          );
      if (mounted) Navigator.pop(context);
    } on DioException catch (error) {
      if (!mounted) return;
      final message = apiError(error);
      final isIncorrectCurrentPassword =
          message.toLowerCase().contains('current password is incorrect');
      setState(() {
        _currentPasswordError =
            isIncorrectCurrentPassword ? 'Incorrect current password.' : null;
        _formError = isIncorrectCurrentPassword ? null : message;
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
                Text('Edit account',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                if (_formError != null) ...[
                  _ProfileFormError(message: _formError!),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter your name'
                      : null,
                  onChanged: (_) => setState(() => _formError = null),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
                        ? null
                        : 'Enter a valid email address';
                  },
                  onChanged: (_) => setState(() => _formError = null),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(
                      child: Text('Change password',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _showPasswords = !_showPasswords;
                        if (!_showPasswords) {
                          _currentPassword.clear();
                          _newPassword.clear();
                          _confirmPassword.clear();
                          _currentPasswordError = null;
                        }
                      }),
                      child: Text(_showPasswords ? 'Hide' : 'Set new'),
                    ),
                  ],
                ),
                if (_showPasswords) ...[
                  TextFormField(
                    controller: _currentPassword,
                    obscureText: true,
                    forceErrorText: _currentPasswordError,
                    decoration: const InputDecoration(
                      labelText: 'Current password',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                    validator: (value) {
                      if (_newPassword.text.isEmpty) return null;
                      return value == null || value.isEmpty
                          ? 'Enter your current password'
                          : null;
                    },
                    onChanged: (_) => setState(() {
                      _formError = null;
                      _currentPasswordError = null;
                    }),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _newPassword,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New password',
                      prefixIcon: Icon(Icons.lock_reset_outlined),
                    ),
                    validator: (value) {
                      if (_currentPassword.text.isNotEmpty &&
                          (value == null || value.isEmpty)) {
                        return 'Enter a new password';
                      }
                      if (value == null || value.isEmpty) return null;
                      return validatePasswordPolicy(value);
                    },
                    onChanged: (_) => setState(() => _formError = null),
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
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Password changes require your current password.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Save changes'),
                ),
              ],
            ),
          ),
        ),
      );
}

class _ProfileFormError extends StatelessWidget {
  const _ProfileFormError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(message,
                  style: const TextStyle(
                      color: AppColors.danger, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}

Future<void> _showSalaryDetails(
  BuildContext context,
  Map<String, dynamic> salary,
) async {
  final shouldEdit = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => _SalaryDetailsSheet(
      salary: salary,
      onEdit: () => Navigator.pop(sheetContext, true),
    ),
  );
  if (shouldEdit == true && context.mounted) {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SalaryForm(salary: salary),
    );
  }
}

class _SalaryDetailsSheet extends StatelessWidget {
  const _SalaryDetailsSheet({required this.salary, required this.onEdit});

  final Map<String, dynamic> salary;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              22, 18, 22, 22 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Salary details',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              _SalaryDetailRow(
                label: 'Gross salary',
                amount: salary['grossSalary'],
              ),
              const SizedBox(height: 10),
              _SalaryDetailRow(
                label: 'Take-home salary',
                amount: salary['takeHomeSalary'],
              ),
              const SizedBox(height: 10),
              Text(
                'Effective from ${formatDate(salary['effectiveFrom'])}',
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit salary'),
              ),
            ],
          ),
        ),
      );
}

class _SalaryDetailRow extends StatelessWidget {
  const _SalaryDetailRow({required this.label, required this.amount});

  final String label;
  final Object? amount;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: AppColors.muted)),
          ),
          Text(formatMoney(amount),
              style: const TextStyle(
                  color: AppColors.navy, fontWeight: FontWeight.w700)),
        ],
      );
}

class SalaryForm extends ConsumerStatefulWidget {
  const SalaryForm({super.key, this.salary});

  final Map<String, dynamic>? salary;

  @override
  ConsumerState<SalaryForm> createState() => _SalaryFormState();
}

class _SalaryFormState extends ConsumerState<SalaryForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _gross;
  late final TextEditingController _takeHome;
  late DateTime _effectiveFrom;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _gross =
        TextEditingController(text: '${widget.salary?['grossSalary'] ?? ''}');
    _takeHome = TextEditingController(
        text: '${widget.salary?['takeHomeSalary'] ?? ''}');
    _effectiveFrom =
        DateTime.tryParse('${widget.salary?['effectiveFrom'] ?? ''}') ??
            DateTime.now();
  }

  @override
  void dispose() {
    _gross.dispose();
    _takeHome.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final body = {
        'grossSalary': _gross.text.trim(),
        'takeHomeSalary': _takeHome.text.trim(),
        'effectiveFrom': _effectiveFrom.toIso8601String().substring(0, 10),
      };
      final api = ref.read(apiClientProvider);
      if (widget.salary == null) {
        await api.post('/users/me/salaries', data: body);
      } else {
        await api.put('/users/me/salaries/${widget.salary!['id']}', data: body);
      }
      ref.invalidate(salariesProvider);
      ref.invalidate(dashboardProvider);
      if (mounted) Navigator.pop(context);
    } on DioException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(apiError(error))));
      setState(() => _saving = false);
    }
  }

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _effectiveFrom,
      firstDate: DateTime(1950),
      lastDate: DateTime(2100),
    );
    if (selected != null) setState(() => _effectiveFrom = selected);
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
                Text(widget.salary == null ? 'Add salary' : 'Edit salary',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _gross,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'Gross salary', prefixText: '₹ '),
                  validator: _validateAmount,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _takeHome,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'Take-home salary', prefixText: '₹ '),
                  validator: _validateAmount,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _chooseDate,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(
                      'Effective from ${formatDate(_effectiveFrom.toIso8601String())}'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(widget.salary == null
                          ? 'Save salary'
                          : 'Update salary'),
                ),
              ],
            ),
          ),
        ),
      );

  String? _validateAmount(String? value) {
    return validateMoney(value, allowZero: true);
  }
}
