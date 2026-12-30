import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/moneva_widgets.dart';
import '../../domain/entities/entities.dart';
import '../shared/finance_controller.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  Future<void> _showAddAccountDialog(
    BuildContext context,
    WidgetRef ref,
    CurrencyCode currency,
  ) async {
    final nameCtrl = TextEditingController();
    final balanceCtrl = TextEditingController();
    var type = AccountType.bank;
    var include = true;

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
              Text('Nueva cuenta', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  hintText: 'Ej. Efectivo o Banco Nacional',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<AccountType>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Tipo de cuenta'),
                items: AccountType.values
                    .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => type = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: balanceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Saldo actual',
                  prefixText: '${currency.symbol} ',
                  hintText: '0',
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Incluir en dinero disponible'),
                value: include,
                onChanged: (v) => setState(() => include = v),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) return;
                  final balance = Money.tryParse(balanceCtrl.text, currency);
                  await ref.read(financeControllerProvider.notifier).addAccount(
                        name: name,
                        type: type,
                        balanceMinor: balance?.minorUnits ?? 0,
                        includeInAvailable: include,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Guardar cuenta'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAdjustBalanceDialog(
    BuildContext context,
    WidgetRef ref,
    Account account,
    CurrencyCode currency,
  ) async {
    final balanceCtrl = TextEditingController(
      text: (account.balanceMinor / 100).toStringAsFixed(
        account.balanceMinor % 100 == 0 ? 0 : 2,
      ),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Ajustar saldo · ${account.name}'),
        content: TextField(
          controller: balanceCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Saldo real actual',
            prefixText: '${currency.symbol} ',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              final money = Money.tryParse(balanceCtrl.text, currency);
              if (money == null) return;
              await ref.read(financeControllerProvider.notifier).updateAccountBalance(
                    accountId: account.id,
                    newBalanceMinor: money.minorUnits,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Actualizar'),
          ),
        ],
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis cuentas'),
        actions: [
          IconButton(
            tooltip: 'Agregar cuenta',
            onPressed: () => _showAddAccountDialog(context, ref, currency),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ...snapshot.accounts.map(
            (acc) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MonevaCard(
                onTap: () => _showAdjustBalanceDialog(context, ref, acc, currency),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(acc.name, style: Theme.of(context).textTheme.titleMedium),
                              Text(acc.type.label, style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                        Text(
                          Money(acc.balanceMinor, currency).format(),
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: acc.balanceMinor >= 0
                                    ? AppColors.emerald
                                    : AppColors.error,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Incluir en dinero disponible'),
                      value: acc.includeInAvailable,
                      onChanged: (_) => ref
                          .read(financeControllerProvider.notifier)
                          .toggleAccountInAvailable(acc.id),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
