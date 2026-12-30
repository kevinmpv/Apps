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

enum _CalendarFilter { all, pending, paid, overdue }

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime? _selectedDay;
  _CalendarFilter _filter = _CalendarFilter.all;

  void _shiftMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta, 1);
      _selectedDay = null;
    });
  }

  Color _colorForStatus(ObligationStatus s) {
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

  bool _matchesFilter(Obligation o) {
    switch (_filter) {
      case _CalendarFilter.all:
        return true;
      case _CalendarFilter.pending:
        return o.status == ObligationStatus.pending ||
            o.status == ObligationStatus.upcoming ||
            o.status == ObligationStatus.scheduled;
      case _CalendarFilter.paid:
        return o.status == ObligationStatus.paid;
      case _CalendarFilter.overdue:
        return o.status == ObligationStatus.overdue;
    }
  }

  Future<void> _showPayDialog(
    BuildContext context,
    Obligation obligation,
    CurrencyCode currency,
  ) async {
    final amountCtrl = TextEditingController(
      text: (obligation.effectiveAmountMinor / 100).toStringAsFixed(
        obligation.effectiveAmountMinor % 100 == 0 ? 0 : 2,
      ),
    );
    var method = 'SINPE Móvil';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Pagar ${obligation.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Monto pagado',
                  prefixText: '${currency.symbol} ',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: method,
                decoration: const InputDecoration(labelText: 'Método de pago'),
                items: const ['SINPE Móvil', 'Transferencia', 'Tarjeta', 'Efectivo']
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => method = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                final money = Money.tryParse(amountCtrl.text, currency);
                if (money == null || !money.isPositive) return;
                await ref.read(financeControllerProvider.notifier).payObligation(
                      obligationId: obligation.id,
                      amountMinor: money.minorUnits,
                      method: method,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(content: Text('${obligation.name} marcado como pagado (${money.format()})')),
                  );
                }
              },
              child: const Text('Confirmar pago'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncSnapshot = ref.watch(financeControllerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendario de pagos'),
        actions: [
          IconButton(
            tooltip: 'Nueva obligación',
            onPressed: () => context.go('/registrar?tab=2'),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: asyncSnapshot.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (snapshot) {
          final currency = snapshot.profile.currency;
          final daysInMonth = DatePeriods.daysInMonth(_visibleMonth.year, _visibleMonth.month);
          final firstWeekday = DateTime(_visibleMonth.year, _visibleMonth.month, 1).weekday;
          final leadingEmpty = firstWeekday - 1; // Monday = 1 -> 0 leading empty cells

          final monthObligations = snapshot.obligations
              .where((o) =>
                  o.dueDate.year == _visibleMonth.year &&
                  o.dueDate.month == _visibleMonth.month)
              .toList();

          final visibleObligations = monthObligations.where((o) {
            if (!_matchesFilter(o)) return false;
            if (_selectedDay != null) {
              return o.dueDate.day == _selectedDay!.day;
            }
            return true;
          }).toList()
            ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

          final totalCells = leadingEmpty + daysInMonth;
          final today = DatePeriods.dateOnly(DateTime.now());

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              MonevaCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => _shiftMonth(-1),
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Text(
                          '${DatePeriods.monthName(_visibleMonth.month)} ${_visibleMonth.year}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        IconButton(
                          onPressed: () => _shiftMonth(1),
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: const ['L', 'M', 'K', 'J', 'V', 'S', 'D']
                          .map((d) => SizedBox(
                                width: 36,
                                child: Center(
                                  child: Text(d,
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textSecondaryDark)),
                                ),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 6),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: totalCells,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 4,
                        childAspectRatio: 1.0,
                      ),
                      itemBuilder: (context, index) {
                        if (index < leadingEmpty) return const SizedBox.shrink();
                        final day = index - leadingEmpty + 1;
                        final date = DateTime(_visibleMonth.year, _visibleMonth.month, day);
                        final dayObs = monthObligations
                            .where((o) => o.dueDate.day == day)
                            .toList();
                        final isSelected = _selectedDay?.day == day &&
                            _selectedDay?.month == date.month &&
                            _selectedDay?.year == date.year;
                        final isToday = date == today;

                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            setState(() {
                              _selectedDay = isSelected ? null : date;
                            });
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.emeraldSoft
                                  : isToday
                                      ? (isDark
                                          ? AppColors.surfaceSecondaryDark
                                          : AppColors.surfaceSecondaryLight)
                                      : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              border: isSelected
                                  ? Border.all(color: AppColors.emerald, width: 1.4)
                                  : isToday
                                      ? Border.all(
                                          color: AppColors.emerald.withValues(alpha: 0.4))
                                      : null,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$day',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: isSelected || isToday
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: isSelected ? AppColors.emerald : null,
                                  ),
                                ),
                                if (dayObs.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: dayObs.take(3).map((ob) {
                                      return Container(
                                        width: 5,
                                        height: 5,
                                        margin: const EdgeInsets.symmetric(horizontal: 1),
                                        decoration: BoxDecoration(
                                          color: _colorForStatus(ob.status),
                                          shape: BoxShape.circle,
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Todos'),
                    selected: _filter == _CalendarFilter.all,
                    onSelected: (_) => setState(() => _filter = _CalendarFilter.all),
                  ),
                  ChoiceChip(
                    label: const Text('Pendientes'),
                    selected: _filter == _CalendarFilter.pending,
                    onSelected: (_) => setState(() => _filter = _CalendarFilter.pending),
                  ),
                  ChoiceChip(
                    label: const Text('Pagados'),
                    selected: _filter == _CalendarFilter.paid,
                    onSelected: (_) => setState(() => _filter = _CalendarFilter.paid),
                  ),
                  ChoiceChip(
                    label: const Text('Vencidos'),
                    selected: _filter == _CalendarFilter.overdue,
                    onSelected: (_) => setState(() => _filter = _CalendarFilter.overdue),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _selectedDay == null
                        ? 'Obligaciones del mes'
                        : 'Pagos del ${_selectedDay!.day}/${_selectedDay!.month}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (_selectedDay != null)
                    TextButton(
                      onPressed: () => setState(() => _selectedDay = null),
                      child: const Text('Ver todo el mes'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (visibleObligations.isEmpty)
                MonevaCard(
                  secondary: true,
                  child: Text(
                    'No hay obligaciones para este filtro o fecha.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              else
                ...visibleObligations.map(
                  (ob) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: MonevaCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 44,
                            decoration: BoxDecoration(
                              color: _colorForStatus(ob.status),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(ob.name, style: Theme.of(context).textTheme.titleMedium),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text(
                                      '${ob.dueDate.day}/${ob.dueDate.month} · ${ob.frequency.label}',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                    const SizedBox(width: 8),
                                    StatusBadge(
                                      label: ob.status.label,
                                      color: _colorForStatus(ob.status),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                Money(ob.effectiveAmountMinor, currency).format(),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if (ob.status != ObligationStatus.paid)
                                TextButton(
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                  ),
                                  onPressed: () => _showPayDialog(context, ob, currency),
                                  child: const Text('Pagar'),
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
