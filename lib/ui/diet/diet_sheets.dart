import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/database.dart';
import '../../domain/diet.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_theme.dart';
import '../widgets/common.dart';

Future<void> showAddFoodSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => const _AddFoodSheet(),
  );
}

Future<Dish?> showDishEditor(
  BuildContext context, {
  Dish? existing,
  String? initialName,
}) {
  return showModalBottomSheet<Dish>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) =>
        _DishEditorSheet(existing: existing, initialName: initialName),
  );
}

Future<double?> showWeightSheet(BuildContext context, {double? initial}) {
  final ctrl = TextEditingController(
    text: initial == null
        ? ''
        : (initial == initial.roundToDouble()
              ? initial.toStringAsFixed(0)
              : initial.toStringAsFixed(1)),
  );
  return showModalBottomSheet<double>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      final bottom = MediaQuery.viewInsetsOf(ctx).bottom;
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Вес сегодня',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            NumericField(
              label: 'Вес, кг',
              controller: ctrl,
              decimal: true,
              onChanged: (_) {},
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Сохранить',
              onPressed: () {
                final parsed = double.tryParse(ctrl.text.replaceAll(',', '.'));
                if (parsed == null || parsed <= 0) return;
                Navigator.pop(ctx, parsed);
              },
            ),
          ],
        ),
      );
    },
  );
}

class _AddFoodSheet extends ConsumerStatefulWidget {
  const _AddFoodSheet();

  @override
  ConsumerState<_AddFoodSheet> createState() => _AddFoodSheetState();
}

class _AddFoodSheetState extends ConsumerState<_AddFoodSheet> {
  final _search = TextEditingController();
  final _qty = TextEditingController(text: '1');
  Dish? _selected;

  @override
  void dispose() {
    _search.dispose();
    _qty.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dishes = ref.watch(dishesProvider).asData?.value ?? const <Dish>[];
    final mode =
        ref.watch(dietSettingsProvider).asData?.value.mode ??
        ref.watch(appControllerProvider).dietMode;
    final query = _search.text.trim().toLowerCase();
    final matches = dishes
        .where((d) => query.isEmpty || d.name.toLowerCase().contains(query))
        .toList();
    final qty = double.tryParse(_qty.text.replaceAll(',', '.')) ?? 0;
    final total = _selected == null
        ? 0
        : (_selected!.kcalPerUnit * qty).round();
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final periodLabel = switch (mode) {
      DietMode.day => 'Добавить в день',
      DietMode.month => 'Добавить в месяц',
      _ => 'Добавить в неделю',
    };

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Добавить еду',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Text(
              'Поиск',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _search,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Начните вводить название',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              matches.isEmpty ? 'В базе нет такого блюда' : 'Уже есть в базе',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 8),
            ...matches.take(6).map((dish) {
              final on = _selected?.id == dish.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: on ? AppColors.accentSoft : AppColors.bg,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _selected = dish),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: on ? AppColors.accent : AppColors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  dish.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: on ? AppColors.accent : AppColors.fg,
                                  ),
                                ),
                                Text(
                                  '${dish.kcalPerUnit} ккал / ${dish.unitLabel}',
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            on ? 'Выбрано' : 'Выбрать',
                            style: TextStyle(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
            if (_selected != null) ...[
              const SizedBox(height: 8),
              NumericField(
                label: 'Количество',
                controller: _qty,
                decimal: true,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('Итого', style: TextStyle(color: AppColors.muted)),
                  const Spacer(),
                  Text(
                    '${NumberFormat.decimalPattern('ru').format(total)} ккал',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              PrimaryButton(
                label: periodLabel,
                onPressed: qty <= 0
                    ? null
                    : () async {
                        final dish = _selected!;
                        await ref
                            .read(databaseProvider)
                            .upsertFoodEntry(
                              FoodEntry(
                                id: AppDatabase.newId('food'),
                                dishId: dish.id,
                                name: dish.name,
                                unit: dish.unit,
                                unitLabel: dish.unitLabel,
                                kcalPerUnit: dish.kcalPerUnit,
                                quantity: qty,
                                eatenOn: DateTime.now(),
                              ),
                            );
                        if (context.mounted) Navigator.pop(context);
                      },
              ),
            ],
            const SizedBox(height: 10),
            SecondaryButton(
              label: query.isEmpty
                  ? 'Создать блюдо'
                  : 'Создать «${_search.text.trim()}»',
              onPressed: () async {
                final created = await showDishEditor(
                  context,
                  initialName: _search.text.trim(),
                );
                if (created == null || !mounted) return;
                setState(() {
                  _selected = created;
                  _search.text = created.name;
                });
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DishEditorSheet extends ConsumerStatefulWidget {
  const _DishEditorSheet({this.existing, this.initialName});

  final Dish? existing;
  final String? initialName;

  @override
  ConsumerState<_DishEditorSheet> createState() => _DishEditorSheetState();
}

class _DishEditorSheetState extends ConsumerState<_DishEditorSheet> {
  late final TextEditingController _name;
  late final TextEditingController _kcal;
  late final TextEditingController _custom;
  late DishUnit _unit;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _name = TextEditingController(
      text: existing?.name ?? widget.initialName ?? '',
    );
    _kcal = TextEditingController(
      text: existing == null ? '' : '${existing.kcalPerUnit}',
    );
    _custom = TextEditingController(text: existing?.customUnit ?? '');
    _unit = existing?.unit ?? DishUnit.pack;
  }

  @override
  void dispose() {
    _name.dispose();
    _kcal.dispose();
    _custom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              widget.existing == null ? 'Создать блюдо' : 'Изменить блюдо',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            Text(
              'Название',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 6),
            TextField(controller: _name, autofocus: widget.existing == null),
            const SizedBox(height: 14),
            Text(
              'Единица',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: DishUnit.values.map((unit) {
                final on = _unit == unit;
                return ChoiceChip(
                  label: Text(unit.label),
                  selected: on,
                  onSelected: (_) => setState(() => _unit = unit),
                  selectedColor: AppColors.accentSoft,
                  labelStyle: TextStyle(
                    color: on ? AppColors.accent : AppColors.fg,
                    fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                  ),
                  side: BorderSide(
                    color: on ? AppColors.accent : AppColors.border,
                  ),
                  backgroundColor: AppColors.bg,
                  showCheckmark: false,
                );
              }).toList(),
            ),
            if (_unit == DishUnit.custom) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _custom,
                decoration: const InputDecoration(hintText: 'Например, порция'),
              ),
            ],
            const SizedBox(height: 14),
            NumericField(
              label: 'Ккал за 1 единицу',
              controller: _kcal,
              onChanged: (_) {},
            ),
            const SizedBox(height: 10),
            Text(
              'Блюдо сохранится локально и появится в поиске.',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Сохранить блюдо',
              onPressed: () async {
                final name = _name.text.trim();
                final kcal = int.tryParse(_kcal.text.trim());
                if (name.isEmpty || kcal == null || kcal <= 0) {
                  showAppToast(context, 'Укажите название и калории');
                  return;
                }
                if (_unit == DishUnit.custom && _custom.text.trim().isEmpty) {
                  showAppToast(context, 'Укажите свою единицу');
                  return;
                }
                final dish = Dish(
                  id: widget.existing?.id ?? AppDatabase.newId('dish'),
                  name: name,
                  unit: _unit,
                  customUnit: _unit == DishUnit.custom
                      ? _custom.text.trim()
                      : null,
                  kcalPerUnit: kcal,
                );
                await ref.read(databaseProvider).upsertDish(dish);
                if (context.mounted) Navigator.pop(context, dish);
              },
            ),
          ],
        ),
      ),
    );
  }
}
