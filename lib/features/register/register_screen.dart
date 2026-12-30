import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/moneva_widgets.dart';
import '../../domain/entities/entities.dart';
import '../shared/finance_controller.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  late int _selectedTab = widget.initialTab.clamp(0, 2);

  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  String _selectedCategoryId = 'cat_food';
  ExpenseType _expenseType = ExpenseType.planned;
  RecurrenceFrequency _frequency = RecurrenceFrequency.biweekly;
  bool _markReceived = true;
  DateTime _selectedDate = DateTime.now();

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _submit() async {
    final snapshot = ref.read(financeControllerProvider).value;
    if (snapshot == null) return;
    final currency = snapshot.profile.currency;

    final title = _titleCtrl.text.trim();
    final money = Money.tryParse(_amountCtrl.text, currency);

    if (title.isEmpty || money == null || !money.isPositive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa un nombre y un monto válido mayor a 0.')),
      );
      return;
    }

    final controller = ref.read(financeControllerProvider.notifier);
    if (_selectedTab == 0) {
      await controller.addExpense(
        title: title,
        amountMinor: money.minorUnits,
        categoryId: _selectedCategoryId,
        expenseType: _expenseType,
        date: _selectedDate,
        description: _descCtrl.text,
      );
    } else if (_selectedTab == 1) {
      await controller.addIncome(
        sourceName: title,
        amountMinor: money.minorUnits,
        frequency: _frequency,
        dueDate: _selectedDate,
        markReceived: _markReceived,
        description: _descCtrl.text,
      );
    } else {
      await controller.addObligation(
        name: title,
        amountMinor: money.minorUnits,
        frequency: _frequency == RecurrenceFrequency.irregular
            ? RecurrenceFrequency.monthly
            : _frequency,
        dueDate: _selectedDate,
        categoryId: _selectedCategoryId,
      );
    }

    _titleCtrl.clear();
    _amountCtrl.clear();
    _descCtrl.clear();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _selectedTab == 0
                ? 'Gasto registrado (${money.format()})'
                : _selectedTab == 1
                    ? 'Ingreso registrado (${money.format()})'
                    : 'Obligación registrada (${money.format()})',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(financeControllerProvider).value;
    final currency = snapshot?.profile.currency;
    final categories = snapshot?.categories ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Registrar')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Gasto'), icon: Icon(Icons.north_east_rounded, size: 16)),
              ButtonSegment(value: 1, label: Text('Ingreso'), icon: Icon(Icons.south_west_rounded, size: 16)),
              ButtonSegment(value: 2, label: Text('Obligación'), icon: Icon(Icons.event_repeat_rounded, size: 16)),
            ],
            selected: {_selectedTab},
            onSelectionChanged: (s) => setState(() => _selectedTab = s.first),
          ),
          const SizedBox(height: 18),
          MonevaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedTab == 0
                      ? 'Nuevo gasto'
                      : _selectedTab == 1
                          ? 'Nuevo ingreso'
                          : 'Nueva obligación',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _titleCtrl,
                  decoration: InputDecoration(
                    labelText: _selectedTab == 1 ? 'Fuente de ingreso' : 'Concepto',
                    hintText: _selectedTab == 0
                        ? 'Ej. Supermercado'
                        : _selectedTab == 1
                            ? 'Ej. Salario quincenal'
                            : 'Ej. Recibo de electricidad',
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Monto',
                    prefixText: '${currency?.symbol ?? '₡'} ',
                    hintText: '0',
                  ),
                ),
                const SizedBox(height: 14),
                if (_selectedTab == 0 || _selectedTab == 2) ...[
                  DropdownButtonFormField<String>(
                    initialValue: categories.any((c) => c.id == _selectedCategoryId)
                        ? _selectedCategoryId
                        : (categories.isNotEmpty ? categories.first.id : null),
                    decoration: const InputDecoration(labelText: 'Categoría'),
                    items: categories
                        .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedCategoryId = v);
                    },
                  ),
                  const SizedBox(height: 14),
                ],
                if (_selectedTab == 0) ...[
                  DropdownButtonFormField<ExpenseType>(
                    initialValue: _expenseType,
                    decoration: const InputDecoration(labelText: 'Clasificación'),
                    items: ExpenseType.values
                        .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _expenseType = v);
                    },
                  ),
                  const SizedBox(height: 14),
                ],
                if (_selectedTab == 1 || _selectedTab == 2) ...[
                  DropdownButtonFormField<RecurrenceFrequency>(
                    initialValue: _frequency,
                    decoration: const InputDecoration(labelText: 'Frecuencia'),
                    items: RecurrenceFrequency.values
                        .map((f) => DropdownMenuItem(value: f, child: Text(f.label)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _frequency = v);
                    },
                  ),
                  const SizedBox(height: 14),
                ],
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(
                    '${_selectedTab == 2 ? 'Vence' : 'Fecha'}: ${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                  ),
                ),
                if (_selectedTab == 1) ...[
                  const SizedBox(height: 8),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    activeTrackColor: AppColors.emerald,
                    title: const Text('Ya recibí este ingreso'),
                    subtitle: Text(
                      'Si está desactivado, se registra como previsto.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    value: _markReceived,
                    onChanged: (v) => setState(() => _markReceived = v),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: _descCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Descripción (opcional)',
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.check_rounded),
                    label: Text(
                      _selectedTab == 0
                          ? 'Guardar gasto'
                          : _selectedTab == 1
                              ? 'Guardar ingreso'
                              : 'Guardar obligación',
                    ),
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
