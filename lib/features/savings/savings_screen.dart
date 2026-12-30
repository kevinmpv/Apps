import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/moneva_widgets.dart';
import '../../domain/entities/entities.dart';
import '../../domain/services/financial_insights_engine.dart';
import '../shared/finance_controller.dart';

class SavingsScreen extends ConsumerWidget {
  const SavingsScreen({super.key});

  Future<void> _showCreateGoalDialog(BuildContext context, WidgetRef ref, CurrencyCode currency) async {
    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    final monthlyCtrl = TextEditingController();
    var isEmergency = false;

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
              Text('Nueva meta de ahorro', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nombre', hintText: 'Ej. Viaje'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: targetCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Monto objetivo',
                  prefixText: '${currency.symbol} ',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: monthlyCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Aporte programado (opcional)',
                  prefixText: '${currency.symbol} ',
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Es fondo de emergencias'),
                value: isEmergency,
                onChanged: (v) => setState(() => isEmergency = v),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  final target = Money.tryParse(targetCtrl.text, currency);
                  final scheduled = Money.tryParse(monthlyCtrl.text, currency);
                  if (name.isEmpty || target == null || !target.isPositive) return;
                  await ref.read(financeControllerProvider.notifier).addSavingsGoal(
                        name: name,
                        targetMinor: target.minorUnits,
                        scheduledContributionMinor: scheduled?.minorUnits ?? 0,
                        isEmergencyFund: isEmergency,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Crear meta'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showMoveDialog(
    BuildContext context,
    WidgetRef ref,
    SavingsGoal goal,
    SavingsTransactionType type,
    CurrencyCode currency,
  ) async {
    final amountCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(type == SavingsTransactionType.deposit
            ? 'Aportar a ${goal.name}'
            : 'Retirar de ${goal.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Monto',
                prefixText: '${currency.symbol} ',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'Motivo (opcional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              final money = Money.tryParse(amountCtrl.text, currency);
              if (money == null || !money.isPositive) return;
              await ref.read(financeControllerProvider.notifier).recordSavingsTransaction(
                    goalId: goal.id,
                    type: type,
                    amountMinor: money.minorUnits,
                    reason: reasonCtrl.text,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
  }

  void _showHistorySheet(
    BuildContext context,
    SavingsGoal goal,
    List<SavingsTransaction> txs,
    CurrencyCode currency,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).cardTheme.color,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Historial · ${goal.name}', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (txs.isEmpty)
              Text('Aún no hay aportes ni retiros en esta meta.',
                  style: Theme.of(ctx).textTheme.bodySmall)
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: txs.length,
                  separatorBuilder: (_, _) => const Divider(height: 16),
                  itemBuilder: (ctx, i) {
                    final tx = txs[i];
                    final isDeposit = tx.type == SavingsTransactionType.deposit;
                    return Row(
                      children: [
                        Icon(
                          isDeposit ? Icons.south_west_rounded : Icons.north_east_rounded,
                          color: isDeposit ? AppColors.emerald : AppColors.error,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(tx.reason ?? tx.type.label,
                                  style: Theme.of(ctx).textTheme.bodyMedium),
                              Text(
                                '${tx.date.day}/${tx.date.month}/${tx.date.year}',
                                style: Theme.of(ctx).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          Money(isDeposit ? tx.amountMinor : -tx.amountMinor, currency)
                              .format(showSign: true),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: isDeposit ? AppColors.emerald : AppColors.error,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncSnapshot = ref.watch(financeControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ahorro'),
        actions: [
          IconButton(
            tooltip: 'Nueva meta',
            onPressed: () {
              final c = asyncSnapshot.value?.profile.currency ?? CurrencyCode.crc;
              _showCreateGoalDialog(context, ref, c);
            },
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: asyncSnapshot.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (snapshot) {
          final currency = snapshot.profile.currency;
          final totalSaved = snapshot.savingsGoals.fold<int>(0, (s, g) => s + g.currentMinor);

          if (snapshot.savingsGoals.isEmpty) {
            return MonevaEmptyState(
              icon: Icons.savings_outlined,
              title: 'Empieza a ahorrar con propósito',
              subtitle: 'Crea metas independientes y un fondo de emergencias separado.',
              actionLabel: 'Crear primera meta',
              onAction: () => _showCreateGoalDialog(context, ref, currency),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              MonevaCard(
                borderColor: AppColors.emerald.withValues(alpha: 0.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ahorro total acumulado', style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 6),
                    AnimatedMoneyText(
                      money: Money(totalSaved, currency),
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(color: AppColors.emerald),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              ...snapshot.savingsGoals.map((goal) {
                final goalTxs = snapshot.savingsTransactions
                    .where((t) => t.goalId == goal.id)
                    .toList();
                final rec = FinancialInsightsEngine.recommendedMonthlySaving(
                  goal: goal,
                  today: DateTime.now(),
                  currency: currency,
                );

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: MonevaCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ProgressRing(
                              progress: goal.progress,
                              size: 58,
                              color: goal.isEmergencyFund ? AppColors.warning : AppColors.emerald,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(goal.name,
                                            style: Theme.of(context).textTheme.titleMedium),
                                      ),
                                      if (goal.isEmergencyFund)
                                        const StatusBadge(
                                          label: 'Emergencias',
                                          color: AppColors.warning,
                                        ),
                                      IconButton(
                                        tooltip: 'Ver historial',
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(Icons.history_rounded, size: 19),
                                        onPressed: () =>
                                            _showHistorySheet(context, goal, goalTxs, currency),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '${Money(goal.currentMinor, currency).format()} de ${Money(goal.targetMinor, currency).format()}',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  if (rec != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 3),
                                      child: Text(
                                        'Aporte sugerido: ${rec.format()}/mes',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.emerald,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _showMoveDialog(
                                  context,
                                  ref,
                                  goal,
                                  SavingsTransactionType.withdrawal,
                                  currency,
                                ),
                                icon: const Icon(Icons.remove, size: 16),
                                label: const Text('Retirar'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _showMoveDialog(
                                  context,
                                  ref,
                                  goal,
                                  SavingsTransactionType.deposit,
                                  currency,
                                ),
                                icon: const Icon(Icons.add, size: 16),
                                label: const Text('Aportar'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
