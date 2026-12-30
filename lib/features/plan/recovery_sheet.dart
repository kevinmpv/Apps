import 'package:flutter/material.dart';

import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import '../../core/theme/app_colors.dart';
import '../../domain/services/budget_recovery_engine.dart';

Future<void> showRecoverySheet(BuildContext context, CurrencyCode currency) async {
  final amountCtrl = TextEditingController();
  var months = 3;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).cardTheme.color,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final money = Money.tryParse(amountCtrl.text, currency);
        final plan = (money != null && money.isPositive)
            ? BudgetRecoveryEngine.proposePlan(
                amountToRecover: money,
                startMonth: DateTime(DateTime.now().year, DateTime.now().month + 1, 1),
                months: months,
              )
            : const <RecoveryInstallment>[];

        return Padding(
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
              Text('Plan de recuperación presupuestaria',
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                'Calcula cómo ajustar tu presupuesto en los próximos meses sin registrar un segundo gasto.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Monto extraordinario a recuperar',
                  prefixText: '${currency.symbol} ',
                  hintText: 'Ej. 15000',
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Text('Meses:'),
                  Expanded(
                    child: Slider(
                      value: months.toDouble(),
                      min: 2,
                      max: 6,
                      divisions: 4,
                      label: '$months meses',
                      activeColor: AppColors.emerald,
                      onChanged: (v) => setState(() => months = v.round()),
                    ),
                  ),
                  Text('$months', style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
              if (plan.isNotEmpty) ...[
                const Divider(height: 20),
                ...plan.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(item.periodLabel),
                        Text(
                          item.adjustmentAmount.format(),
                          style: const TextStyle(
                            color: AppColors.emerald,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cerrar'),
              ),
            ],
          ),
        );
      },
    ),
  );
}
