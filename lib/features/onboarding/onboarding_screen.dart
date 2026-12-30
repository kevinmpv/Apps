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

class _BillTemplate {
  const _BillTemplate(this.name, this.categoryId, this.icon);
  final String name;
  final String categoryId;
  final IconData icon;
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _totalSteps = 5;

  int _step = 0;

  // Step 1: Profile & currency
  final _nameCtrl = TextEditingController();
  CurrencyCode _currency = CurrencyCode.crc;

  // Step 2: Current balance
  final _balanceCtrl = TextEditingController();

  // Step 3: Incomes & pay dates
  final _incomeNameCtrl = TextEditingController(text: 'Salario');
  final _incomeAmountCtrl = TextEditingController();
  RecurrenceFrequency _incomeFreq = RecurrenceFrequency.biweekly;
  DateTime _nextIncomeDate = DatePeriods.nextPayDate(
    from: DateTime.now(),
    payDays: const [15, 30],
  );
  bool _incomeReceived = false;
  final List<Income> _draftIncomes = [];

  // Step 4: Obligations & recurring bills
  final _billNameCtrl = TextEditingController();
  final _billAmountCtrl = TextEditingController();
  String _billCategoryId = 'cat_services';
  RecurrenceFrequency _billFreq = RecurrenceFrequency.monthly;
  DateTime _billDueDate = DateTime.now().add(const Duration(days: 7));
  int _billReminderDays = 3;
  final List<Obligation> _draftObligations = [];

  static const _billTemplates = [
    _BillTemplate('Alquiler', 'cat_housing', Icons.home_outlined),
    _BillTemplate('Electricidad', 'cat_services', Icons.bolt_outlined),
    _BillTemplate('Agua', 'cat_services', Icons.water_drop_outlined),
    _BillTemplate('Internet', 'cat_services', Icons.wifi_rounded),
    _BillTemplate('Telefonía', 'cat_services', Icons.smartphone_outlined),
    _BillTemplate('Préstamo', 'cat_other', Icons.account_balance_outlined),
  ];

  // Step 5: Variable budgets & optional first goal
  final _foodBudgetCtrl = TextEditingController();
  final _transportBudgetCtrl = TextEditingController();
  final _emergencyTargetCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    _incomeNameCtrl.dispose();
    _incomeAmountCtrl.dispose();
    _billNameCtrl.dispose();
    _billAmountCtrl.dispose();
    _foodBudgetCtrl.dispose();
    _transportBudgetCtrl.dispose();
    _emergencyTargetCtrl.dispose();
    super.dispose();
  }

  void _addDraftIncome() {
    final name = _incomeNameCtrl.text.trim();
    final money = Money.tryParse(_incomeAmountCtrl.text, _currency);
    if (name.isEmpty || money == null || !money.isPositive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Escribe el nombre del ingreso y un monto válido mayor a 0.'),
        ),
      );
      return;
    }

    final payDays = _incomeFreq == RecurrenceFrequency.biweekly
        ? const [15, 30]
        : [_nextIncomeDate.day];

    setState(() {
      _draftIncomes.add(
        Income(
          id: '',
          userId: '',
          sourceName: name,
          expectedAmountMinor: money.minorUnits,
          actualAmountMinor: _incomeReceived ? money.minorUnits : null,
          frequency: _incomeFreq,
          payDays: payDays,
          dueDate: _nextIncomeDate,
          receivedAt: _incomeReceived ? DateTime.now() : null,
          status: _incomeReceived ? IncomeStatus.received : IncomeStatus.expected,
        ),
      );
      _incomeNameCtrl.clear();
      _incomeAmountCtrl.clear();
      _incomeReceived = false;
    });
  }

  void _addDraftObligation() {
    final name = _billNameCtrl.text.trim();
    final money = Money.tryParse(_billAmountCtrl.text, _currency);
    if (name.isEmpty || money == null || !money.isPositive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Escribe el nombre del recibo/obligación y un monto válido mayor a 0.'),
        ),
      );
      return;
    }

    setState(() {
      _draftObligations.add(
        Obligation(
          id: '',
          userId: '',
          name: name,
          estimatedAmountMinor: money.minorUnits,
          frequency: _billFreq,
          dueDate: _billDueDate,
          categoryId: _billCategoryId,
          reminderDaysBefore: _billReminderDays,
        ),
      );
      _billNameCtrl.clear();
      _billAmountCtrl.clear();
    });
  }

  Future<void> _pickDate({
    required DateTime initial,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => onPicked(picked));
  }

  void _nextStep() {
    // Convenience: if user filled an income or bill but didn't tap "Agregar", auto-add it.
    if (_step == 2 && _incomeAmountCtrl.text.trim().isNotEmpty && _incomeNameCtrl.text.trim().isNotEmpty) {
      final money = Money.tryParse(_incomeAmountCtrl.text, _currency);
      if (money != null && money.isPositive) _addDraftIncome();
    }
    if (_step == 3 && _billAmountCtrl.text.trim().isNotEmpty && _billNameCtrl.text.trim().isNotEmpty) {
      final money = Money.tryParse(_billAmountCtrl.text, _currency);
      if (money != null && money.isPositive) _addDraftObligation();
    }

    if (_step < _totalSteps - 1) {
      setState(() => _step++);
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    final balance = Money.tryParse(_balanceCtrl.text, _currency)?.minorUnits ?? 0;
    final now = DateTime.now();
    final biweekly = DatePeriods.biweeklyFor(now);

    final budgets = <Budget>[];
    final food = Money.tryParse(_foodBudgetCtrl.text, _currency);
    if (food != null && food.isPositive) {
      budgets.add(
        Budget(
          id: '',
          userId: '',
          periodType: BudgetPeriodType.biweekly,
          periodStart: biweekly.start,
          periodEnd: biweekly.end,
          categoryId: 'cat_food',
          limitMinor: food.minorUnits,
        ),
      );
    }
    final transport = Money.tryParse(_transportBudgetCtrl.text, _currency);
    if (transport != null && transport.isPositive) {
      budgets.add(
        Budget(
          id: '',
          userId: '',
          periodType: BudgetPeriodType.biweekly,
          periodStart: biweekly.start,
          periodEnd: biweekly.end,
          categoryId: 'cat_transport',
          limitMinor: transport.minorUnits,
        ),
      );
    }

    SavingsGoal? emergencyGoal;
    final emergencyTarget = Money.tryParse(_emergencyTargetCtrl.text, _currency);
    if (emergencyTarget != null && emergencyTarget.isPositive) {
      emergencyGoal = SavingsGoal(
        id: '',
        userId: '',
        name: 'Fondo de emergencias',
        targetMinor: emergencyTarget.minorUnits,
        isEmergencyFund: true,
      );
    }

    await ref.read(financeControllerProvider.notifier).completeOnboardingFull(
          displayName: _nameCtrl.text,
          currency: _currency,
          initialBalanceMinor: balance,
          incomes: _draftIncomes,
          obligations: _draftObligations,
          budgets: budgets,
          initialSavingsGoal: emergencyGoal,
        );
    if (mounted) context.go('/inicio');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress = (_step + 1) / _totalSteps;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header with brand & step counter
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: AppColors.emerald.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Icon(
                      Icons.auto_graph_rounded,
                      color: AppColors.emerald,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'MONEVA',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Paso ${_step + 1} de $_totalSteps',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.emerald,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LinearProgressIndicator(
                value: progress,
                backgroundColor: isDark
                    ? AppColors.surfaceSecondaryDark
                    : AppColors.surfaceSecondaryLight,
                color: isDark ? AppColors.emerald : AppColors.emeraldSecondary,
                borderRadius: BorderRadius.circular(99),
                minHeight: 5,
              ),
              const SizedBox(height: 20),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  child: SingleChildScrollView(
                    key: ValueKey('step_$_step'),
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _buildCurrentStep(context),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (_step > 0) ...[
                    OutlinedButton(
                      onPressed: () => setState(() => _step--),
                      child: const Text('Atrás'),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _nextStep,
                      child: Text(
                        _step < _totalSteps - 1
                            ? 'Continuar'
                            : 'Finalizar y ver mi plan',
                      ),
                    ),
                  ),
                ],
              ),
              if (_step == 2 || _step == 3)
                Center(
                  child: TextButton(
                    onPressed: () => setState(() => _step++),
                    child: const Text('Saltar por ahora (lo agregaré después)'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStep(BuildContext context) {
    switch (_step) {
      case 0:
        return _buildStepProfile(context);
      case 1:
        return _buildStepBalance(context);
      case 2:
        return _buildStepIncomes(context);
      case 3:
        return _buildStepObligations(context);
      default:
        return _buildStepBudgetsAndSummary(context);
    }
  }

  Widget _buildInstructionBanner(BuildContext context, String text) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.emeraldSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.emerald.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_outline_rounded, size: 18, color: AppColors.emerald),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    height: 1.4,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepProfile(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '¡Bienvenido! Configuremos tu plan en 5 pasos',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(height: 1.2),
        ),
        const SizedBox(height: 10),
        _buildInstructionBanner(
          context,
          'En menos de 2 minutos te pediremos tu saldo, fechas de cobro y recibos fijos. Así MONEVA calculará cuánto dinero puedes gastar realmente sin quedarte corto antes de tu próximo pago.',
        ),
        MonevaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('1. ¿Cómo te llamas?', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              TextField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Ej. Kevin'),
              ),
              const SizedBox(height: 18),
              Text('2. Elige tu moneda principal', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: CurrencyCode.values.map((c) {
                  return ChoiceChip(
                    label: Text('${c.symbol} ${c.code}'),
                    selected: c == _currency,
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '¿Cuánto dinero tienes hoy?',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 10),
        _buildInstructionBanner(
          context,
          'Escribe el saldo real que tienes disponible hoy en tu cuenta bancaria o efectivo. No incluyas el límite de tus tarjetas de crédito.',
        ),
        MonevaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Saldo actual en cuenta principal (${_currency.symbol})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _balanceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  prefixText: '${_currency.symbol} ',
                  hintText: 'Ej. 300000',
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Más adelante podrás agregar más cuentas (efectivo, otras tarjetas o billeteras).',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepIncomes(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '¿Cuándo y cuánto recibes?',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 10),
        _buildInstructionBanner(
          context,
          'Indica tu salario u otras entradas de dinero y la fecha en que cobras. MONEVA usará estas fechas para saber qué recibos debes cubrir antes del próximo pago.',
        ),
        MonevaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _incomeNameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Fuente de ingreso',
                  hintText: 'Ej. Salario, comisiones, freelance',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _incomeAmountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Monto por cobro',
                  prefixText: '${_currency.symbol} ',
                  hintText: 'Ej. 250000',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<RecurrenceFrequency>(
                initialValue: _incomeFreq,
                decoration: const InputDecoration(labelText: '¿Cada cuánto te pagan?'),
                items: const [
                  RecurrenceFrequency.biweekly,
                  RecurrenceFrequency.monthly,
                  RecurrenceFrequency.weekly,
                  RecurrenceFrequency.irregular,
                ]
                    .map((f) => DropdownMenuItem(
                          value: f,
                          child: Text(
                            f == RecurrenceFrequency.biweekly
                                ? 'Quincenal (ej. 15 y 30)'
                                : f.label,
                          ),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _incomeFreq = v);
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _pickDate(
                  initial: _nextIncomeDate,
                  onPicked: (d) => _nextIncomeDate = d,
                ),
                icon: const Icon(Icons.event_available_outlined, size: 18),
                label: Text(
                  'Próximo pago: ${_nextIncomeDate.day}/${_nextIncomeDate.month}/${_nextIncomeDate.year}',
                ),
              ),
              const SizedBox(height: 6),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ya recibí este ingreso'),
                subtitle: Text(
                  'Desactívalo si es tu próximo cobro pendiente.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                value: _incomeReceived,
                onChanged: (v) => setState(() => _incomeReceived = v),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _addDraftIncome,
                  icon: const Icon(Icons.add_rounded, color: AppColors.emerald),
                  label: const Text('Agregar ingreso a la lista'),
                ),
              ),
            ],
          ),
        ),
        if (_draftIncomes.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            'Ingresos agregados (${_draftIncomes.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ..._draftIncomes.asMap().entries.map((entry) {
            final inc = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: MonevaCard(
                secondary: true,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.south_west_rounded, color: AppColors.emerald, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(inc.sourceName, style: Theme.of(context).textTheme.titleMedium),
                          Text(
                            '${Money(inc.expectedAmountMinor, _currency).format()} · ${inc.frequency.label} · ${inc.dueDate.day}/${inc.dueDate.month}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => setState(() => _draftIncomes.removeAt(entry.key)),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildStepObligations(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tus recibos y obligaciones fijas',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 10),
        _buildInstructionBanner(
          context,
          'Toca un ejemplo rápido o escribe cada pago obligatorio (alquiler, luz, agua, internet, préstamo). MONEVA reservará ese dinero y te avisará antes de que venza.',
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _billTemplates.map((tpl) {
            return ActionChip(
              avatar: Icon(tpl.icon, size: 16, color: AppColors.emerald),
              label: Text(tpl.name, style: const TextStyle(fontSize: 12)),
              onPressed: () {
                setState(() {
                  _billNameCtrl.text = tpl.name;
                  _billCategoryId = tpl.categoryId;
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        MonevaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _billNameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nombre del recibo u obligación',
                  hintText: 'Ej. Electricidad ICE',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _billAmountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Monto aproximado a pagar',
                  prefixText: '${_currency.symbol} ',
                  hintText: 'Ej. 25000',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<RecurrenceFrequency>(
                      initialValue: _billFreq,
                      decoration: const InputDecoration(labelText: 'Frecuencia'),
                      items: const [
                        RecurrenceFrequency.monthly,
                        RecurrenceFrequency.biweekly,
                        RecurrenceFrequency.weekly,
                        RecurrenceFrequency.yearly,
                      ]
                          .map((f) => DropdownMenuItem(value: f, child: Text(f.label)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _billFreq = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _billReminderDays,
                      decoration: const InputDecoration(labelText: 'Avisar antes'),
                      items: const [1, 2, 3, 5, 7]
                          .map((d) => DropdownMenuItem(value: d, child: Text('$d día(s)')))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _billReminderDays = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _pickDate(
                  initial: _billDueDate,
                  onPicked: (d) => _billDueDate = d,
                ),
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(
                  'Fecha de vencimiento: ${_billDueDate.day}/${_billDueDate.month}/${_billDueDate.year}',
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _addDraftObligation,
                  icon: const Icon(Icons.add_rounded, color: AppColors.emerald),
                  label: const Text('Agregar recibo / obligación'),
                ),
              ),
            ],
          ),
        ),
        if (_draftObligations.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            'Obligaciones agregadas (${_draftObligations.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ..._draftObligations.asMap().entries.map((entry) {
            final ob = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: MonevaCard(
                secondary: true,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.receipt_long_outlined, color: AppColors.warning, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ob.name, style: Theme.of(context).textTheme.titleMedium),
                          Text(
                            '${Money(ob.estimatedAmountMinor, _currency).format()} · Vence ${ob.dueDate.day}/${ob.dueDate.month} · Aviso ${ob.reminderDaysBefore}d antes',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => setState(() => _draftObligations.removeAt(entry.key)),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildStepBudgetsAndSummary(BuildContext context) {
    final balanceMinor = Money.tryParse(_balanceCtrl.text, _currency)?.minorUnits ?? 0;
    final obligationsMinor =
        _draftObligations.fold<int>(0, (s, o) => s + o.estimatedAmountMinor);
    final incomesMinor =
        _draftIncomes.fold<int>(0, (s, i) => s + i.expectedAmountMinor);
    final availablePreviewMinor = balanceMinor - obligationsMinor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Gastos variables y resumen',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 10),
        _buildInstructionBanner(
          context,
          'Opcional: define un monto aproximado por quincena para alimentación y transporte, y una meta para tu fondo de emergencias. Todo se puede editar después.',
        ),
        MonevaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _foodBudgetCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Alimentación (quincenal, opcional)',
                  prefixText: '${_currency.symbol} ',
                  hintText: 'Ej. 40000',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _transportBudgetCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Transporte (quincenal, opcional)',
                  prefixText: '${_currency.symbol} ',
                  hintText: 'Ej. 20000',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _emergencyTargetCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Meta de Fondo de emergencias (opcional)',
                  prefixText: '${_currency.symbol} ',
                  hintText: 'Ej. 300000',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        MonevaCard(
          borderColor: AppColors.emerald.withValues(alpha: 0.4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Vista previa de tu plan', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              _SummaryRow(
                label: 'Saldo inicial',
                value: Money(balanceMinor, _currency).format(),
              ),
              _SummaryRow(
                label: 'Ingresos registrados (${_draftIncomes.length})',
                value: Money(incomesMinor, _currency).format(),
                color: AppColors.emerald,
              ),
              _SummaryRow(
                label: 'Obligaciones a reservar (${_draftObligations.length})',
                value: Money(obligationsMinor, _currency).format(),
                color: AppColors.warning,
              ),
              const Divider(height: 20),
              _SummaryRow(
                label: 'Disponible estimado hoy',
                value: Money(availablePreviewMinor, _currency).format(),
                color: availablePreviewMinor >= 0 ? AppColors.emerald : AppColors.error,
                bold: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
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
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: bold
                  ? Theme.of(context).textTheme.titleMedium
                  : Theme.of(context).textTheme.bodyMedium,
            ),
          ),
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
