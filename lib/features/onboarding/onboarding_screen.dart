import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/moneva_widgets.dart';
import '../shared/finance_controller.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _nameCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController();
  CurrencyCode _currency = CurrencyCode.crc;
  int _step = 0;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final parsedBalance = Money.tryParse(_balanceCtrl.text, _currency);
    await ref.read(financeControllerProvider.notifier).completeOnboarding(
          displayName: _nameCtrl.text,
          currency: _currency,
          initialBalanceMinor: parsedBalance?.minorUnits ?? 0,
        );
    if (mounted) context.go('/inicio');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.emerald.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Icon(Icons.auto_graph_rounded, color: AppColors.emerald),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'MONEVA',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              LinearProgressIndicator(
                value: (_step + 1) / 2,
                backgroundColor:
                    isDark ? AppColors.surfaceSecondaryDark : AppColors.surfaceSecondaryLight,
                color: isDark ? AppColors.emerald : AppColors.emeraldSecondary,
                borderRadius: BorderRadius.circular(99),
                minHeight: 5,
              ),
              const SizedBox(height: 32),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  child: _step == 0 ? _buildStepWelcome(context) : _buildStepBalance(context),
                ),
              ),
              Row(
                children: [
                  if (_step > 0) ...[
                    OutlinedButton(
                      onPressed: () => setState(() => _step = 0),
                      child: const Text('Atrás'),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        if (_step == 0) {
                          setState(() => _step = 1);
                        } else {
                          _finish();
                        }
                      },
                      child: Text(_step == 0 ? 'Continuar' : 'Comenzar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepWelcome(BuildContext context) {
    return Column(
      key: const ValueKey('step_0'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tu asistente de\nfinanzas personales',
          style: Theme.of(context).textTheme.displaySmall?.copyWith(fontSize: 30, height: 1.15),
        ),
        const SizedBox(height: 12),
        Text(
          'Organiza tus ingresos, anticipa tus pagos y conoce cuánto dinero tienes realmente disponible.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 14, height: 1.45),
        ),
        const SizedBox(height: 28),
        MonevaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('¿Cómo te llamas?', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              TextField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Ej. Kevin'),
              ),
              const SizedBox(height: 18),
              Text('Moneda principal', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: CurrencyCode.values.map((c) {
                  final selected = c == _currency;
                  return ChoiceChip(
                    label: Text('${c.symbol} ${c.code}'),
                    selected: selected,
                    selectedColor: AppColors.emeraldSoft,
                    onSelected: (_) => setState(() => _currency = c),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepBalance(BuildContext context) {
    return Column(
      key: const ValueKey('step_1'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Saldo actual en\ntu cuenta principal',
          style: Theme.of(context).textTheme.displaySmall?.copyWith(fontSize: 28, height: 1.15),
        ),
        const SizedBox(height: 12),
        Text(
          'Podrás agregar más cuentas, ingresos quincenales y obligaciones en cualquier momento. Si prefieres empezar en cero, déjalo vacío.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 14, height: 1.45),
        ),
        const SizedBox(height: 28),
        MonevaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Saldo inicial (${_currency.symbol})', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              TextField(
                controller: _balanceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  prefixText: '${_currency.symbol} ',
                  hintText: '0',
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Todos los cálculos usan enteros exactos para evitar errores de redondeo.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
