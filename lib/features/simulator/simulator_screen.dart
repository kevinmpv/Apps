import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/moneva_widgets.dart';
import '../../domain/services/available_money_calculator.dart';
import '../../domain/services/simulation_engine.dart';
import '../shared/finance_controller.dart';

class SimulatorScreen extends ConsumerStatefulWidget {
  const SimulatorScreen({super.key});

  @override
  ConsumerState<SimulatorScreen> createState() => _SimulatorScreenState();
}

class _SimulatorScreenState extends ConsumerState<SimulatorScreen> {
  int _mode = 0; // 0: Compra, 1: Cuotas, 2: Ahorro

  final _purchaseCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _downCtrl = TextEditingController();
  final _rateCtrl = TextEditingController(text: '0');
  final _monthsCtrl = TextEditingController(text: '12');
  final _targetCtrl = TextEditingController();
  final _currentSavedCtrl = TextEditingController(text: '0');
  final _monthlySaveCtrl = TextEditingController();

  @override
  void dispose() {
    _purchaseCtrl.dispose();
    _priceCtrl.dispose();
    _downCtrl.dispose();
    _rateCtrl.dispose();
    _monthsCtrl.dispose();
    _targetCtrl.dispose();
    _currentSavedCtrl.dispose();
    _monthlySaveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(financeControllerProvider).value;
    final breakdown = ref.watch(availableMoneyProvider);
    final currency = snapshot?.profile.currency ?? CurrencyCode.crc;

    return Scaffold(
      appBar: AppBar(title: const Text('Simulador financiero')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          MonevaCard(
            secondary: true,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.shield_outlined, color: AppColors.emerald, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Las simulaciones no modifican tus datos reales.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Compra')),
              ButtonSegment(value: 1, label: Text('Cuotas')),
              ButtonSegment(value: 2, label: Text('Ahorro')),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          const SizedBox(height: 18),
          if (_mode == 0) _buildPurchaseMode(context, breakdown, currency),
          if (_mode == 1) _buildInstallmentMode(context, currency),
          if (_mode == 2) _buildSavingsMode(context, currency),
        ],
      ),
    );
  }

  Widget _buildPurchaseMode(
    BuildContext context,
    AvailableMoneyBreakdown? breakdown,
    CurrencyCode currency,
  ) {
    final amount = Money.tryParse(_purchaseCtrl.text, currency);
    final result = (amount != null && amount.isPositive && breakdown != null)
        ? SimulationEngine.simulatePurchase(
            purchaseAmount: amount,
            current: breakdown,
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MonevaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('¿Puedo realizar esta compra?', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextField(
                controller: _purchaseCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Precio de la compra',
                  prefixText: '${currency.symbol} ',
                  hintText: 'Ej. 250000',
                ),
              ),
            ],
          ),
        ),
        if (result != null) ...[
          const SizedBox(height: 14),
          MonevaCard(
            borderColor: (result.compromisesObligations ? AppColors.error : AppColors.emerald)
                .withValues(alpha: 0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusBadge(
                  label: result.compromisesObligations
                      ? 'Compromete tus pagos'
                      : 'Compra segura',
                  color: result.compromisesObligations ? AppColors.error : AppColors.emerald,
                ),
                const SizedBox(height: 10),
                Text(result.message),
                const Divider(height: 22),
                _ResultRow(label: 'Disponible actual', value: result.currentAvailable.format()),
                _ResultRow(label: 'Compra simulada', value: result.purchaseAmount.negated().format()),
                _ResultRow(
                  label: 'Saldo proyectado',
                  value: result.projectedAvailable.format(),
                  color: result.compromisesObligations ? AppColors.error : AppColors.emerald,
                  bold: true,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildInstallmentMode(BuildContext context, CurrencyCode currency) {
    final price = Money.tryParse(_priceCtrl.text, currency);
    final down = Money.tryParse(_downCtrl.text, currency) ?? Money.zero(currency);
    final rate = double.tryParse(_rateCtrl.text.replaceAll(',', '.')) ?? 0.0;
    final months = int.tryParse(_monthsCtrl.text) ?? 12;

    final result = (price != null && price.isPositive)
        ? SimulationEngine.simulateInstallments(
            price: price,
            downPayment: down,
            installments: months,
            annualInterestRatePercent: rate,
            currency: currency,
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MonevaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Simulación de cuotas', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextField(
                controller: _priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Precio total',
                  prefixText: '${currency.symbol} ',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _downCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Prima (opcional)',
                  prefixText: '${currency.symbol} ',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _monthsCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'Cuotas (meses)'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _rateCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'Interés anual (%)'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (result != null) ...[
          const SizedBox(height: 14),
          MonevaCard(
            borderColor: AppColors.emerald.withValues(alpha: 0.35),
            child: Column(
              children: [
                _ResultRow(label: 'Monto financiado', value: result.financedAmount.format()),
                _ResultRow(
                  label: 'Cuota mensual estimada',
                  value: result.monthlyPayment.format(),
                  color: AppColors.emerald,
                  bold: true,
                ),
                _ResultRow(label: 'Total en intereses', value: result.totalInterest.format()),
                _ResultRow(label: 'Costo total', value: result.totalCost.format(), bold: true),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSavingsMode(BuildContext context, CurrencyCode currency) {
    final target = Money.tryParse(_targetCtrl.text, currency);
    final saved = Money.tryParse(_currentSavedCtrl.text, currency) ?? Money.zero(currency);
    final monthly = Money.tryParse(_monthlySaveCtrl.text, currency);

    final result = (target != null && target.isPositive && monthly != null && monthly.isPositive)
        ? SimulationEngine.simulateSavings(
            targetAmount: target,
            currentSaved: saved,
            monthlyContribution: monthly,
            today: DateTime.now(),
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MonevaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('¿Cuánto tardaré en ahorrar?', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              TextField(
                controller: _targetCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Meta objetivo',
                  prefixText: '${currency.symbol} ',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _currentSavedCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Ya ahorrado',
                  prefixText: '${currency.symbol} ',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _monthlySaveCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Aporte mensual',
                  prefixText: '${currency.symbol} ',
                ),
              ),
            ],
          ),
        ),
        if (result != null) ...[
          const SizedBox(height: 14),
          MonevaCard(
            borderColor: AppColors.emerald.withValues(alpha: 0.35),
            child: Column(
              children: [
                _ResultRow(
                  label: 'Tiempo estimado',
                  value: result.monthsRequired == 0
                      ? '¡Meta ya alcanzada!'
                      : '${result.monthsRequired} mes(es)',
                  color: AppColors.emerald,
                  bold: true,
                ),
                if (result.monthsRequired > 0)
                  _ResultRow(
                    label: 'Fecha aproximada',
                    value:
                        '${result.estimatedDate.day}/${result.estimatedDate.month}/${result.estimatedDate.year}',
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.label,
    required this.value,
    this.color,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          Text(
            value,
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
