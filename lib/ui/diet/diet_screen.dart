import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/database.dart';
import '../../domain/diet.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_theme.dart';
import '../widgets/common.dart';
import 'diet_sheets.dart';

class DietScreen extends ConsumerWidget {
  const DietScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    AppColors.of(context);
    final settingsAsync = ref.watch(dietSettingsProvider);
    final entriesAsync = ref.watch(foodEntriesProvider);
    final weightsAsync = ref.watch(bodyWeightsProvider);

    return SafeArea(
      child: settingsAsync.when(
        loading: () =>
            Center(child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(child: Text('$e')),
        data: (settings) {
          final mode = settings.mode;
          return entriesAsync.when(
            loading: () => Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            ),
            error: (e, _) => Center(child: Text('$e')),
            data: (entries) {
              return weightsAsync.when(
                loading: () => Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                ),
                error: (e, _) => Center(child: Text('$e')),
                data: (weights) {
                  if (mode == DietMode.stats) {
                    return _DietStatsView(
                      settings: settings,
                      entries: entries,
                      weights: weights,
                    );
                  }
                  return _DietLogView(
                    settings: settings,
                    entries: entries,
                    weights: weights,
                    mode: mode,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _DietHeader extends StatelessWidget {
  const _DietHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: PageTitle('Диета', fontSize: 24)),
        TextButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const DietDishesScreen()),
            );
          },
          child: Text(
            'Блюда',
            style: TextStyle(
              color: AppColors.accent,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _DietLogView extends ConsumerWidget {
  const _DietLogView({
    required this.settings,
    required this.entries,
    required this.weights,
    required this.mode,
  });

  final DietSettings settings;
  final List<FoodEntry> entries;
  final List<BodyWeight> weights;
  final DietMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final todayWeight = weights
        .where((w) => dayKey(w.day) == dayKey(now))
        .firstOrNull;
    final periodEntries = entriesInPeriod(entries, mode, now);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const _DietHeader(),
        const SizedBox(height: 4),
        Text(
          mode.label,
          style: TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 12),
        if (!settings.hasTarget)
          _NoTargetCard(
            onSet: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const DietGoalScreen()),
            ),
          )
        else
          _RemainCard(
            settings: settings,
            entries: entries,
            mode: mode,
            now: now,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const DietGoalScreen()),
            ),
          ),
        const SizedBox(height: 12),
        PrimaryButton(
          label: 'Добавить еду',
          onPressed: () => showAddFoodSheet(context, ref),
        ),
        const SizedBox(height: 16),
        Text(
          switch (mode) {
            DietMode.day => 'Записи дня',
            DietMode.month => 'Записи месяца',
            _ => 'Записи недели',
          },
          style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        if (periodEntries.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Пока нет записей за этот период.',
              style: TextStyle(color: AppColors.muted),
            ),
          )
        else if (mode == DietMode.month)
          ...aggregateMonthEntries(periodEntries).map(
            (row) => _FoodRow(
              title: row.name,
              subtitle:
                  '${row.quantity == row.quantity.roundToDouble() ? row.quantity.round() : row.quantity} ${row.unitLabel} · ${DateFormat('LLLL', 'ru').format(now)}',
              kcal: row.kcal,
            ),
          )
        else
          ...periodEntries.map(
            (entry) => Dismissible(
              key: ValueKey(entry.id),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 16),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.delete, color: AppColors.danger),
              ),
              onDismissed: (_) =>
                  ref.read(databaseProvider).deleteFoodEntry(entry.id),
              child: _FoodRow(
                title: entry.name,
                subtitle:
                    '${entry.quantity == entry.quantity.roundToDouble() ? entry.quantity.round() : entry.quantity} ${entry.unitLabel} · ${_entryDate(entry.eatenOn, now)}',
                kcal: entry.kcal,
              ),
            ),
          ),
        const SizedBox(height: 12),
        _WeightCard(
          kg: todayWeight?.kg,
          onRecord: () async {
            final kg = await showWeightSheet(context, initial: todayWeight?.kg);
            if (kg == null) return;
            await ref
                .read(databaseProvider)
                .upsertBodyWeight(BodyWeight(day: DateTime.now(), kg: kg));
          },
        ),
      ],
    );
  }

  String _entryDate(DateTime date, DateTime now) {
    if (dayKey(date) == dayKey(now)) return 'сегодня';
    return DateFormat('d MMM', 'ru').format(date);
  }
}

class _RemainCard extends StatelessWidget {
  const _RemainCard({
    required this.settings,
    required this.entries,
    required this.mode,
    required this.now,
    required this.onTap,
  });

  final DietSettings settings;
  final List<FoodEntry> entries;
  final DietMode mode;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final budget = dietPeriodBudget(settings.dailyKcal!, mode, now);
    final eaten = eatenKcalInPeriod(entries, mode, now);
    final remain = budget - eaten;
    final tone = remainTone(remain, budget);
    final color = switch (tone) {
      RemainTone.over => AppColors.danger,
      RemainTone.warn => AppColors.warn,
      RemainTone.ok => AppColors.accent,
    };
    final caption = switch (mode) {
      DietMode.day => remain < 0 ? 'ПРЕВЫШЕНИЕ СЕГОДНЯ' : 'ОСТАЛОСЬ СЕГОДНЯ',
      DietMode.month =>
        remain < 0
            ? 'ПРЕВЫШЕНИЕ ЗА ${DateFormat('LLLL', 'ru').format(now).toUpperCase()}'
            : 'ОСТАЛОСЬ В ЭТОМ МЕСЯЦЕ',
      _ => remain < 0 ? 'ПРЕВЫШЕНИЕ НА ЭТОЙ НЕДЕЛЕ' : 'ОСТАЛОСЬ НА ЭТОЙ НЕДЕЛЕ',
    };
    final remainText = remain < 0
        ? '−${NumberFormat.decimalPattern('ru').format(remain.abs())}'
        : NumberFormat.decimalPattern('ru').format(remain);
    final ratio = budget <= 0 ? 0.0 : (eaten / budget).clamp(0.0, 1.0);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                caption,
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                remainText,
                style: TextStyle(
                  color: color,
                  fontSize: 40,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${NumberFormat.decimalPattern('ru').format(eaten)} / ${NumberFormat.decimalPattern('ru').format(budget)} ккал',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 8,
                  backgroundColor: AppColors.border,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoTargetCard extends StatelessWidget {
  const _NoTargetCard({required this.onSet});

  final VoidCallback onSet;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Цель ещё не задана',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'Укажите, сколько калорий можно съедать в день. Калькулятора нормы нет — число задаёте сами.',
            style: TextStyle(color: AppColors.muted, height: 1.35),
          ),
          const SizedBox(height: 14),
          PrimaryButton(label: 'Указать цель', onPressed: onSet),
        ],
      ),
    );
  }
}

class _FoodRow extends StatelessWidget {
  const _FoodRow({
    required this.title,
    required this.subtitle,
    required this.kcal,
  });

  final String title;
  final String subtitle;
  final int kcal;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          Text(
            NumberFormat.decimalPattern('ru').format(kcal),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _WeightCard extends StatelessWidget {
  const _WeightCard({required this.kg, required this.onRecord});

  final double? kg;
  final VoidCallback onRecord;

  @override
  Widget build(BuildContext context) {
    final label = kg == null
        ? '—'
        : '${kg == kg!.roundToDouble() ? kg!.toStringAsFixed(0) : kg!.toStringAsFixed(1)} кг';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Вес сегодня',
                  style: TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onRecord,
            child: Text(
              'Записать',
              style: TextStyle(
                color: AppColors.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DietGoalScreen extends ConsumerStatefulWidget {
  const DietGoalScreen({super.key});

  @override
  ConsumerState<DietGoalScreen> createState() => _DietGoalScreenState();
}

class _DietGoalScreenState extends ConsumerState<DietGoalScreen> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    final kcal = ref.read(dietSettingsProvider).asData?.value.dailyKcal;
    _ctrl = TextEditingController(text: kcal == null ? '' : '$kcal');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AppColors.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.arrow_back, color: AppColors.fg),
                ),
                const Expanded(child: PageTitle('Цель', fontSize: 24)),
              ],
            ),
            const SizedBox(height: 12),
            NumericField(
              label: 'Дневная цель, ккал',
              controller: _ctrl,
              onChanged: (_) {},
            ),
            const SizedBox(height: 18),
            Text(
              'Как считается лимит',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 6),
            Text(
              'Цель × дни периода',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Режим дня, недели или месяца выбирается долгим нажатием на таб «Диета».',
              style: TextStyle(color: AppColors.muted, height: 1.35),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Сохранить',
              onPressed: () async {
                final kcal = int.tryParse(_ctrl.text.trim());
                if (kcal == null || kcal <= 0) {
                  showAppToast(context, 'Укажите дневную цель');
                  return;
                }
                await ref.read(databaseProvider).setDietDailyKcal(kcal);
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class DietDishesScreen extends ConsumerStatefulWidget {
  const DietDishesScreen({super.key});

  @override
  ConsumerState<DietDishesScreen> createState() => _DietDishesScreenState();
}

class _DietDishesScreenState extends ConsumerState<DietDishesScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AppColors.of(context);
    final dishes = ref.watch(dishesProvider).asData?.value ?? const <Dish>[];
    final query = _search.text.trim().toLowerCase();
    final filtered = dishes
        .where((d) => query.isEmpty || d.name.toLowerCase().contains(query))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.arrow_back, color: AppColors.fg),
                ),
                const Expanded(child: PageTitle('Блюда', fontSize: 24)),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Начните вводить название',
              ),
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              label: 'Создать блюдо',
              onPressed: () => showDishEditor(context),
            ),
            const SizedBox(height: 12),
            ...filtered.map((dish) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => showDishEditor(context, existing: dish),
                    onLongPress: () async {
                      final ok = await confirmDialog(
                        context,
                        title: 'Удалить блюдо?',
                        message:
                            '«${dish.name}» пропадёт из базы. Уже записанные порции останутся.',
                        confirmLabel: 'Удалить',
                        destructive: true,
                      );
                      if (!ok) return;
                      await ref.read(databaseProvider).deleteDish(dish.id);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  dish.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${dish.unitLabel} · правка и удаление',
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${dish.kcalPerUnit}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _DietStatsView extends StatelessWidget {
  const _DietStatsView({
    required this.settings,
    required this.entries,
    required this.weights,
  });

  final DietSettings settings;
  final List<FoodEntry> entries;
  final List<BodyWeight> weights;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final weeks = weeklyKcalSeries(entries, now);
    final avg = weeks.isEmpty
        ? 0
        : (weeks.fold(0.0, (s, p) => s + p.$2) / weeks.length).round();
    final weekBudget = settings.hasTarget
        ? dietPeriodBudget(settings.dailyKcal!, DietMode.week, now)
        : 0;
    final deficit = settings.hasTarget ? avg - weekBudget : 0;
    final latest = weights.isEmpty ? null : weights.last;
    final delta = weightDeltaKg(weights, now);
    final weightPoints = weights
        .where(
          (w) =>
              !w.day.isBefore(dateOnly(now).subtract(const Duration(days: 30))),
        )
        .map((w) => (w.day, w.kg))
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const _DietHeader(),
        const SizedBox(height: 4),
        Text(
          'Статистика · неделя',
          style: TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 12),
        _MiniChartCard(
          title: 'Калории по неделям',
          points: weeks,
          unit: 'ккал',
        ),
        const SizedBox(height: 12),
        _PairSummary(
          leftLabel: 'Среднее за неделю',
          leftValue: '${NumberFormat.decimalPattern('ru').format(avg)} ккал',
          rightLabel: 'Дефицит',
          rightValue: settings.hasTarget
              ? '${deficit > 0
                    ? '+'
                    : deficit < 0
                    ? '−'
                    : ''}${NumberFormat.decimalPattern('ru').format(deficit.abs())} ккал'
              : '—',
          rightColor: !settings.hasTarget
              ? AppColors.fg
              : deficit > 0
              ? AppColors.danger
              : AppColors.accent,
        ),
        const SizedBox(height: 12),
        _MiniChartCard(
          title: 'Вес тела',
          points: weightPoints,
          unit: 'кг',
          precise: true,
        ),
        const SizedBox(height: 12),
        _PairSummary(
          leftLabel: 'Сейчас',
          leftValue: latest == null
              ? '—'
              : '${latest.kg.toStringAsFixed(latest.kg == latest.kg.roundToDouble() ? 0 : 1)} кг',
          rightLabel: 'За 30 дней',
          rightValue: delta == null
              ? '—'
              : '${delta > 0
                    ? '+'
                    : delta < 0
                    ? '−'
                    : ''}${delta.abs().toStringAsFixed(1)} кг',
          rightColor: AppColors.accent,
        ),
      ],
    );
  }
}

class _PairSummary extends StatelessWidget {
  const _PairSummary({
    required this.leftLabel,
    required this.leftValue,
    required this.rightLabel,
    required this.rightValue,
    required this.rightColor,
  });

  final String leftLabel;
  final String leftValue;
  final String rightLabel;
  final String rightValue;
  final Color rightColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  leftLabel,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  leftValue,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rightLabel,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  rightValue,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: rightColor,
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

class _MiniChartCard extends StatelessWidget {
  const _MiniChartCard({
    required this.title,
    required this.points,
    required this.unit,
    this.precise = false,
  });

  final String title;
  final List<(DateTime, double)> points;
  final String unit;
  final bool precise;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 188,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: points.isEmpty
                ? Center(
                    child: Text(
                      'Пока нет данных',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  )
                : LineChart(
                    LineChartData(
                      minY: precise
                          ? (points
                                        .map((p) => p.$2)
                                        .reduce((a, b) => a < b ? a : b) -
                                    1)
                                .clamp(0, double.infinity)
                          : 0,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) =>
                            FlLine(color: AppColors.border, strokeWidth: 1),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 36,
                            getTitlesWidget: (v, _) => Text(
                              precise
                                  ? v.toStringAsFixed(0)
                                  : (v >= 1000
                                        ? '${(v / 1000).toStringAsFixed(0)}к'
                                        : v.toStringAsFixed(0)),
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: [
                            for (var i = 0; i < points.length; i++)
                              FlSpot(i.toDouble(), points[i].$2),
                          ],
                          color: AppColors.accent,
                          barWidth: 2.4,
                          dotData: const FlDotData(show: true),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
