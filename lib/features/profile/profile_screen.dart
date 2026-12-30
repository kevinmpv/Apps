import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/money/currency.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/moneva_widgets.dart';
import '../../domain/services/csv_export_service.dart';
import '../../domain/services/pdf_export_service.dart';
import '../shared/finance_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _showAddCategoryDialog(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nueva categoría'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(
            labelText: 'Nombre',
            hintText: 'Ej. Mascotas',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              await ref.read(financeControllerProvider.notifier).addCustomCategory(name: name);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Agregar'),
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
    final profile = snapshot.profile;
    final notifier = ref.read(financeControllerProvider.notifier);
    final customCategories = snapshot.categories.where((c) => !c.isDefault).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil y configuración')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          MonevaCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.emeraldSoft,
                  child: Text(
                    profile.displayName.isNotEmpty ? profile.displayName[0].toUpperCase() : 'M',
                    style: const TextStyle(
                      color: AppColors.emerald,
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(profile.displayName, style: Theme.of(context).textTheme.titleLarge),
                      Text(
                        '${profile.country} · ${profile.currency.code} (${profile.currency.symbol})',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          MonevaCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.account_balance_wallet_outlined, color: AppColors.emerald),
              title: const Text('Mis cuentas'),
              subtitle: Text('${snapshot.accounts.length} cuenta(s) registradas'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/cuentas'),
            ),
          ),
          const SizedBox(height: 12),
          MonevaCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.file_download_outlined, color: AppColors.emerald),
              title: const Text('Exportar datos (CSV)'),
              subtitle: const Text('Ingresos, gastos, obligaciones y suscripciones'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                final csv = CsvExportService.exportAllMovements(snapshot);
                await Clipboard.setData(ClipboardData(text: csv));
                if (context.mounted) {
                  showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Informe CSV listo'),
                      content: SizedBox(
                        width: double.maxFinite,
                        child: SingleChildScrollView(
                          child: SelectableText(
                            csv,
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                          ),
                        ),
                      ),
                      actions: [
                        ElevatedButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Copiado al portapapeles'),
                        ),
                      ],
                    ),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 12),
          MonevaCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.emerald),
              title: const Text('Generar informe PDF'),
              subtitle: const Text('Resumen financiero A4 listo para compartir'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                final bytes = await PdfExportService.buildFinancialReport(snapshot);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Informe PDF generado correctamente (${(bytes.length / 1024).toStringAsFixed(1)} KB).',
                      ),
                    ),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 16),
          MonevaCard(
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Modo oscuro (Dark Premium)'),
                  value: profile.isDarkMode,
                  onChanged: (_) => notifier.toggleThemeMode(),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Moneda principal'),
                  trailing: DropdownButton<CurrencyCode>(
                    value: profile.currency,
                    underline: const SizedBox.shrink(),
                    items: CurrencyCode.values
                        .map((c) => DropdownMenuItem(value: c, child: Text('${c.symbol} ${c.code}')))
                        .toList(),
                    onChanged: (c) {
                      if (c != null) notifier.updateProfile(currency: c);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          MonevaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Categorías personalizadas',
                        style: Theme.of(context).textTheme.titleMedium),
                    TextButton.icon(
                      onPressed: () => _showAddCategoryDialog(context, ref),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Crear'),
                    ),
                  ],
                ),
                if (customCategories.isEmpty)
                  Text(
                    'Puedes crear categorías propias y eliminarlas si no tienen movimientos.',
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: customCategories.map((cat) {
                      return InputChip(
                        label: Text(cat.name),
                        onDeleted: () async {
                          final ok = await notifier.deleteCustomCategory(cat.id);
                          if (!ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'No se puede eliminar: tiene movimientos o presupuestos asociados.',
                                ),
                              ),
                            );
                          }
                        },
                      );
                    }).toList(),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          MonevaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Notificaciones', style: Theme.of(context).textTheme.titleMedium),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Recordatorios de pagos'),
                  value: profile.notificationPreferences.paymentReminders,
                  onChanged: (v) => notifier.updateProfile(
                    notificationPreferences:
                        profile.notificationPreferences.copyWith(paymentReminders: v),
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Alertas presupuestarias'),
                  value: profile.notificationPreferences.budgetAlerts,
                  onChanged: (v) => notifier.updateProfile(
                    notificationPreferences:
                        profile.notificationPreferences.copyWith(budgetAlerts: v),
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Seguimiento de ahorros'),
                  value: profile.notificationPreferences.savingsUpdates,
                  onChanged: (v) => notifier.updateProfile(
                    notificationPreferences:
                        profile.notificationPreferences.copyWith(savingsUpdates: v),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
