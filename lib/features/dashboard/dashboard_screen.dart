import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/money/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_periods.dart';
import '../../core/widgets/moneva_widgets.dart';
import '../../domain/entities/entities.dart';
import '../../domain/services/available_money_calculator.dart';
import '../shared/finance_controller.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncSnapshot = ref.watch(financeControllerProvider);
    final breakdown = ref.watch(availableMoneyProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('MONEVA'),
            if (asyncSnapshot.value != null)
              Text(
                'Hola, ${asyncSnapshot.value!.profile.displayName}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Asistente MONEVA',
            onPressed: () => context.push('/asistente'),
            icon: const Icon(Icons.auto_awesome_outlined, color: AppColors.emerald),
          ),
          IconButton(
            tooltip: 'Notificaciones',
            onPressed: () => context.push('/notificaciones'),
            icon: Badge(
              isLabelVisible: ref.watch(liveAlertsProvider).isNotEmpty,
              label: Text('${ref.watch(liveAlertsProvider).length}'),
              backgroundColor: AppColors.error,
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          IconButton(
            tooltip: 'Calendario de pagos',
            onPressed: () => context.push('/calendario'),
            icon: const Icon(Icons.calendar_month_outlined),
          ),
          IconButton(
            tooltip: 'Cambiar tema',
            onPressed: () => ref.read(financeControllerProvider.notifier).toggleThemeMode(),
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          IconButton(
            tooltip: 'Perfil y configuración',
            onPressed: () => context.push('/perfil'),
            icon: const Icon(Icons.person_outline_rounded),
          ),
        ],
      ),
      body: asyncSnapshot.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error al cargar datos: $err')),
        data: (snapshot) {
          final currency = snapshot.profile.currency;
          final currentMonth = DatePeriods.monthFor(DateTime.now());
          final monthIncomeMinor = snapshot.incomes
              .where((i) =>
                  i.status == IncomeStatus.received &&
                  currentMonth.contains(i.receivedAt ?? i.dueDate))
              .fold<int>(0, (sum, i) => sum + i.effectiveAmountMinor);
          final monthExpenseMinor = snapshot.expenses
              .where((e) => currentMonth.contains(e.date))
              .fold<int>(0, (sum, e) => sum + e.amountMinor);

          final upcomingObligations = snapshot.obligations
              .where((o) => o.status != ObligationStatus.paid)
              .take(4)
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              if (breakdown != null) _AvailableHeroCard(breakdown: breakdown),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _SummaryMiniCard(
                      label: 'Ingresos del mes',
                      money: Money(monthIncomeMinor, currency),
                      icon: Icons.south_west_rounded,
                      color: AppColors.emerald,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SummaryMiniCard(
                      label: 'Gastos del mes',
                      money: Money(monthExpenseMinor, currency),
                      icon: Icons.north_east_rounded,
                      color: AppColors.error,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Acciones rápidas', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _QuickAction(
                    icon: Icons.remove_circle_outline_rounded,
                    label: 'Gasto',
                    color: AppColors.error,
                    onTap: () => context.go('/registrar'),
                  ),
                  _QuickAction(
                    icon: Icons.add_circle_outline_rounded,
                    label: 'Ingreso',
                    color: AppColors.emerald,
                    onTap: () => context.go('/registrar?tab=1'),
                  ),
                  _QuickAction(
                    icon: Icons.receipt_long_outlined,
                    label: 'Obligación',
                    color: AppColors.warning,
                    onTap: () => context.go('/registrar?tab=2'),
                  ),
                  _QuickAction(
                    icon: Icons.savings_outlined,
                    label: 'Meta',
                    color: AppColors.emeraldSecondary,
                    onTap: () => context.go('/ahorro'),
                  ),
                ],
              ),
              if (breakdown != null && breakdown.hasDeficit) ...[
                const SizedBox(height: 18),
                MonevaCard(
                  borderColor: AppColors.warning.withValues(alpha: 0.6),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Tus obligaciones y ahorros superan tu saldo actual. Revisa tu plan para evitar atrasos.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Próximos pagos', style: Theme.of(context).textTheme.titleLarge),
                  TextButton(
                    onPressed: () => context.go('/plan'),
                    child: const Text('Ver plan'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (upcomingObligations.isEmpty)
                MonevaCard(
                  secondary: true,
                  child: Text(
                    'No tienes pagos pendientes registrados. Agrega tus recibos desde Registrar.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              else
                ...upcomingObligations.map(
                  (ob) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ObligationRow(obligation: ob, currency: currency),
                  ),
                ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Metas de ahorro', style: Theme.of(context).textTheme.titleLarge),
                  TextButton(
                    onPressed: () => context.go('/ahorro'),
                    child: const Text('Ver todas'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (snapshot.savingsGoals.isEmpty)
                MonevaCard(
                  secondary: true,
                  child: Text(
                    'Crea tu primera meta de ahorro o tu fondo de emergencias.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              else
                ...snapshot.savingsGoals.take(3).map(
                      (goal) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: MonevaCard(
                          onTap: () => context.go('/ahorro'),
                          child: Row(
                            children: [
                              ProgressRing(progress: goal.progress, size: 50, strokeWidth: 5),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(goal.name, style: Theme.of(context).textTheme.titleMedium),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${Money(goal.currentMinor, currency).format()} de ${Money(goal.targetMinor, currency).format()}',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ],
          );
        },
      ),
    );
  }
}

class _AvailableHeroCard extends StatelessWidget {
  const _AvailableHeroCard({required this.breakdown});

  final AvailableMoneyBreakdown breakdown;

  void _showBreakdownModal(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).cardTheme.color,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('¿Cómo se calcula tu dinero disponible?',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            _BreakdownLine(label: 'Saldo en cuentas', money: breakdown.totalAccountsBalance),
            _BreakdownLine(
                label: 'Reservas para obligaciones',
                money: breakdown.reservedObligations.negated()),
            _BreakdownLine(
                label: 'Metas de ahorro', money: breakdown.savingsGoalsTotal.negated()),
            _BreakdownLine(
                label: 'Fondo de emergencias', money: breakdown.emergencyFundTotal.negated()),
            const Divider(height: 24),
            _BreakdownLine(
              label: 'Dinero realmente disponible',
              money: breakdown.availableToSpend,
              highlight: true,
            ),
            const SizedBox(height: 12),
            Text(
              'Los pagos ya realizados y vinculados a un gasto no se descuentan dos veces.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return MonevaCard(
      onTap: () => _showBreakdownModal(context),
      gradient: isDark
          ? const LinearGradient(
              colors: [Color(0xFF142420), Color(0xFF121719)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            )
          : null,
      borderColor: (breakdown.hasDeficit ? AppColors.error : AppColors.emerald)
          .withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Dinero realmente disponible', style: Theme.of(context).textTheme.bodySmall),
              const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.emerald),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedMoneyText(
            money: breakdown.availableToSpend,
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: breakdown.hasDeficit ? AppColors.error : AppColors.emerald,
                ),
          ),
          const SizedBox(height: 12),
          Text(
            'Saldo total: ${breakdown.totalAccountsBalance.format()}  ·  Comprometido: ${breakdown.totalCommitted.format()}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _BreakdownLine extends StatelessWidget {
  const _BreakdownLine({
    required this.label,
    required this.money,
    this.highlight = false,
  });

  final String label;
  final Money money;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: highlight
                  ? Theme.of(context).textTheme.titleMedium
                  : Theme.of(context).textTheme.bodyMedium),
          Text(
            money.format(),
            style: TextStyle(
              fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
              color: highlight ? AppColors.emerald : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMiniCard extends StatelessWidget {
  const _SummaryMiniCard({
    required this.label,
    required this.money,
    required this.icon,
    required this.color,
  });

  final String label;
  final Money money;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return MonevaCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(label,
                    style: Theme.of(context).textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            money.format(),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 17),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 74,
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withValues(alpha: 0.3)),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 6),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _ObligationRow extends ConsumerWidget {
  const _ObligationRow({required this.obligation, required this.currency});

  final Obligation obligation;
  final dynamic currency;

  Color _statusColor(ObligationStatus s) {
    switch (s) {
      case ObligationStatus.paid:
        return AppColors.emerald;
      case ObligationStatus.overdue:
        return AppColors.error;
      case ObligationStatus.upcoming:
        return AppColors.warning;
      case ObligationStatus.pending:
      case ObligationStatus.scheduled:
        return AppColors.textSecondaryDark;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final money = Money(obligation.effectiveAmountMinor, currency);
    return MonevaCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(obligation.name, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      'Vence ${obligation.dueDate.day}/${obligation.dueDate.month}/${obligation.dueDate.year}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(
                      label: obligation.status.label,
                      color: _statusColor(obligation.status),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(money.format(), style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              if (obligation.status != ObligationStatus.paid)
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: () async {
                    await ref.read(financeControllerProvider.notifier).payObligation(
                          obligationId: obligation.id,
                          amountMinor: obligation.effectiveAmountMinor,
                          method: 'Transferencia',
                        );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${obligation.name} marcado como pagado')),
                      );
                    }
                  },
                  child: const Text('Pagar'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
