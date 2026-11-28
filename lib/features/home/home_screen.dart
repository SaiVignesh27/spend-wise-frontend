import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/network/app_providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/preserving_tab_stack.dart';
import '../../core/widgets/sw_ui.dart';
import '../authentication/auth_provider.dart';
import '../budgets/budget_screen.dart';
import '../expenses/expense_details_sheet.dart';
import '../expenses/expense_screen.dart';
import '../profile/profile_screen.dart';
import 'activity_screen.dart';
import 'admin_overview.dart';
import '../admin/admin_users_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.initialIndex = 0});
  final int initialIndex;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late int _index;
  final List<int> _tabHistory = [];
  int _activityTab = 0;
  Map<String, dynamic>? _selectedAdminUser;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user ?? const <String, dynamic>{};
    final isAdmin = user['role'] == 'ADMIN';
    final budgetNotifications =
        isAdmin ? null : ref.watch(budgetAlertsProvider);
    final unreadNotifications = budgetNotifications?.maybeWhen(
          data: (items) => items
              .whereType<Map>()
              .where((item) => item['readAt'] == null)
              .length,
          orElse: () => 0,
        ) ??
        0;
    final pages = isAdmin
        ? [
            AdminOverview(
              onNavigate: _navigateTo,
              onUserSelected: _openAdminUser,
              onOpenInsights: _openAdminInsights,
            ),
            AdminUsersScreen(
              excludeUserId: '${user['id'] ?? ''}',
              onOpenExpenses: _openAdminUser,
              onOpenInsights: _openAdminInsightsForUser,
            ),
            ActivityScreen(
              selectedTab: _activityTab,
              onTabChanged: _setActivityTab,
              adminMode: true,
              adminUser: _selectedAdminUser,
              onUserSelected: _selectAdminUser,
              onChangeUser: _clearAdminUser,
            ),
            const ProfileScreen(adminMode: true),
          ]
        : [
            const UserDashboard(),
            ActivityScreen(
              selectedTab: _activityTab,
              onTabChanged: _setActivityTab,
            ),
            const BudgetScreen(),
            const ProfileScreen(),
          ];
    final labels = isAdmin
        ? const ['Overview', 'Users', 'Activity', 'Profile']
        : const ['Home', 'Activity', 'Budgets', 'Profile'];
    final icons = isAdmin
        ? const [
            Icons.dashboard_customize_outlined,
            Icons.groups_2_outlined,
            Icons.receipt_long_outlined,
            Icons.account_circle_outlined,
          ]
        : const [
            Icons.home_rounded,
            Icons.receipt_long_outlined,
            Icons.savings_outlined,
            Icons.account_circle_outlined,
          ];
    final width = MediaQuery.sizeOf(context).width;
    final extended = width >= 1000;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 16,
          backgroundColor: AppColors.background,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
          title: Row(
            children: [
              Image.asset(
                'SpendWise Symbol Logo.png',
                width: 32,
                height: 32,
                semanticLabel: 'SpendWise symbol',
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_greeting(),
                        style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                    Text(_firstName(user),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.navy,
                            fontSize: 16,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            if (!isAdmin)
              IconButton(
                tooltip: 'Notifications',
                onPressed: () => context.push('/notifications'),
                icon: Badge(
                  isLabelVisible: unreadNotifications > 0,
                  label: Text('$unreadNotifications'),
                  child: const Icon(Icons.notifications_none_rounded),
                ),
              ),
            const SizedBox(width: 8),
          ],
        ),
        drawer: Drawer(
          width: width < 360 ? width : 320,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.horizontal(right: Radius.circular(26)),
          ),
          child: SafeArea(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.indigo, AppColors.indigoLight],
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
                          CircleAvatar(
                            radius: 25,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.2),
                            child: Text(
                              (user['fullName'] as String? ?? 'S')
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isAdmin ? 'ADMIN' : 'PERSONAL',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        user['fullName'] as String? ?? 'SpendWise user',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        user['email'] as String? ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: labels.length,
                    itemBuilder: (context, index) => ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 2),
                      leading: Icon(
                        icons[index],
                        color: _index == index
                            ? AppColors.indigo
                            : AppColors.mutedDark,
                      ),
                      title: Text(labels[index]),
                      selected: _index == index,
                      selectedColor: AppColors.indigo,
                      selectedTileColor: AppColors.indigoWash,
                      minVerticalPadding: 12,
                      horizontalTitleGap: 12,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      trailing: _index == index
                          ? const Icon(Icons.arrow_forward_ios_rounded,
                              size: 14)
                          : null,
                      onTap: () {
                        _navigateTo(index);
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                  child: ListTile(
                    leading: const Icon(Icons.logout_rounded,
                        color: AppColors.danger),
                    title: const Text('Sign out',
                        style: TextStyle(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w600)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    onTap: _signOut,
                  ),
                ),
              ],
            ),
          ),
        ),
        body: Row(
          children: [
            if (width >= 800)
              NavigationRail(
                extended: extended,
                selectedIndex: _index,
                onDestinationSelected: _navigateTo,
                destinations: [
                  for (var index = 0; index < labels.length; index++)
                    NavigationRailDestination(
                      icon: Icon(icons[index]),
                      label: Text(labels[index]),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                    ),
                ],
              ),
            Expanded(
              child: PreservingTabStack(index: _index, children: pages),
            ),
          ],
        ),
        bottomNavigationBar: width < 800
            ? NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: _navigateTo,
                destinations: [
                  for (var index = 0; index < labels.length; index++)
                    NavigationDestination(
                      icon: Icon(icons[index]),
                      label: labels[index],
                      tooltip: labels[index],
                    ),
                ],
              )
            : null,
        floatingActionButton: !isAdmin && _index == 0
            ? FloatingActionButton.extended(
                onPressed: () {
                  _setActivityTab(0);
                  _navigateTo(1);
                },
                icon: const Icon(Icons.add),
                label: const Text('Add expense'),
              )
            : null,
      ),
    );
  }

  void _navigateTo(int index) {
    if (index == _index) return;
    setState(() {
      _tabHistory.add(_index);
      _index = index;
    });
  }

  void _setActivityTab(int index) {
    setState(() => _activityTab = index);
  }

  void _selectAdminUser(Map<String, dynamic> user) {
    setState(() => _selectedAdminUser = user);
  }

  void _openAdminUser(Map<String, dynamic> user) {
    setState(() {
      if (_index != 2) _tabHistory.add(_index);
      _selectedAdminUser = user;
      _index = 2;
      _activityTab = 0;
    });
  }

  void _openAdminInsights() {
    setState(() {
      if (_index != 2) _tabHistory.add(_index);
      _index = 2;
      _activityTab = 1;
    });
  }

  void _openAdminInsightsForUser(Map<String, dynamic> user) {
    setState(() {
      if (_index != 2) _tabHistory.add(_index);
      _selectedAdminUser = user;
      _index = 2;
      _activityTab = 1;
    });
  }

  void _clearAdminUser() {
    setState(() => _selectedAdminUser = null);
  }

  void _handleBack() {
    if (_index == (ref.read(authProvider).user?['role'] == 'ADMIN' ? 2 : 1) &&
        _activityTab == 1) {
      _setActivityTab(0);
      return;
    }
    if (_tabHistory.isNotEmpty) {
      setState(() => _index = _tabHistory.removeLast());
      return;
    }
    if (_index != 0) {
      setState(() => _index = 0);
      return;
    }
    _confirmExit();
  }

  Future<void> _confirmExit() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit SpendWise?'),
        content: const Text(
            'Your account data is saved. You can come back any time.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
    if (shouldExit == true && mounted) await SystemNavigator.pop();
  }

  Future<void> _signOut() async {
    Navigator.of(context).pop();
    try {
      await ref.read(authProvider.notifier).signOut();
    } on DioException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Signed out locally, but the server could not revoke this session.'),
          ),
        );
      }
    } finally {
      if (mounted) context.go('/login');
    }
  }
}

String _greeting() {
  final hour = DateTime.now().hour;
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

String _firstName(Map<String, dynamic> user) {
  final name = (user['fullName'] as String? ?? '').trim();
  return name.isEmpty ? 'SpendWise' : name.split(RegExp(r'\s+')).first;
}

const _pagePadding = EdgeInsets.fromLTRB(22, 8, 22, 100);

class UserDashboard extends ConsumerWidget {
  const UserDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(dashboardProvider);
    return dashboard.when(
      loading: () => ListView(
        padding: _pagePadding,
        children: const [
          _Heading(),
          SizedBox(height: 20),
          SwSkeleton(height: 148, radius: 24),
          SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: SwSkeleton(height: 92, radius: 22)),
              SizedBox(width: 14),
              Expanded(child: SwSkeleton(height: 92, radius: 22)),
            ],
          ),
          SizedBox(height: 14),
          SwSkeleton(height: 110, radius: 22),
          SizedBox(height: 28),
          SwSkeleton(height: 18, width: 140),
          SizedBox(height: 12),
          SwSkeletonList(count: 3),
        ],
      ),
      error: (error, stack) => SwLoadError(
        message: 'Could not load your overview.',
        onRetry: () => ref.invalidate(dashboardProvider),
      ),
      data: (data) {
        final recent = data['recentExpenses'] as List<dynamic>? ?? [];
        return RefreshIndicator(
          onRefresh: () => ref.refresh(dashboardProvider.future),
          child: ListView(
            padding: _pagePadding,
            children: [
              const SwFadeIn(child: _Heading()),
              const SizedBox(height: 20),
              SwFadeIn(
                index: 1,
                child: _HeroBalance(balance: data['netBalance']),
              ),
              const SizedBox(height: 14),
              _StatRow(
                income: data['monthlyIncome'],
                spent: data['monthSpend'],
              ),
              const SizedBox(height: 14),
              SwFadeIn(
                index: 4,
                child: _BudgetCard(
                  spent: data['monthSpend'],
                  budget: data['monthlyBudget'],
                ),
              ),
              const SizedBox(height: 28),
              const SwSectionHeader(title: 'Recent activity'),
              const SizedBox(height: 12),
              if (recent.isEmpty)
                const SwEmptyCard(
                  message: 'Your expenses will show up here.',
                  icon: Icons.receipt_long_outlined,
                )
              else
                SwCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      for (var index = 0; index < recent.length; index++)
                        SwFadeIn(
                          index: 5 + index,
                          child: _ExpenseRow(
                            expense:
                                Map<String, dynamic>.from(recent[index] as Map),
                            showDivider: index != recent.length - 1,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading();

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your money, in focus',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                  )),
          const SizedBox(height: 6),
          const Text('A clear picture of this month so far.',
              style: TextStyle(color: AppColors.muted)),
        ],
      );
}

class _HeroBalance extends StatelessWidget {
  const _HeroBalance({required this.balance});

  final Object? balance;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.navy, AppColors.indigo],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.indigo.withValues(alpha: 0.28),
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
                Icon(Icons.account_balance_wallet_outlined,
                    color: Colors.white.withValues(alpha: 0.8), size: 20),
                const SizedBox(width: 8),
                Text('Available balance',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: SwAnimatedMoney(
                value: balance,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5),
              ),
            ),
          ],
        ),
      );
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.income, required this.spent});

  final Object? income;
  final Object? spent;

  @override
  Widget build(BuildContext context) {
    final incomeTile = SwFadeIn(
      index: 2,
      child: SwStatTile(
        label: 'Income',
        icon: Icons.south_west_rounded,
        color: AppColors.teal,
        value: _figure(income),
      ),
    );
    final spentTile = SwFadeIn(
      index: 3,
      child: SwStatTile(
        label: 'Spent this month',
        icon: Icons.north_east_rounded,
        color: AppColors.indigo,
        value: _figure(spent),
      ),
    );
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < 440) {
        return Column(children: [
          incomeTile,
          const SizedBox(height: 14),
          spentTile,
        ]);
      }
      return Row(children: [
        Expanded(child: incomeTile),
        const SizedBox(width: 14),
        Expanded(child: spentTile),
      ]);
    });
  }

  static Widget _figure(Object? value) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: SwAnimatedMoney(
          value: value,
          style: const TextStyle(
              color: AppColors.navy, fontWeight: FontWeight.w800, fontSize: 18),
        ),
      );
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.spent, required this.budget});

  final Object? spent;
  final Object? budget;

  @override
  Widget build(BuildContext context) {
    final hasBudget = (double.tryParse('$budget') ?? 0) > 0;
    final ratio = _percentage(spent, budget);
    final color = ratio >= 1
        ? AppColors.danger
        : ratio >= 0.8
            ? AppColors.amber
            : AppColors.teal;
    final message = !hasBudget
        ? 'Set a monthly budget to track your progress.'
        : ratio >= 1
            ? 'Budget reached this month'
            : '${(ratio * 100).round()}% used this month';

    return SwCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Monthly budget',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: AppColors.navy)),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SwAnimatedMoney(
                    value: budget,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.navy),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: ratio),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, progress, _) => TweenAnimationBuilder<Color?>(
              tween: ColorTween(begin: color, end: color),
              duration: const Duration(milliseconds: 400),
              builder: (context, barColor, _) => LinearProgressIndicator(
                value: progress,
                minHeight: 9,
                borderRadius: BorderRadius.circular(12),
                backgroundColor: AppColors.border,
                color: barColor,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(message, style: const TextStyle(color: AppColors.muted)),
        ],
      ),
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  const _ExpenseRow({required this.expense, required this.showDivider});

  final Map<String, dynamic> expense;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final meta = [
      '${expense['category'] ?? ''}',
      formatDate(expense['expenseDateTime']),
    ].where((part) => part.isNotEmpty).join(' · ');
    return Column(
      children: [
        InkWell(
          onTap: () => showExpenseDetailsSheet(
            context,
            expense: expense,
            onEdit: () async {
              await showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                builder: (_) => ExpenseForm(expense: expense),
              );
            },
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.indigo.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.shopping_bag_outlined,
                      color: AppColors.indigo),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${expense['item'] ?? 'Expense'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.navy)),
                      const SizedBox(height: 2),
                      Text(meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text('−${formatMoney(expense['amount'])}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.navy)),
              ],
            ),
          ),
        ),
        if (showDivider) const Divider(height: 1, indent: 70),
      ],
    );
  }
}

double _percentage(Object? spentValue, Object? budgetValue) {
  final spent = double.tryParse('$spentValue') ?? 0;
  final budget = double.tryParse('$budgetValue') ?? 0;
  if (budget <= 0) return 0;
  return (spent / budget).clamp(0, 1).toDouble();
}
