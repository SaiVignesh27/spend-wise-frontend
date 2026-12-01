import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/network/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_dropdown_field.dart';
import '../../core/widgets/sw_ui.dart';
import '../home/admin_user_picker.dart';

const _pagePadding = EdgeInsets.fromLTRB(20, 20, 20, 32);

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({
    super.key,
    this.adminMode = false,
    this.adminUser,
    this.onUserSelected,
    this.onChangeUser,
  });
  final bool adminMode;
  final Map<String, dynamic>? adminUser;
  final ValueChanged<Map<String, dynamic>>? onUserSelected;
  final VoidCallback? onChangeUser;

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  static const _methods = <(String, String)>[
    ('*', 'All methods'),
    ('CASH', 'Cash'),
    ('CARD', 'Card'),
    ('UPI', 'UPI'),
    ('BANK_TRANSFER', 'Bank transfer'),
  ];
  static const _platforms = <(String, String)>[
    ('*', 'All UPI apps'),
    ('GOOGLE_PAY', 'Google Pay'),
    ('PHONEPE', 'PhonePe'),
    ('PAYTM', 'Paytm'),
    ('BHIM', 'BHIM'),
    ('AMAZON_PAY', 'Amazon Pay'),
    ('OTHER', 'Other'),
  ];

  String _method = '*';
  String _platform = '*';

  @override
  Widget build(BuildContext context) {
    if (widget.adminMode && widget.adminUser == null) {
      return ListView(
        padding: _pagePadding,
        children: [
          Text('Select a user',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  )),
          const SizedBox(height: 6),
          const Text('Choose an account to view its spending insights.',
              style: TextStyle(color: AppColors.textMuted)),
          const SizedBox(height: 16),
          AdminUserPicker(onSelected: widget.onUserSelected ?? (_) {}),
        ],
      );
    }

    final userId = '${widget.adminUser?['id'] ?? ''}';
    final method = _method == '*' ? null : _method;
    final platform = _platform == '*' ? null : _platform;
    final analytics = widget.adminMode
        ? ref.watch(adminAnalyticsProvider((userId, method, platform)))
        : ref.watch(analyticsProvider((method, platform)));
    return analytics.when(
      loading: () => ListView(
        padding: _pagePadding,
        children: const [SwSkeletonList(count: 3)],
      ),
      error: (_, __) => _LoadError(
        message: 'Could not load insights · Retry',
        onRetry: () => _refresh(ref, userId, method, platform),
      ),
      data: (data) {
        // Everything derived from the response is prepared once here.
        final monthly = (data['monthlyTrend'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>();
        final categories = (data['categoryBreakdown'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>();
        final ranked = [...categories]
          ..sort((left, right) =>
              _num(right['amount']).compareTo(_num(left['amount'])));
        final total = ranked.fold<double>(
          0,
          (sum, category) => sum + _num(category['amount']),
        );
        const colors = AppColors.chart;
        final rows = [
          for (var index = 0; index < ranked.length && index < 6; index++)
            _CategoryRow(
              name: '${ranked[index]['category'] ?? 'Other'}',
              amount: _num(ranked[index]['amount']),
              share: total == 0 ? 0 : _num(ranked[index]['amount']) / total,
              color: colors[index % colors.length],
            ),
        ];
        final series = _LineSeries.from(monthly);

        return RefreshIndicator(
          onRefresh: () => _refresh(ref, userId, method, platform),
          child: ListView(
            padding: _pagePadding,
            children: [
              Text(
                  widget.adminMode
                      ? 'User spending insights'
                      : 'Spending insights',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800,
                      )),
              const SizedBox(height: 6),
              Text(
                  widget.adminMode
                      ? 'Spending trends and categories for this account.'
                      : 'Understand your trends and top categories.',
                  style: const TextStyle(color: AppColors.textMuted)),
              if (widget.adminMode) ...[
                const SizedBox(height: 14),
                SwCard(
                  padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                  child: Row(
                    children: [
                      const Icon(Icons.person_outline_rounded,
                          color: AppColors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${widget.adminUser?['fullName'] ?? ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink)),
                            Text('${widget.adminUser?['email'] ?? ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: AppColors.textMuted, fontSize: 12)),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: widget.onChangeUser,
                        child: const Text('Change'),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SwFadeIn(
                child: _TotalHero(
                  total: total,
                  topCategory: rows.isEmpty ? null : rows.first,
                ),
              ),
              const SizedBox(height: 14),
              SwFadeIn(
                index: 1,
                child: SwCard(
                  padding: const EdgeInsets.all(14),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      SizedBox(
                        width: 230,
                        child: _AnalyticsFilter(
                          label: 'Payment method',
                          value: _method,
                          options: _methods,
                          onChanged: (value) => setState(() {
                            _method = value;
                            if (_method != 'UPI') _platform = '*';
                          }),
                        ),
                      ),
                      SizedBox(
                        width: 230,
                        child: _AnalyticsFilter(
                          label: 'UPI app',
                          value: _platform,
                          options: _platforms,
                          onChanged: (value) => setState(() {
                            _platform = value;
                            if (_platform != '*' && _method == '*') {
                              _method = 'UPI';
                            }
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SwFadeIn(
                index: 2,
                child: SwCard(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SwSectionHeader(title: 'Monthly spending'),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 220,
                        child: series.points.isEmpty
                            ? const Center(
                                child: Text('Not enough data yet.',
                                    style: TextStyle(color: AppColors.textMuted)))
                            : Semantics(
                                label:
                                    'Monthly spending: ${series.points.map((point) => '${point.label}, ${formatMoney(point.amount)}').join(', ')}',
                                child: ExcludeSemantics(
                                  child: _SpendingLineChart(series: series),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SwFadeIn(
                index: 3,
                child: SwCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SwSectionHeader(title: 'Category breakdown'),
                      const SizedBox(height: 14),
                      if (rows.isEmpty)
                        const SwEmptyCard(
                          message: 'No spending recorded this month.',
                          icon: Icons.pie_chart_outline_rounded,
                        )
                      else ...[
                        Text(
                          'Top categories · ${formatMoney(total)} total',
                          style: const TextStyle(
                              color: AppColors.textMuted, fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        for (final row in rows) _CategoryBar(row: row),
                        if (ranked.length > 6)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              '+ ${ranked.length - 6} more',
                              style: const TextStyle(color: AppColors.textMuted),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _refresh(
    WidgetRef ref,
    String userId,
    String? method,
    String? platform,
  ) {
    if (widget.adminMode) {
      return ref
          .refresh(adminAnalyticsProvider((userId, method, platform)).future)
          .then<void>((_) {});
    }
    return ref
        .refresh(analyticsProvider((method, platform)).future)
        .then<void>((_) {});
  }
}

double _num(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

String _compactMoney(double value) {
  if (value.abs() >= 100000) {
    return '₹${(value / 100000).toStringAsFixed(1)}L';
  }
  if (value.abs() >= 1000) return '₹${(value / 1000).toStringAsFixed(0)}k';
  return '₹${value.toStringAsFixed(0)}';
}

class _TotalHero extends StatelessWidget {
  const _TotalHero({required this.total, required this.topCategory});
  final double total;
  final _CategoryRow? topCategory;

  @override
  Widget build(BuildContext context) => DecoratedBox(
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
                  style: TextStyle(
                      color: AppColors.surface.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              SwAnimatedMoney(
                value: total,
                style: const TextStyle(
                    color: AppColors.surface,
                    fontSize: 30,
                    fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                topCategory == null
                    ? 'No spending yet'
                    : 'Top: ${topCategory!.name} · ${(topCategory!.share * 100).round()}%',
                style: TextStyle(color: AppColors.surface.withValues(alpha: 0.8)),
              ),
            ],
          ),
        ),
      );
}

class _MonthPoint {
  const _MonthPoint({required this.date, required this.amount});
  final DateTime? date;
  final double amount;

  String get label => date == null ? '' : DateFormat('MMM yyyy').format(date!);
}

/// Chart inputs derived once from the monthly trend.
class _LineSeries {
  const _LineSeries._({
    required this.points,
    required this.spots,
    required this.lastX,
    required this.maxY,
    required this.labelStep,
  });

  final List<_MonthPoint> points;
  final List<FlSpot> spots;
  final double lastX;
  final double maxY;
  final int labelStep;

  factory _LineSeries.from(List<Map<String, dynamic>> months) {
    // Month strings are 'yyyy-MM'; parse as the first day of that month.
    final points = [
      for (final month in months)
        _MonthPoint(
          date: DateTime.tryParse('${month['month']}-01'),
          amount: _num(month['amount']),
        ),
    ];
    final spots = [
      for (var index = 0; index < points.length; index++)
        FlSpot(index.toDouble(), points[index].amount),
    ];
    var peak = 0.0;
    for (final point in points) {
      if (point.amount > peak) peak = point.amount;
    }
    return _LineSeries._(
      points: points,
      spots: spots,
      lastX: math.max(0, points.length - 1).toDouble(),
      maxY: peak <= 0 ? 1 : peak * 1.15,
      labelStep: math.max(1, (points.length / 6).ceil()),
    );
  }
}

class _SpendingLineChart extends StatelessWidget {
  const _SpendingLineChart({required this.series});
  final _LineSeries series;

  @override
  Widget build(BuildContext context) => LineChart(
        _data(),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );

  LineChartData _data() {
    final points = series.points;
    final lastX = series.lastX;
    final lastIndex = points.length - 1;
    return LineChartData(
      minX: 0,
      maxX: lastX <= 0 ? 1 : lastX,
      minY: 0,
      maxY: series.maxY,
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (_) =>
            const FlLine(color: AppColors.border, strokeWidth: 1),
      ),
      borderData: FlBorderData(show: false),
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (_) => AppColors.ink,
          getTooltipItems: (touched) => [
            for (final spot in touched)
              _tooltipItem(points[spot.x.round().clamp(0, lastIndex)], spot.y),
          ],
        ),
      ),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 52,
            interval: series.maxY / 4,
            getTitlesWidget: (value, meta) => Text(
              _compactMoney(value),
              style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
            ),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 1,
            reservedSize: 30,
            getTitlesWidget: (value, meta) {
              final index = value.round();
              if (index < 0 ||
                  index > lastIndex ||
                  index % series.labelStep != 0) {
                return const SizedBox.shrink();
              }
              final date = points[index].date;
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  date == null ? '' : DateFormat('MMM').format(date),
                  style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                ),
              );
            },
          ),
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: series.spots,
          isCurved: true,
          curveSmoothness: 0.25,
          color: AppColors.primary,
          barWidth: 3,
          isStrokeCapRound: true,
          // Dot only on the latest month; the line itself carries the trend.
          dotData: FlDotData(
            show: true,
            checkToShowDot: (spot, _) => spot.x == lastX,
            getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
              radius: 4.5,
              color: AppColors.primary,
              strokeWidth: 2.5,
              strokeColor: AppColors.surface,
            ),
          ),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.primary.withValues(alpha: 0.28),
                AppColors.primary.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static LineTooltipItem _tooltipItem(_MonthPoint point, double amount) =>
      LineTooltipItem(
        '${point.label}\n${formatMoney(amount)}',
        const TextStyle(
            color: AppColors.surface, fontSize: 12, fontWeight: FontWeight.w700),
      );
}

class _CategoryRow {
  const _CategoryRow({
    required this.name,
    required this.amount,
    required this.share,
    required this.color,
  });
  final String name;
  final double amount;
  final double share;
  final Color color;
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({required this.row});
  final _CategoryRow row;

  @override
  Widget build(BuildContext context) {
    final share = row.share.clamp(0.0, 1.0).toDouble();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: row.color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(row.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              Text(formatMoney(row.amount),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              SizedBox(
                width: 38,
                child: Text('${(row.share * 100).round()}%',
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: share),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 7,
                backgroundColor: AppColors.canvasAlt,
                color: row.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnalyticsFilter extends StatelessWidget {
  const _AnalyticsFilter({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<(String, String)> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => AppDropdownField<String>(
        label: label,
        icon: Icons.filter_list_rounded,
        value: value,
        items: [
          for (final option in options)
            DropdownMenuItem(value: option.$1, child: Text(option.$2)),
        ],
        onChanged: (selected) {
          if (selected != null) onChanged(selected);
        },
      );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 42, color: AppColors.textMuted),
              const SizedBox(height: 12),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: AppColors.ink, fontWeight: FontWeight.w600)),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
}
