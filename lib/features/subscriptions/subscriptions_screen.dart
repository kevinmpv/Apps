import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/moneva_widgets.dart';
import '../../domain/entities/entities.dart';
import '../shared/finance_controller.dart';

class SubscriptionsScreen extends ConsumerWidget {
  const SubscriptionsScreen({super.key});

  Future<void> _showAddDialog(
    BuildContext context,
    WidgetRef ref,
    CurrencyCode currency,
  ) async {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    var freq = RecurrenceFrequency.monthly;
    var renewal = DateTime.now().add(const Duration(days: 30));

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
              Text('Nueva suscripción', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Servicio',
                  hintText: 'Ej. Streaming o gimnasio',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Monto',
                  prefixText: '${currency.symbol} ',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<RecurrenceFrequency>(
                initialValue: freq,
                decoration: const InputDecoration(labelText: 'Frecuencia'),
                items: const [
                  RecurrenceFrequency.weekly,
                  RecurrenceFrequency.biweekly,
                  RecurrenceFrequency.monthly,
                  RecurrenceFrequency.yearly,
                ]
                    .map((f) => DropdownMenuItem(value: f, child: Text(f.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => freq = v);
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: renewal,
                    firstDate: DateTime.now(),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null) setState(() => renewal = picked);
                },
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text('Renovación: ${renewal.day}/${renewal.month}/${renewal.year}'),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  final money = Money.tryParse(amountCtrl.text, currency);
                  if (name.isEmpty || money == null || !money.isPositive) return;
                  await ref.read(financeControllerProvider.notifier).addSubscription(
                        name: name,
                        amountMinor: money.minorUnits,
                        frequency: freq,
                        nextRenewalDate: renewal,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Guardar suscripción'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(financeControllerProvider).value;
    if (snapshot == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final currency = snapshot.profile.currency;
    final active = snapshot.subscriptions.where((s) => s.isActive).toList();
    final monthlyTotalMinor =
        active.fold<int>(0, (s, sub) => s + sub.monthlyEquivalentMinor);
    final yearlyTotalMinor =
        active.fold<int>(0, (s, sub) => s + sub.yearlyEquivalentMinor);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Suscripciones'),
        actions: [
          IconButton(
            tooltip: 'Agregar suscripción',
            onPressed: () => _showAddDialog(context, ref, currency),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: snapshot.subscriptions.isEmpty
          ? MonevaEmptyState(
              icon: Icons.autorenew_rounded,
              title: 'Sin suscripciones registradas',
              subtitle:
                  'Controla tus cobros recurrentes y conoce cuánto representan al mes y al año.',
              actionLabel: 'Agregar suscripción',
              onAction: () => _showAddDialog(context, ref, currency),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: MonevaCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Costo mensual', style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: 6),
                            Text(
                              Money(monthlyTotalMinor, currency).format(),
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: AppColors.warning,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: MonevaCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Proyección anual', style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: 6),
                            Text(
                              Money(yearlyTotalMinor, currency).format(),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                ...snapshot.subscriptions.map((sub) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: MonevaCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(sub.name, style: Theme.of(context).textTheme.titleMedium),
                                Text(
                                  '${Money(sub.amountMinor, currency).format()} · ${sub.frequency.label} · Renueva ${sub.nextRenewalDate.day}/${sub.nextRenewalDate.month}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Switch.adaptive(
                            value: sub.isActive,
                            onChanged: (_) => ref
                                .read(financeControllerProvider.notifier)
                                .toggleSubscriptionActive(sub.id),
                          ),
                          IconButton(
                            tooltip: 'Eliminar',
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.delete_outline_rounded, size: 18),
                            onPressed: () => ref
                                .read(financeControllerProvider.notifier)
                                .deleteSubscription(sub.id),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
