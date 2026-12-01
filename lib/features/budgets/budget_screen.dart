import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/expense_categories.dart';
import '../../core/network/api_client.dart';
import '../../core/network/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_dropdown_field.dart';
import '../../core/widgets/sw_ui.dart';

/// Percent at which a budget counts as "at risk" (amber state and up).
const _atRiskPercent = 80.0;

const _pagePadding = EdgeInsets.fromLTRB(20, 20, 20, 32);

double _num(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

/// Green under 80%, amber 80-99%, red at 100% and above.
Color _stateColor(double percentage) => percentage >= 100
    ? AppColors.danger
    : percentage >= _atRiskPercent
        ? AppColors.warning
        : AppColors.success;

Future<void> _showBudgetForm(BuildContext context,
        {Map<String, dynamic>? budget}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BudgetForm(budget: budget),
    );

class BudgetScreen extends ConsumerWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgets = ref.watch(budgetsProvider);
    return budgets.when(
      loading: () => ListView(
        padding: _pagePadding,
        children: const [SwSkeletonList(count: 4)],
      ),
      error: (_, __) => SwLoadError(
        message: 'Could not load budgets.',
        onRetry: () => ref.invalidate(budgetsProvider),
      ),
      data: (rows) {
        // Prepared once per build; the cards only read these maps.
        final items = [
          for (final row in rows) Map<String, dynamic>.from(row as Map),
        ];
        final summary = _BudgetSummary.of(items);
        return RefreshIndicator(
          onRefresh: () async {
            await Future.wait([
              ref.refresh(budgetsProvider.future),
              ref.refresh(budgetAlertsProvider.future),
            ]);
          },
          child: ListView(
            padding: _pagePadding,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Budgets',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800, color: AppColors.ink)),
                  ),
                  FilledButton.icon(
                    onPressed: () => _showBudgetForm(context),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('New budget'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text('Keep your spending aligned with what matters.',
                  style: TextStyle(color: AppColors.textMuted)),
              const SizedBox(height: 18),
              SwFadeIn(child: _SummaryHero(summary: summary)),
              const SizedBox(height: 22),
              const _AlertsStrip(),
              if (items.isEmpty)
                const SwEmptyCard(
                  message: 'No budgets for this month yet.',
                  icon: Icons.savings_rounded,
                )
              else
                for (var index = 0; index < items.length; index++)
                  SwFadeIn(
                    index: index + 1,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _BudgetCard(budget: items[index]),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _BudgetSummary {
  const _BudgetSummary({
    required this.count,
    required this.limit,
    required this.spent,
    required this.atRisk,
  });

  final int count;
  final double limit;
  final double spent;
  final int atRisk;

  factory _BudgetSummary.of(List<Map<String, dynamic>> items) {
    var limit = 0.0;
    var spent = 0.0;
    var atRisk = 0;
    for (final budget in items) {
      limit += _num(budget['amount']);
      spent += _num(budget['spent']);
      if (_num(budget['percentage']) >= _atRiskPercent) atRisk++;
    }
    return _BudgetSummary(
      count: items.length,
      limit: limit,
      spent: spent,
      atRisk: atRisk,
    );
  }
}

class _SummaryHero extends StatelessWidget {
  const _SummaryHero({required this.summary});
  final _BudgetSummary summary;

  @override
  Widget build(BuildContext context) {
    final overall = summary.limit <= 0
        ? 0.0
        : (summary.spent / summary.limit).clamp(0.0, 1.0).toDouble();
    final onHero = AppColors.surface.withValues(alpha: 0.8);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('This month',
                style: TextStyle(color: onHero, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            SwAnimatedMoney(
              value: summary.spent,
              style: const TextStyle(
                  color: AppColors.surface,
                  fontSize: 30,
                  fontWeight: FontWeight.w800),
            ),
            Text('spent of ${formatMoney(summary.limit)} limit',
                style: TextStyle(color: onHero)),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: overall),
                duration: const Duration(milliseconds: 550),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: 8,
                  backgroundColor: AppColors.surface.withValues(alpha: 0.25),
                  color: AppColors.surface,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _HeroStat(
                    label: 'Remaining',
                    value: formatMoney(summary.limit - summary.spent),
                  ),
                ),
                Expanded(
                  child: _HeroStat(
                    label: 'At risk',
                    value: '${summary.atRisk} of ${summary.count}',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  color: AppColors.surface.withValues(alpha: 0.8), fontSize: 12)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  color: AppColors.surface,
                  fontWeight: FontWeight.w700,
                  fontSize: 15)),
        ],
      );
}

class _AlertsStrip extends ConsumerWidget {
  const _AlertsStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(budgetAlertsProvider);
    return alerts.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => SwCard(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        child: Row(
          children: [
            const Expanded(child: Text('Budget alerts could not be loaded.')),
            IconButton(
              onPressed: () => ref.invalidate(budgetAlertsProvider),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
      ),
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SwSectionHeader(title: 'Budget alerts'),
            const SizedBox(height: 10),
            SizedBox(
              height: 84,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) => _AlertCard(
                  alert: Map<String, dynamic>.from(items[index] as Map),
                ),
              ),
            ),
            const SizedBox(height: 18),
          ],
        );
      },
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.alert});
  final Map<String, dynamic> alert;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 210,
        child: SwCard(
          color: AppColors.warningSoft,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  const Icon(Icons.notifications_active_rounded,
                      size: 16, color: AppColors.warning),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('${alert['budgetName'] ?? 'Budget'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, color: AppColors.ink)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text('Reached ${alert['thresholdPercentage']}%',
                  style: const TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 13)),
              Text('${formatMoney(alert['spentAmount'])} spent',
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 12)),
            ],
          ),
        ),
      );
}

class _BudgetCard extends ConsumerWidget {
  const _BudgetCard({required this.budget});
  final Map<String, dynamic> budget;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spent = _num(budget['spent']);
    final amount = _num(budget['amount']);
    final percentage = _num(budget['percentage']);
    final progress =
        amount <= 0 ? 0.0 : (spent / amount).clamp(0.0, 1.0).toDouble();
    final color = _stateColor(percentage);
    final alertAt =
        double.tryParse('${budget['alertPercentage'] ?? 80}') ?? 80;
    return SwCard(
      onTap: () => _showBudgetForm(context, budget: budget),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Ring(progress: progress, percent: percentage, color: color),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${budget['name'] ?? 'Budget'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: AppColors.ink)),
                    const SizedBox(height: 4),
                    Text(
                        '${budget['category'] ?? 'Overall'} · ${formatDate(budget['budgetMonth'])}',
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 13)),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (action) => _onAction(context, ref, action),
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${formatMoney(spent)} spent',
                  style: const TextStyle(color: AppColors.textSecondary)),
              Text('of ${formatMoney(amount)}',
                  style: const TextStyle(color: AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              _AlertPill(
                label: '${budget['alertPercentage'] ?? 80}% alert',
                active: percentage >= alertAt,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _onAction(
      BuildContext context, WidgetRef ref, String action) async {
    if (action == 'edit') {
      await _showBudgetForm(context, budget: budget);
    } else if (action == 'delete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete budget?'),
          content: Text('Remove "${budget['name']}"?'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete')),
          ],
        ),
      );
      if (confirmed == true) {
        await ref
            .read(apiClientProvider)
            .delete('/users/me/budgets/${budget['id']}');
        ref.invalidate(budgetsProvider);
        ref.invalidate(budgetAlertsProvider);
        ref.invalidate(dashboardProvider);
      }
    }
  }
}

class _Ring extends StatelessWidget {
  const _Ring({
    required this.progress,
    required this.percent,
    required this.color,
  });
  final double progress;
  final double percent;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: 60,
        child: Stack(
          alignment: Alignment.center,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 550),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => CustomPaint(
                size: const Size.square(60),
                painter: _RingPainter(progress: value, color: color),
              ),
            ),
            Text('${percent.round()}%',
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w800, fontSize: 13)),
          ],
        ),
      );
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  static const _stroke = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_stroke / 2);
    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..color = AppColors.border,
    );
    if (progress <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}

class _AlertPill extends StatelessWidget {
  const _AlertPill({required this.label, required this.active});
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final tint = active ? AppColors.warning : AppColors.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tint.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(active ? Icons.notifications_active_rounded : Icons.circle_rounded,
              size: 14, color: tint),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class BudgetForm extends ConsumerStatefulWidget {
  const BudgetForm({super.key, this.budget});
  final Map<String, dynamic>? budget;
  @override
  ConsumerState<BudgetForm> createState() => _BudgetFormState();
}

class _BudgetFormState extends ConsumerState<BudgetForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _amount;
  late final TextEditingController _customAlert;
  late String _category;
  late DateTime _month;
  late int _alertSelection;
  late int _alertPercentage;
  bool _saving = false;

  static const _alertOptions = [25, 50, 60, 70, 75, 80, 90, 100];

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: '${widget.budget?['name'] ?? ''}');
    _amount = TextEditingController(text: '${widget.budget?['amount'] ?? ''}');
    _alertPercentage =
        int.tryParse('${widget.budget?['alertPercentage'] ?? 80}') ?? 80;
    _alertSelection =
        _alertOptions.contains(_alertPercentage) ? _alertPercentage : 0;
    _customAlert = TextEditingController(
        text: _alertSelection == 0 ? '$_alertPercentage' : '');
    final category = widget.budget?['category'] as String?;
    _category = category == null || category.isEmpty ? '*' : category;
    _month = DateTime.tryParse('${widget.budget?['budgetMonth'] ?? ''}') ??
        DateTime.now();
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _customAlert.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_alertSelection == 0) {
      final value = int.tryParse(_customAlert.text.trim());
      if (value == null || value < 1 || value > 100) {
        setState(() {});
        return;
      }
      _alertPercentage = value;
    } else {
      _alertPercentage = _alertSelection;
    }
    setState(() => _saving = true);
    final body = <String, dynamic>{
      'name': _name.text.trim(),
      'category': _category == '*' ? null : _category,
      'budgetMonth': DateTime.utc(_month.year, _month.month)
          .toIso8601String()
          .substring(0, 10),
      'amount': _amount.text.trim(),
      'alertPercentage': _alertPercentage,
    };
    try {
      final api = ref.read(apiClientProvider);
      if (widget.budget == null) {
        await api.post('/users/me/budgets', data: body);
      } else {
        await api.put('/users/me/budgets/${widget.budget!['id']}', data: body);
      }
      ref.invalidate(budgetsProvider);
      ref.invalidate(budgetAlertsProvider);
      ref.invalidate(dashboardProvider);
      if (mounted) Navigator.pop(context);
    } on DioException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(apiError(error))));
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
                Text(widget.budget == null ? 'Create a budget' : 'Edit budget',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800, color: AppColors.ink)),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Budget name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a name'
                      : null,
                ),
                const SizedBox(height: 12),
                AppDropdownField<String>(
                  label: 'Budget applies to',
                  icon: Icons.category_rounded,
                  value: _category,
                  items: [
                    const DropdownMenuItem(
                        value: '*', child: Text('Overall spending')),
                    for (final category in expenseCategories)
                      DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _category = value ?? '*'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'Monthly limit', prefixText: '₹ '),
                  validator: (value) {
                    return validateMoney(value);
                  },
                ),
                const SizedBox(height: 12),
                AppDropdownField<int>(
                  label: 'Notify me when spending reaches',
                  icon: Icons.notifications_active_rounded,
                  value: _alertSelection,
                  items: [
                    for (final percentage in _alertOptions)
                      DropdownMenuItem(
                        value: percentage,
                        child: Text('$percentage% of limit'),
                      ),
                    const DropdownMenuItem(
                        value: 0, child: Text('Custom percentage')),
                  ],
                  onChanged: (value) => setState(() {
                    _alertSelection = value ?? 80;
                  }),
                ),
                if (_alertSelection == 0) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _customAlert,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Custom alert percentage',
                      suffixText: '%',
                    ),
                    validator: (value) {
                      if (_alertSelection != 0) return null;
                      final percentage = int.tryParse(value?.trim() ?? '');
                      return percentage == null ||
                              percentage < 1 ||
                              percentage > 100
                          ? 'Enter a whole number from 1 to 100'
                          : null;
                    },
                  ),
                ],
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'You’ll see an in-app notification once this limit is reached.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final selected = await showDatePicker(
                      context: context,
                      initialDate: _month,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                      initialDatePickerMode: DatePickerMode.year,
                    );
                    if (selected != null) {
                      setState(() =>
                          _month = DateTime(selected.year, selected.month));
                    }
                  },
                  icon: const Icon(Icons.calendar_month_rounded),
                  label: Text(DateFormat('MMMM yyyy').format(_month)),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(widget.budget == null
                          ? 'Create budget'
                          : 'Update budget'),
                ),
              ],
            ),
          ),
        ),
      );
}
