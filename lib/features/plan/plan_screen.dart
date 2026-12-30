import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_periods.dart';
import '../../core/widgets/moneva_widgets.dart';
import '../../domain/entities/entities.dart';
import '../shared/finance_controller.dart';
import 'recovery_sheet.dart';

class PlanScreen extends ConsumerWidget {
  const PlanScreen({super.key});

  Future<void> _showBudgetDialog(
    BuildContext context,
    WidgetRef ref,
    List<FinanceCategory> categories,
    CurrencyCode currency,
  ) async {
    if (categories.isEmpty) return;
    var selectedCategoryId = categories.first.id;
    var periodType = BudgetPeriodType.biweekly;
    final limitCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardTheme.color,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Presupuesto por categoría', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: selectedCategoryId,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: categories
                    .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => selectedCategoryId = v);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<BudgetPeriodType>(
                initialValue: periodType,
                decoration: const InputDecoration(labelText: 'Periodo'),
                items: BudgetPeriodType.values
                    .map((p) => DropdownMenuItem(value: p, child: Text(p.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => periodType = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: limitCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Límite del periodo',
                  prefixText: '${currency.symbol} ',
                  hintText: 'Ej. 40000',
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () async {
                  final money = Money.tryParse(limitCtrl.text, currency);
                  if (money == null || !money.isPositive) return;
                  await ref.read(financeControllerProvider.notifier).upsertBudget(
                        categoryId: selectedCategoryId,
                        limitMinor: money.minorUnits,
                        periodType: periodType,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Guardar presupuesto'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncSnapshot = ref.watch(financeControllerProvider);
    final distribution = ref.watch(currentDistributionProvider);
    final biweekly = DatePeriods.biweeklyFor(DateTime.now());
    final currentMonth = DatePeriods.monthFor(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Plan'),
        actions: [
          IconButton(
            tooltip: 'Plan de recuperación',
            onPressed: () {
              final c = asyncSnapshot.value?.profile.currency ?? CurrencyCode.crc;
              showRecoverySheet(context, c);
            },
            icon: const Icon(Icons.healing_outlined),
          ),
          IconButton(
            tooltip: 'Calendario de pagos',
            onPressed: () => context.push('/calendario'),
            icon: const Icon(Icons.calendar_month_outlined),
          ),
        ],
      ),
      body: asyncSnapshot.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (snapshot) {
          final currency = snapshot.profile.currency;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              MonevaCard(
                secondary: true,
                onTap: () => context.push('/calendario'),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(biweekly.label, style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 4),
                          Text(
                            'Distribución recomendada antes del próximo cobro.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.calendar_month_rounded, color: AppColors.emerald),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (distribution != null) ...[
                if (!distribution.isSufficient) ...[
                  MonevaCard(
                    borderColor: AppColors.error.withValues(alpha: 0.5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.error_outline_rounded, color: AppColors.error),
                            const SizedBox(width: 8),
                            Text('Déficit detectado',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(color: AppColors.error)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ...distribution.warnings.map(
                          (w) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(w, style: Theme.of(context).textTheme.bodyMedium),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                MonevaCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Resumen de distribución', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 14),
                      _PlanLine(label: 'Ingresos del periodo', money: distribution.incomeAmount, color: AppColors.emerald),
                      _PlanLine(label: 'Obligaciones próximas', money: distribution.obligationsToCover, color: AppColors.warning),
                      _PlanLine(label: 'Presupuestos variables', money: distribution.variableBudgetsTotal),
                      _PlanLine(label: 'Ahorro programado', money: distribution.scheduledSavingsTotal, color: AppColors.emeraldSecondary),
                      const Divider(height: 22),
                      _PlanLine(
                        label: 'Dinero libre para uso personal',
                        money: distribution.remainingForPersonal,
                        color: distribution.isSufficient ? AppColors.emerald : AppColors.error,
                        bold: true,
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Presupuestos por categoría', style: Theme.of(context).textTheme.titleLarge),
                  TextButton.icon(
                    onPressed: () =>
                        _showBudgetDialog(context, ref, snapshot.categories, currency),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Definir'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (snapshot.budgets.isEmpty)
                MonevaCard(
                  secondary: true,
                  child: Text(
                    'Define límites para alimentación, transporte o compras y recibe alertas al acercarte al tope.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              else
                ...snapshot.budgets.map((budget) {
                  final cat = snapshot.categories
                      .where((c) => c.id == budget.categoryId)
                      .firstOrNull;
                  final period = budget.periodType == BudgetPeriodType.biweekly
                      ? biweekly
                      : currentMonth;
                  final spentMinor = snapshot.expenses
                      .where((e) => e.categoryId == budget.categoryId && period.contains(e.date))
                      .fold<int>(0, (s, e) => s + e.amountMinor);
                  final limitMinor = budget.effectiveLimitMinor;
                  final ratio = limitMinor <= 0 ? 0.0 : spentMinor / limitMinor;
                  final isExceeded = ratio >= 1.0;
                  final isNearLimit = ratio >= 0.8 && !isExceeded;
                  final barColor = isExceeded
                      ? AppColors.error
                      : isNearLimit
                          ? AppColors.warning
                          : AppColors.emerald;
                  final remainingMinor = limitMinor - spentMinor;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: MonevaCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${cat?.name ?? 'Categoría'} · ${budget.periodType.label}',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              if (isExceeded)
                                const StatusBadge(label: 'Excedido', color: AppColors.error)
                              else if (isNearLimit)
                                const StatusBadge(label: 'Cerca del límite', color: AppColors.warning),
                              IconButton(
                                tooltip: 'Eliminar presupuesto',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                                onPressed: () => ref
                                    .read(financeControllerProvider.notifier)
                                    .deleteBudget(budget.id),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          LinearProgressIndicator(
                            value: ratio.clamp(0.0, 1.0),
                            color: barColor,
                            backgroundColor: Theme.of(context).brightness == Brightness.dark
                                ? AppColors.surfaceSecondaryDark
                                : AppColors.surfaceSecondaryLight,
                            borderRadius: BorderRadius.circular(99),
                            minHeight: 7,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Gastado: ${Money(spentMinor, currency).format()} / ${Money(limitMinor, currency).format()}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              Text(
                                remainingMinor >= 0
                                    ? 'Quedan ${Money(remainingMinor, currency).format()}'
                                    : 'Exceso ${Money(-remainingMinor, currency).format()}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: barColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Obligaciones registradas', style: Theme.of(context).textTheme.titleLarge),
                  TextButton.icon(
                    onPressed: () => context.go('/registrar?tab=2'),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Nueva'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (snapshot.obligations.isEmpty)
                MonevaEmptyState(
                  icon: Icons.calendar_today_outlined,
                  title: 'Sin obligaciones aún',
                  subtitle: 'Registra alquiler, luz, agua, internet o préstamos para planificar tus quincenas.',
                  actionLabel: 'Agregar obligación',
                  onAction: () => context.go('/registrar?tab=2'),
                )
              else
                ...snapshot.obligations.map(
                  (ob) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: MonevaCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(ob.name, style: Theme.of(context).textTheme.titleMedium),
                                const SizedBox(height: 4),
                                Text(
                                  'Vence ${ob.dueDate.day}/${ob.dueDate.month}/${ob.dueDate.year} · ${ob.frequency.label}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(Money(ob.effectiveAmountMinor, currency).format(),
                                  style: Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 4),
                              StatusBadge(
                                label: ob.status.label,
                                color: ob.status == ObligationStatus.paid
                                    ? AppColors.emerald
                                    : ob.status == ObligationStatus.overdue
                                        ? AppColors.error
                                        : AppColors.warning,
                              ),
                            ],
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

class _PlanLine extends StatelessWidget {
  const _PlanLine({
    required this.label,
    required this.money,
    this.color,
    this.bold = false,
  });

  final String label;
  final Money money;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: bold
                  ? Theme.of(context).textTheme.titleMedium
                  : Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          Text(
            money.format(),
            style: TextStyle(
              color: color,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              fontSize: bold ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }
}
