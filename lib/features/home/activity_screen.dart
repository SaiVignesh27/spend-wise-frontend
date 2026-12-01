import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/preserving_tab_stack.dart';
import '../analytics/analytics_screen.dart';
import '../expenses/expense_screen.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({
    super.key,
    required this.selectedTab,
    required this.onTabChanged,
    this.adminMode = false,
    this.adminUser,
    this.onUserSelected,
    this.onChangeUser,
  });

  final int selectedTab;
  final ValueChanged<int> onTabChanged;
  final bool adminMode;
  final Map<String, dynamic>? adminUser;
  final ValueChanged<Map<String, dynamic>>? onUserSelected;
  final VoidCallback? onChangeUser;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.25),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: Text(
                    selectedTab == 0 ? 'Your activity' : 'Your insights',
                    key: ValueKey(selectedTab),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<int>(
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: AppColors.primarySoft,
                    selectedForegroundColor: AppColors.primary,
                    foregroundColor: AppColors.textSecondary,
                    side: const BorderSide(color: AppColors.border),
                    textStyle: const TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w700),
                  ),
                  segments: const [
                    ButtonSegment(
                      value: 0,
                      icon: Icon(Icons.receipt_long_rounded, size: 17),
                      label: Text('Expenses'),
                    ),
                    ButtonSegment(
                      value: 1,
                      icon: Icon(Icons.insights_rounded, size: 17),
                      label: Text('Insights'),
                    ),
                  ],
                  selected: {selectedTab},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) =>
                      onTabChanged(selection.first),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: PreservingTabStack(
              index: selectedTab,
              children: [
                ExpenseScreen(
                  adminMode: adminMode,
                  adminUser: adminUser,
                  onUserSelected: onUserSelected,
                  onChangeUser: onChangeUser,
                ),
                AnalyticsScreen(
                  adminMode: adminMode,
                  adminUser: adminUser,
                  onUserSelected: onUserSelected,
                  onChangeUser: onChangeUser,
                ),
              ],
            ),
          ),
        ],
      );
}
