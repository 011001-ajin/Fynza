import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/database_provider.dart';
import '../../../../shared/navigation/app_route_names.dart';
import '../../../../shared/providers/auto_capture_enabled_provider.dart';
import '../../../../shared/providers/theme_provider.dart';
import '../../../budget/presentation/views/budget_screen.dart';
import '../../../categories/presentation/views/categories_screen.dart';
import '../../../dashboard/presentation/views/dashboard_screen.dart';
import '../../../settings/presentation/views/settings_screen.dart';
import '../../../statistics/presentation/views/statistics_screen.dart';
import '../../../transactions/presentation/views/transactions_screen.dart';

class MainScaffold extends ConsumerStatefulWidget {
  const MainScaffold({super.key});

  @override
  ConsumerState<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<MainScaffold>
    with WidgetsBindingObserver {
  _MainDestination _selectedDestination = _MainDestination.dashboard;
  _MainDestination? _previousDestination;
  Timer? _tabTransitionTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(appStartupCoordinatorProvider)
          .runLaunchTasks(
            autoCaptureEnabled: ref.read(autoCaptureEnabledProvider),
          );
    });
  }

  @override
  void dispose() {
    _tabTransitionTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref
          .read(appStartupCoordinatorProvider)
          .runResumeTasks(
            autoCaptureEnabled: ref.read(autoCaptureEnabledProvider),
          );
      ref.read(dynamicColorPaletteProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final appearance = ref.watch(appearancePreferencesProvider);
    final destinations = [
      _MainDestination.dashboard,
      if (appearance.showTransactionsNavigationShortcut)
        _MainDestination.transactions,
      if (appearance.showStatsNavigationShortcut) _MainDestination.stats,
      if (appearance.showBudgetNavigationShortcut) _MainDestination.budgets,
      if (appearance.showCategoryNavigationShortcut)
        _MainDestination.categories,
      _MainDestination.settings,
    ];
    final selectedDestination = destinations.contains(_selectedDestination)
        ? _selectedDestination
        : _MainDestination.dashboard;
    final selectedIndex = destinations.indexOf(selectedDestination);
    final screenIndex = _MainDestination.values.indexOf(selectedDestination);
    final screens = _MainDestination.values
        .map(
          (destination) => destinations.contains(destination)
              ? _buildScreen(destination)
              : const SizedBox.shrink(),
        )
        .toList(growable: false);

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 600;
        return Scaffold(
          body: Row(
            children: [
              if (useRail)
                NavigationRail(
                  selectedIndex: selectedIndex,
                  labelType: NavigationRailLabelType.all,
                  onDestinationSelected: (index) =>
                      _selectDestination(destinations[index]),
                  leading: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: FloatingActionButton(
                      heroTag: 'main_rail_fab',
                      tooltip: 'Add transaction',
                      onPressed: _addTransaction,
                      child: const Icon(Icons.add),
                    ),
                  ),
                  destinations: destinations
                      .map((destination) => destination.toRailDestination())
                      .toList(growable: false),
                ),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    for (var index = 0; index < screens.length; index++)
                      _buildAnimatedScreen(
                        index: index,
                        selectedIndex: screenIndex,
                        previousIndex: _previousDestination == null
                            ? null
                            : _MainDestination.values.indexOf(
                                _previousDestination!,
                              ),
                        screen: screens[index],
                      ),
                  ],
                ),
              ),
            ],
          ),
          floatingActionButton: useRail
              ? null
              : FloatingActionButton.extended(
                  heroTag: 'main_fab',
                  tooltip: 'Add transaction',
                  onPressed: _addTransaction,
                  icon: const Icon(Icons.add),
                  label: const Text('Add transaction'),
                ),
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          bottomNavigationBar: useRail
              ? null
              : NavigationBar(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (index) =>
                      _selectDestination(destinations[index]),
                  destinations: destinations
                      .map(
                        (destination) => destination.toNavigationDestination(),
                      )
                      .toList(growable: false),
                ),
        );
      },
    );
  }

  Widget _buildAnimatedScreen({
    required int index,
    required int selectedIndex,
    required int? previousIndex,
    required Widget screen,
  }) {
    final isCurrent = index == selectedIndex;
    final isLeaving = previousIndex == index && previousIndex != selectedIndex;
    final isVisible = isCurrent || isLeaving;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final enteringFromRight = previousIndex == null
        ? index > selectedIndex
        : selectedIndex > previousIndex;
    final offset = isCurrent
        ? Offset.zero
        : isLeaving
        ? (selectedIndex > index
              ? const Offset(-0.025, 0)
              : const Offset(0.025, 0))
        : (enteringFromRight
              ? const Offset(0.025, 0)
              : const Offset(-0.025, 0));

    return Positioned.fill(
      child: Offstage(
        offstage: !isVisible,
        child: TickerMode(
          enabled: isVisible,
          child: IgnorePointer(
            ignoring: !isCurrent,
            child: AnimatedSlide(
              offset: offset,
              duration: duration,
              curve: Curves.easeOutCubic,
              child: AnimatedOpacity(
                opacity: isCurrent ? 1 : 0,
                duration: duration,
                curve: Curves.easeOutCubic,
                child: screen,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScreen(_MainDestination destination) => switch (destination) {
    _MainDestination.dashboard => DashboardScreen(
      onNavigateToTransactions: () =>
          _navigateToDestination(_MainDestination.transactions),
      onNavigateToStats: () => _navigateToDestination(_MainDestination.stats),
    ),
    _MainDestination.transactions => const TransactionsScreen(),
    _MainDestination.stats => const StatisticsScreen(),
    _MainDestination.budgets => const BudgetScreen(),
    _MainDestination.categories => const CategoriesScreen(),
    _MainDestination.settings => const SettingsScreen(),
  };

  void _selectDestination(_MainDestination destination) {
    if (destination == _selectedDestination) return;
    _tabTransitionTimer?.cancel();
    setState(() {
      _previousDestination = _selectedDestination;
      _selectedDestination = destination;
    });
    _tabTransitionTimer = Timer(const Duration(milliseconds: 240), () {
      if (!mounted) return;
      setState(() => _previousDestination = null);
    });
  }

  void _navigateToDestination(_MainDestination destination) {
    final appearance = ref.read(appearancePreferencesProvider);
    final isVisible = switch (destination) {
      _MainDestination.dashboard => true,
      _MainDestination.transactions =>
        appearance.showTransactionsNavigationShortcut,
      _MainDestination.stats => appearance.showStatsNavigationShortcut,
      _MainDestination.budgets => appearance.showBudgetNavigationShortcut,
      _MainDestination.categories => appearance.showCategoryNavigationShortcut,
      _MainDestination.settings => true,
    };

    if (isVisible) {
      _selectDestination(destination);
    } else {
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => _buildScreen(destination)),
      );
    }
  }

  void _addTransaction() {
    Navigator.of(context).pushNamed<void>(AppRouteNames.transactionForm);
  }
}

enum _MainDestination {
  dashboard,
  transactions,
  stats,
  budgets,
  categories,
  settings;

  NavigationDestination toNavigationDestination() => switch (this) {
    dashboard => const NavigationDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard),
      label: 'Dashboard',
    ),
    transactions => const NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long),
      label: 'Transactions',
    ),
    stats => const NavigationDestination(
      icon: Icon(Icons.insights_outlined),
      selectedIcon: Icon(Icons.insights),
      label: 'Stats',
    ),
    budgets => const NavigationDestination(
      icon: Icon(Icons.pie_chart_outline),
      selectedIcon: Icon(Icons.pie_chart),
      label: 'Budgets',
    ),
    categories => const NavigationDestination(
      icon: Icon(Icons.category_outlined),
      selectedIcon: Icon(Icons.category),
      label: 'Categories',
    ),
    settings => const NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: 'Settings',
    ),
  };

  NavigationRailDestination toRailDestination() => switch (this) {
    dashboard => const NavigationRailDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard),
      label: Text('Dashboard'),
    ),
    transactions => const NavigationRailDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long),
      label: Text('Transactions'),
    ),
    stats => const NavigationRailDestination(
      icon: Icon(Icons.insights_outlined),
      selectedIcon: Icon(Icons.insights),
      label: Text('Stats'),
    ),
    budgets => const NavigationRailDestination(
      icon: Icon(Icons.pie_chart_outline),
      selectedIcon: Icon(Icons.pie_chart),
      label: Text('Budgets'),
    ),
    categories => const NavigationRailDestination(
      icon: Icon(Icons.category_outlined),
      selectedIcon: Icon(Icons.category),
      label: Text('Categories'),
    ),
    settings => const NavigationRailDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: Text('Settings'),
    ),
  };
}
