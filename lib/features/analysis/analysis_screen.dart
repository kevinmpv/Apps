import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/money/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/date_periods.dart';
import '../../core/widgets/moneva_widgets.dart';
import '../../domain/entities/entities.dart';
import '../../domain/services/financial_insights_engine.dart';
import '../shared/finance_controller.dart';

class AnalysisScreen extends ConsumerStatefulWidget {
  const AnalysisScreen({super.key});

  @override
  ConsumerState<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends ConsumerState<AnalysisScreen> {
  bool _useBiweekly = false;

  @override
  Widget build(BuildContext context) {
    final asyncSnapshot = ref.watch(financeControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Análisis'),
        actions: [
          IconButton(
            tooltip: 'Simulador financiero',
            onPressed: () => context.push('/simulador'),
            icon: const Icon(Icons.calculate_outlined),
          ),
          IconButton(
            tooltip: 'Suscripciones',
            onPressed: () => context.push('/suscripciones'),
            icon: const Icon(Icons.autorenew_rounded),
          ),
        ],
      ),
      body: asyncSnapshot.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (snapshot) {
          final currency = snapshot.profile.currency;
          final now = DateTime.now();
          final currentPeriod =
              _useBiweekly ? DatePeriods.biweeklyFor(now) : DatePeriods.monthFor(now);
          final previousPeriod = _useBiweekly
              ? DatePeriods.previousBiweekly(currentPeriod)
              : DatePeriods.shiftMonth(now, -1);

          final comparison = FinancialInsightsEngine.comparePeriods(
            currentPeriod: currentPeriod,
            previousPeriod: previousPeriod,
            incomes: snapshot.incomes,
            expenses: snapshot.expenses,
            savingsTransactions: snapshot.savingsTransactions,
            currency: currency,
          );

          final insights = FinancialInsightsEngine.generateInsights(
            comparison: comparison,
            expenses: snapshot.expenses,
            categories: snapshot.categories,
          );

          final byCategory = <String, int>{};
          for (final exp in snapshot.expenses.where((e) => currentPeriod.contains(e.date))) {
            byCategory[exp.categoryId] = (byCategory[exp.categoryId] ?? 0) + exp.amountMinor;
          }
          final balance = comparison.currentBalance;
          final expenseMinor = comparison.currentExpenses.minorUnits;
          final incomeMinor = comparison.currentIncome.minorUnits;

          final recentExpenses = snapshot.expenses.take(8).toList();
          final expectedIncomes = snapshot.incomes
              .where((i) => i.status == IncomeStatus.expected)
              .take(4)
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Mensual')),
                  ButtonSegment(value: true, label: Text('Quincenal')),
                ],
                selected: {_useBiweekly},
                onSelectionChanged: (s) => setState(() => _useBiweekly = s.first),
              ),
              const SizedBox(height: 16),
              MonevaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Balance · ${currentPeriod.label}',
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 6),
                    Text(
                      balance.format(showSign: true),
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            color: balance.minorUnits >= 0 ? AppColors.emerald : AppColors.error,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        StatusBadge(
                          label: 'Ahorro ${comparison.savingsRatePercent}%',
                          color: AppColors.emerald,
                        ),
                        if (comparison.previousExpenses.isPositive)
                          StatusBadge(
                            label:
                                'Gastos vs. ant.: ${comparison.expenseDelta.format(showSign: true)}',
                            color: comparison.expenseDelta.isPositive
                                ? AppColors.error
                                : AppColors.emerald,
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 180,
                      child: BarChart(
                        BarChartData(
                          borderData: FlBorderData(show: false),
                          gridData: const FlGridData(show: false),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, _) => Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    value.toInt() == 0 ? 'Ingresos' : 'Gastos',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          barGroups: [
                            BarChartGroupData(
                              x: 0,
                              barRods: [
                                BarChartRodData(
                                  toY: (incomeMinor / 100).clamp(0, double.infinity),
                                  color: AppColors.emerald,
                                  width: 42,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ],
                            ),
                            BarChartGroupData(
                              x: 1,
                              barRods: [
                                BarChartRodData(
                                  toY: (expenseMinor / 100).clamp(0, double.infinity),
                                  color: AppColors.error,
                                  width: 42,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (insights.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text('Observaciones automáticas', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                ...insights.map((ins) {
                  final color = ins.tone == InsightTone.positive
                      ? AppColors.emerald
                      : ins.tone == InsightTone.warning
                          ? AppColors.warning
                          : AppColors.textSecondaryDark;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MonevaCard(
                      padding: const EdgeInsets.all(14),
                      secondary: true,
                      child: Row(
                        children: [
                          Icon(Icons.insights_rounded, color: color, size: 20),
                          const SizedBox(width: 10),
                          Expanded(child: Text(ins.message)),
                        ],
                      ),
                    ),
                  );
                }),
              ],
              const SizedBox(height: 18),
              Text('Gastos por categoría', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              if (byCategory.isEmpty)
                MonevaCard(
                  secondary: true,
                  child: Text(
                    'Aún no hay gastos registrados en ${currentPeriod.label}.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              else
                ...byCategory.entries.map((entry) {
                  final cat = snapshot.categories.where((c) => c.id == entry.key).firstOrNull;
                  final ratio = expenseMinor <= 0 ? 0.0 : entry.value / expenseMinor;
                  final color = Color(cat?.colorValue ?? 0xFF00D69A);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: MonevaCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(cat?.name ?? 'Otros',
                                  style: Theme.of(context).textTheme.titleMedium),
                              Text(
                                '${Money(entry.value, currency).format()} (${(ratio * 100).round()}%)',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: ratio,
                            color: color,
                            backgroundColor: AppColors.surfaceSecondaryDark,
                            borderRadius: BorderRadius.circular(99),
                            minHeight: 6,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              if (expectedIncomes.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text('Ingresos previstos', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                ...expectedIncomes.map(
                  (inc) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MonevaCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(inc.sourceName, style: Theme.of(context).textTheme.titleMedium),
                                Text(
                                  Money(inc.expectedAmountMinor, currency).format(),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => ref
                                .read(financeControllerProvider.notifier)
                                .markIncomeReceived(inc.id),
                            child: const Text('Marcar recibido'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              if (recentExpenses.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text('Gastos recientes', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                ...recentExpenses.map(
                  (exp) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MonevaCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(exp.title, style: Theme.of(context).textTheme.titleMedium),
                                Text(
                                  '${exp.date.day}/${exp.date.month}/${exp.date.year} · ${exp.expenseType.label}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            Money(-exp.amountMinor, currency).format(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.error,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Eliminar gasto',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.delete_outline_rounded, size: 18),
                            onPressed: () => ref
                                .read(financeControllerProvider.notifier)
                                .deleteExpense(exp.id),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
