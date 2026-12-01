import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/sw_ui.dart';

Future<void> showExpenseDetailsSheet(
  BuildContext context, {
  required Map<String, dynamic> expense,
  required Future<void> Function() onEdit,
}) async {
  final shouldEdit = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => ExpenseDetailsSheet(
      expense: expense,
      onEdit: () => Navigator.pop(sheetContext, true),
    ),
  );
  if (shouldEdit == true && context.mounted) await onEdit();
}

class ExpenseDetailsSheet extends StatelessWidget {
  const ExpenseDetailsSheet({
    super.key,
    required this.expense,
    required this.onEdit,
  });

  final Map<String, dynamic> expense;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final platform = expense['paymentPlatform'] as String?;
    final method =
        '${expense['paymentMethod'] ?? 'Not specified'}'.replaceAll('_', ' ');
    final payment = platform == null || platform.isEmpty
        ? method
        : '$method · ${platform.replaceAll('_', ' ')}';

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            // Scrolls only the details; the edit action stays pinned for one-handed use.
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Hero(
                      item: '${expense['item'] ?? 'Expense'}',
                      amount: expense['amount'],
                      onClose: () => Navigator.pop(context),
                    ),
                    const SizedBox(height: 16),
                    SwCard(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          _DetailRow(
                            icon: Icons.category_rounded,
                            label: 'Category',
                            value: '${expense['category'] ?? 'Other'}',
                          ),
                          const Divider(height: 1, indent: 50),
                          _DetailRow(
                            icon: Icons.calendar_month_rounded,
                            label: 'Date',
                            value: formatDate(expense['expenseDateTime']),
                          ),
                          const Divider(height: 1, indent: 50),
                          _DetailRow(
                            icon: Icons.payments_rounded,
                            label: 'Payment method',
                            value: payment,
                          ),
                          if (_hasValue(expense['transactionId'])) ...[
                            const Divider(height: 1, indent: 50),
                            _DetailRow(
                              icon: Icons.tag_rounded,
                              label: 'Transaction reference',
                              value: '${expense['transactionId']}',
                            ),
                          ],
                          if (_hasValue(expense['notes'])) ...[
                            const Divider(height: 1, indent: 50),
                            _DetailRow(
                              icon: Icons.notes_rounded,
                              label: 'Notes',
                              value: '${expense['notes']}',
                            ),
                          ],
                          if (_hasValue(expense['userFullName'])) ...[
                            const Divider(height: 1, indent: 50),
                            _DetailRow(
                              icon: Icons.person_outline_rounded,
                              label: 'Account',
                              value:
                                  '${expense['userFullName']} · ${expense['userEmail'] ?? ''}',
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: FilledButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_rounded),
                label: const Text('Edit expense'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  textStyle: const TextStyle(fontFamily: 'Roboto', 
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static bool _hasValue(Object? value) =>
      value != null && value.toString().trim().isNotEmpty;
}

/// Gradient hero with the item name and the amount, which counts up on open.
class _Hero extends StatelessWidget {
  const _Hero(
      {required this.item, required this.amount, required this.onClose});

  final String item;
  final Object? amount;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 8, 22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: AppColors.brandGradient,
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.25),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close details',
                  onPressed: onClose,
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SwAnimatedMoney(
              value: amount,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 36,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
      );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: AppColors.textMuted),
            const SizedBox(width: 14),
            SizedBox(
              width: 112,
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
}
