import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/moneva_widgets.dart';
import '../../domain/services/reminder_planner.dart';
import '../shared/finance_controller.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Color _colorForSeverity(AlertSeverity s) {
    switch (s) {
      case AlertSeverity.critical:
        return AppColors.error;
      case AlertSeverity.warning:
        return AppColors.warning;
      case AlertSeverity.info:
        return AppColors.emerald;
    }
  }

  IconData _iconForSeverity(AlertSeverity s) {
    switch (s) {
      case AlertSeverity.critical:
        return Icons.error_outline_rounded;
      case AlertSeverity.warning:
        return Icons.notifications_active_outlined;
      case AlertSeverity.info:
        return Icons.autorenew_rounded;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(liveAlertsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificaciones y alertas'),
        actions: [
          IconButton(
            tooltip: 'Configurar avisos',
            onPressed: () => context.push('/perfil'),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: alerts.isEmpty
          ? const MonevaEmptyState(
              icon: Icons.check_circle_outline_rounded,
              title: 'Todo al día',
              subtitle:
                  'No tienes pagos vencidos, renovaciones próximas ni presupuestos cerca del límite.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: alerts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final alert = alerts[index];
                final color = _colorForSeverity(alert.severity);
                return MonevaCard(
                  borderColor: color.withValues(alpha: 0.35),
                  onTap: () => context.push(alert.targetRoute),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(_iconForSeverity(alert.severity), color: color),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(alert.title, style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 4),
                            Text(alert.body, style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondaryDark),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
