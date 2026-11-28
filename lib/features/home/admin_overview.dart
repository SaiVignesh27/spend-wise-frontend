import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/network/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../admin/admin_account_screen.dart';

class AdminOverview extends ConsumerWidget {
  const AdminOverview({
    super.key,
    required this.onNavigate,
    required this.onUserSelected,
    required this.onOpenInsights,
  });

  final ValueChanged<int> onNavigate;
  final ValueChanged<Map<String, dynamic>> onUserSelected;
  final VoidCallback onOpenInsights;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(adminDashboardProvider);
    return dashboard.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => Center(
        child: OutlinedButton.icon(
          onPressed: () => ref.invalidate(adminDashboardProvider),
          icon: const Icon(Icons.refresh),
          label: const Text('Could not load overview · Retry'),
        ),
      ),
      data: (data) {
        final trend = _maps(data['spendingTrend']);
        final categories = _maps(data['categoryBreakdown']);
        final topSpenders = _maps(data['topSpenders']);
        final activity = _maps(data['recentActivity']);
        return RefreshIndicator(
          onRefresh: () => ref.refresh(adminDashboardProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              _OverviewHero(
                onNavigate: onNavigate,
                onOpenInsights: onOpenInsights,
              ),
              const SizedBox(height: 18),
              _MetricsGrid(
                activeAccounts: _integer(data['activeAccountsLast30Days']),
                newAccounts: _integer(data['newAccountsThisMonth']),
                budgetsAtRisk: _integer(data['budgetsAtRisk']),
                budgetsOverLimit: _integer(data['budgetsOverLimit']),
              ),
              const SizedBox(height: 16),
              _BudgetHealthCard(
                tracked: _integer(data['monthlyBudgetsTracked']),
                utilization: _number(data['averageBudgetUtilization']),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  final trendCard = _SpendingTrendCard(months: trend);
                  final categoryCard =
                      _CategoryBreakdownCard(categories: categories);
                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: trendCard),
                        const SizedBox(width: 16),
                        Expanded(flex: 2, child: categoryCard),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      trendCard,
                      const SizedBox(height: 16),
                      categoryCard,
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  final spenders = _TopAccountsCard(
                    accounts: topSpenders,
                    onViewAll: () => onNavigate(1),
                  );
                  final recent = _RecentActivityCard(expenses: activity);
                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: spenders),
                        const SizedBox(width: 16),
                        Expanded(child: recent),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      spenders,
                      const SizedBox(height: 16),
                      recent,
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OverviewHero extends StatelessWidget {
  const _OverviewHero({
    required this.onNavigate,
    required this.onOpenInsights,
  });
  final ValueChanged<int> onNavigate;
  final VoidCallback onOpenInsights;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF172554), Color(0xFF4338CA), Color(0xFF0F766E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Text(
              'ADMIN CONTROL CENTER',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Your platform, at a glance',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'Monitor account activity, budget health and spending patterns.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.78)),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: [
              _HeroAction(
                icon: Icons.person_add_alt_1,
                label: 'Manage users',
                onPressed: () => onNavigate(1),
              ),
              _HeroAction(
                icon: Icons.receipt_long_outlined,
                label: 'Review expenses',
                onPressed: () => onNavigate(2),
              ),
              _HeroAction(
                icon: Icons.insights_outlined,
                label: 'User insights',
                onPressed: onOpenInsights,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroAction extends StatelessWidget {
  const _HeroAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 17),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({
    required this.activeAccounts,
    required this.newAccounts,
    required this.budgetsAtRisk,
    required this.budgetsOverLimit,
  });
  final int activeAccounts;
  final int newAccounts;
  final int budgetsAtRisk;
  final int budgetsOverLimit;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      _MetricData(
        label: 'Active accounts',
        value: '$activeAccounts',
        detail: 'With expenses in the last 30 days',
        icon: Icons.bolt_rounded,
        color: AppColors.teal,
      ),
      _MetricData(
        label: 'New this month',
        value: '$newAccounts',
        detail: 'Recently joined accounts',
        icon: Icons.person_add_alt_1,
        color: AppColors.indigo,
      ),
      _MetricData(
        label: 'Budgets need attention',
        value: '$budgetsAtRisk',
        detail: '$budgetsOverLimit already over limit',
        icon: Icons.warning_amber_rounded,
        color: budgetsAtRisk == 0 ? AppColors.teal : AppColors.amber,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 880
            ? 3
            : constraints.maxWidth >= 560
                ? 2
                : 1;
        final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final metric in metrics)
              SizedBox(
                width: width,
                child: _MetricCard(data: metric),
              ),
          ],
        );
      },
    );
  }
}

class _MetricData {
  const _MetricData({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
    required this.color,
  });
  final String label;
  final String value;
  final String detail;
  final IconData icon;
  final Color color;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.data});
  final _MetricData data;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: data.color.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(data.icon, color: data.color, size: 20),
                ),
                const Spacer(),
                const Icon(Icons.arrow_outward,
                    size: 16, color: AppColors.muted),
              ],
            ),
            const SizedBox(height: 14),
            Text(data.value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    )),
            const SizedBox(height: 3),
            Text(data.label,
                style: const TextStyle(
                    color: AppColors.navy, fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            Text(data.detail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _BudgetHealthCard extends StatelessWidget {
  const _BudgetHealthCard({required this.tracked, required this.utilization});
  final int tracked;
  final double utilization;

  @override
  Widget build(BuildContext context) {
    final progress = (utilization / 100).clamp(0, 1).toDouble();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.donut_large, color: AppColors.indigo),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Monthly budget health',
                      style: TextStyle(
                          color: AppColors.navy,
                          fontSize: 16,
                          fontWeight: FontWeight.w800)),
                ),
                Text('$tracked tracked',
                    style: const TextStyle(color: AppColors.muted)),
              ],
            ),
            const SizedBox(height: 15),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                backgroundColor: AppColors.border,
                color: progress >= 0.8 ? AppColors.amber : AppColors.teal,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tracked == 0
                  ? 'No budgets are set for this month yet.'
                  : '${utilization.toStringAsFixed(0)}% average budget utilization across tracked budgets',
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpendingTrendCard extends StatelessWidget {
  const _SpendingTrendCard({required this.months});
  final List<Map<String, dynamic>> months;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _CardHeading(
              title: 'Spending trend',
              subtitle: 'Platform activity · last 6 months',
              icon: Icons.show_chart,
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 218,
              child: months.isEmpty
                  ? const Center(child: Text('Trend data will appear here.'))
                  : LineChart(_lineData(months)),
            ),
          ],
        ),
      ),
    );
  }

  LineChartData _lineData(List<Map<String, dynamic>> months) {
    final values = months.map((month) => _number(month['amount'])).toList();
    final maximum = values.fold<double>(0, (a, b) => a > b ? a : b);
    final interval = maximum > 0 ? maximum / 4 : 1.0;
    return LineChartData(
      minX: 0,
      maxX: (months.length - 1).toDouble().clamp(1, 100).toDouble(),
      minY: 0,
      maxY: maximum == 0 ? 1 : maximum * 1.2,
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: interval,
        getDrawingHorizontalLine: (_) =>
            const FlLine(color: AppColors.border, strokeWidth: 0.8),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles:
            const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 46,
            interval: interval,
            getTitlesWidget: (value, _) => Text(
              _compactMoney(value),
              style: const TextStyle(fontSize: 10, color: AppColors.muted),
            ),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 1,
            getTitlesWidget: (value, _) {
              final index = value.round();
              if (index < 0 || index >= months.length) {
                return const SizedBox.shrink();
              }
              final month = DateTime.tryParse('${months[index]['month']}-01');
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  month == null ? '' : DateFormat('MMM').format(month),
                  style: const TextStyle(fontSize: 10, color: AppColors.muted),
                ),
              );
            },
          ),
        ),
      ),
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipItems: (spots) => spots
              .map((spot) => LineTooltipItem(
                    formatMoney(spot.y),
                    const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700),
                  ))
              .toList(),
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: [
            for (var index = 0; index < values.length; index++)
              FlSpot(index.toDouble(), values[index]),
          ],
          isCurved: true,
          color: AppColors.indigo,
          barWidth: 3,
          belowBarData: BarAreaData(
            show: true,
            color: AppColors.indigo.withValues(alpha: 0.1),
          ),
          dotData: const FlDotData(show: true),
        ),
      ],
    );
  }
}

class _CategoryBreakdownCard extends StatelessWidget {
  const _CategoryBreakdownCard({required this.categories});
  final List<Map<String, dynamic>> categories;
  static const _colors = [
    AppColors.indigo,
    AppColors.teal,
    AppColors.amber,
    Color(0xFFEC4899),
    Color(0xFF0EA5E9),
    Color(0xFF8B5CF6),
  ];

  @override
  Widget build(BuildContext context) {
    final rankedCategories = [...categories]..sort((left, right) =>
        _number(right['amount']).compareTo(_number(left['amount'])));
    final total = categories.fold<double>(
      0,
      (sum, category) => sum + _number(category['amount']),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _CardHeading(
              title: 'Top categories',
              subtitle: 'This month across accounts',
              icon: Icons.donut_small_outlined,
            ),
            if (categories.isEmpty)
              const SizedBox(
                height: 170,
                child: Center(child: Text('No category activity yet.')),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.only(top: 14, bottom: 4),
                child: Text('Total · ${formatMoney(total)}',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 12)),
              ),
              for (var index = 0;
                  index < rankedCategories.length && index < 6;
                  index++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: _colors[index % _colors.length],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                                '${rankedCategories[index]['category'] ?? 'Other'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                          Text(
                            formatMoney(rankedCategories[index]['amount']),
                            style: const TextStyle(
                                color: AppColors.navy,
                                fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 7),
                          SizedBox(
                            width: 34,
                            child: Text(
                              total == 0
                                  ? '0%'
                                  : '${(_number(rankedCategories[index]['amount']) * 100 / total).round()}%',
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                  color: AppColors.muted, fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: total == 0
                              ? 0
                              : (_number(rankedCategories[index]['amount']) /
                                      total)
                                  .clamp(0, 1),
                          minHeight: 6,
                          backgroundColor: AppColors.backgroundAlt,
                          color: _colors[index % _colors.length],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TopAccountsCard extends StatelessWidget {
  const _TopAccountsCard({
    required this.accounts,
    required this.onViewAll,
  });
  final List<Map<String, dynamic>> accounts;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 10, 8),
            child: Row(
              children: [
                const Expanded(
                  child: _CardHeading(
                    title: 'Top spending accounts',
                    subtitle: 'This month · tap to inspect',
                    icon: Icons.leaderboard_outlined,
                  ),
                ),
                TextButton(onPressed: onViewAll, child: const Text('Users')),
              ],
            ),
          ),
          if (accounts.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('No spending activity this month.'),
            )
          else
            for (var index = 0; index < accounts.length; index++)
              ListTile(
                onTap: () => openAdminAccount(
                    context, _accountMap(accounts[index])),
                leading: CircleAvatar(
                  backgroundColor: _avatarColor(index).withValues(alpha: 0.12),
                  child: Text(
                    '${accounts[index]['fullName'] ?? 'U'}'
                        .trim()
                        .characters
                        .first
                        .toUpperCase(),
                    style: TextStyle(
                        color: _avatarColor(index),
                        fontWeight: FontWeight.w800),
                  ),
                ),
                title: Text('${accounts[index]['fullName'] ?? 'Account'}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${accounts[index]['email'] ?? ''}',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Text(
                  formatMoney(accounts[index]['amount']),
                  style: const TextStyle(
                      color: AppColors.navy, fontWeight: FontWeight.w800),
                ),
              ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _RecentActivityCard extends StatelessWidget {
  const _RecentActivityCard({required this.expenses});
  final List<Map<String, dynamic>> expenses;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 18, 18, 8),
            child: _CardHeading(
              title: 'Recent activity',
              subtitle: 'Latest recorded expenses',
              icon: Icons.history,
            ),
          ),
          if (expenses.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('New activity will appear here.'),
            )
          else
            for (final expense in expenses)
              ListTile(
                onTap: () => openAdminAccount(context, _accountMap(expense)),
                dense: true,
                leading: const CircleAvatar(
                  radius: 18,
                  backgroundColor: Color(0xFFF1F5F9),
                  child: Icon(Icons.receipt_long_outlined,
                      size: 17, color: AppColors.indigo),
                ),
                title: Text('${expense['item'] ?? 'Expense'}',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  '${expense['userFullName'] ?? 'Account'} · ${_formatDate(expense['expenseDateTime'])}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  formatMoney(expense['amount']),
                  style: const TextStyle(
                      color: AppColors.navy, fontWeight: FontWeight.w700),
                ),
              ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _CardHeading extends StatelessWidget {
  const _CardHeading({
    required this.title,
    required this.subtitle,
    required this.icon,
  });
  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 35,
          height: 35,
          decoration: BoxDecoration(
            color: AppColors.indigo.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 18, color: AppColors.indigo),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 15,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(subtitle,
                  style: const TextStyle(color: AppColors.muted, fontSize: 11)),
            ],
          ),
        ),
      ],
    );
  }
}

List<Map<String, dynamic>> _maps(dynamic value) {
  if (value is! List) return [];
  return value
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}

Map<String, dynamic> _accountMap(Map<String, dynamic> data) => {
      'id': data['userId'],
      'fullName': data['userFullName'] ?? data['fullName'],
      'email': data['userEmail'] ?? data['email'],
    };

int _integer(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

double _number(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

String _compactMoney(double value) {
  if (value >= 10000000) return '₹${(value / 10000000).toStringAsFixed(1)}Cr';
  if (value >= 100000) return '₹${(value / 100000).toStringAsFixed(1)}L';
  if (value >= 1000) return '₹${(value / 1000).toStringAsFixed(0)}k';
  return '₹${value.toStringAsFixed(0)}';
}

String _formatDate(dynamic value) {
  final date = DateTime.tryParse('$value');
  return date == null ? '' : DateFormat('MMM d').format(date.toLocal());
}

Color _avatarColor(int index) {
  const colors = [AppColors.indigo, AppColors.teal, Color(0xFFDB2777)];
  return colors[index % colors.length];
}
