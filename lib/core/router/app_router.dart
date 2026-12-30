import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/accounts/accounts_screen.dart';
import '../../features/analysis/analysis_screen.dart';
import '../../features/assistant/assistant_screen.dart';
import '../../features/calendar/calendar_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/plan/plan_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/register/register_screen.dart';
import '../../features/savings/savings_screen.dart';
import '../../features/shared/finance_controller.dart';
import '../../features/simulator/simulator_screen.dart';
import '../../features/subscriptions/subscriptions_screen.dart';
import '../theme/app_colors.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final snapshotAsync = ref.watch(financeControllerProvider);

  return GoRouter(
    initialLocation: '/inicio',
    redirect: (context, state) {
      final snapshot = snapshotAsync.value;
      if (snapshot == null) return null;
      final onboarded = snapshot.profile.onboardingCompleted;
      final goingToOnboarding = state.matchedLocation == '/onboarding';
      if (!onboarded && !goingToOnboarding) return '/onboarding';
      if (onboarded && goingToOnboarding) return '/inicio';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/perfil',
        builder: (_, _) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/calendario',
        builder: (_, _) => const CalendarScreen(),
      ),
      GoRoute(
        path: '/cuentas',
        builder: (_, _) => const AccountsScreen(),
      ),
      GoRoute(
        path: '/simulador',
        builder: (_, _) => const SimulatorScreen(),
      ),
      GoRoute(
        path: '/suscripciones',
        builder: (_, _) => const SubscriptionsScreen(),
      ),
      GoRoute(
        path: '/notificaciones',
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/asistente',
        builder: (_, _) => const AssistantScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _MonevaShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/inicio', builder: (_, _) => const DashboardScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/plan', builder: (_, _) => const PlanScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/registrar',
                builder: (_, state) {
                  final tab = int.tryParse(state.uri.queryParameters['tab'] ?? '0') ?? 0;
                  return RegisterScreen(initialTab: tab);
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/ahorro', builder: (_, _) => const SavingsScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/analisis', builder: (_, _) => const AnalysisScreen()),
            ],
          ),
        ],
      ),
    ],
  );
});

class _MonevaShell extends StatelessWidget {
  const _MonevaShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        backgroundColor: isDark ? AppColors.surfacePrimaryDark : AppColors.surfacePrimaryLight,
        indicatorColor: AppColors.emeraldSoft,
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: AppColors.emerald),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_view_week_outlined),
            selectedIcon: Icon(Icons.calendar_view_week_rounded, color: AppColors.emerald),
            label: 'Plan',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline_rounded),
            selectedIcon: Icon(Icons.add_circle_rounded, color: AppColors.emerald),
            label: 'Registrar',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings_rounded, color: AppColors.emerald),
            label: 'Ahorro',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded, color: AppColors.emerald),
            label: 'Análisis',
          ),
        ],
      ),
    );
  }
}
