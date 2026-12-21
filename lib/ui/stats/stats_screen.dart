import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../domain/calc.dart';
import '../../domain/models.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_theme.dart';
import '../guide/user_guide.dart';
import '../widgets/common.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = ref.watch(appControllerProvider);
    final historyAsync = ref.watch(historyProvider);
    final namesAsync = ref.watch(exerciseNamesProvider);
    AppColors.of(context);

    final body = historyAsync.when(
      loading: () =>
          Center(child: CircularProgressIndicator(color: AppColors.accent)),
      error: (e, _) => Center(child: Text('$e')),
      data: (history) {
        return namesAsync.when(
          loading: () =>
              Center(child: CircularProgressIndicator(color: AppColors.accent)),
          error: (e, _) => Center(child: Text('$e')),
          data: (names) {
            final exercise =
                (ui.statsExercise != null && names.contains(ui.statsExercise))
                ? ui.statsExercise!
                : (names.isNotEmpty ? names.first : null);

            return _CombinedStatsView(
              history: history,
              names: names,
              workoutName: ui.statsWorkout,
              exercise: exercise,
              embedded: embedded,
            );
          },
        );
      },
    );

    if (embedded) return body;
    return SafeArea(child: body);
  }
}

class _CombinedStatsView extends ConsumerWidget {
  const _CombinedStatsView({
    required this.history,
    required this.names,
    required this.workoutName,
    required this.exercise,
    required this.embedded,
  });

  final List<WorkoutSession> history;
  final List<String> names;
  final String? workoutName;
  final String? exercise;
  final bool embedded;

  static const _allLabel = 'Все тренировки';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workoutNames = <String>{
      for (final h in history)
        if (h.name.trim().isNotEmpty) h.name.trim(),
    }.toList()..sort();
    final selectedWorkout =
        workoutName != null && workoutNames.contains(workoutName)
        ? workoutName
        : null;
    final filtered = selectedWorkout == null
        ? history
        : history.where((h) => h.name == selectedWorkout).toList();
    final tonnageSeries = _sessionTonnageSeries(filtered);
    final last12 = tonnageSeries.length > 12
        ? tonnageSeries.sublist(tonnageSeries.length - 12)
        : tonnageSeries;
    final lastTon = last12.isEmpty ? 0.0 : last12.last.$2;
    final since = DateTime.now().subtract(const Duration(days: 30));
    final monthTon = filtered
        .where((h) => h.finishedAt != null && h.finishedAt!.isAfter(since))
        .fold(0.0, (s, h) => s + h.tonnage);

    final wwSeries = exercise == null
        ? const <(DateTime, double)>[]
        : _workingWeightSeries(history, exercise!);
    final wwLast12 = wwSeries.length > 12
        ? wwSeries.sublist(wwSeries.length - 12)
        : wwSeries;
    final currentWw = wwLast12.isEmpty ? null : wwLast12.last.$2;
    final ormSeries = exercise == null
        ? const <(DateTime, double)>[]
        : _exerciseOrmSeries(history, exercise!);
    final currentOrm = ormSeries.isEmpty ? null : ormSeries.last.$2;

    return ListView(
      padding: EdgeInsets.fromLTRB(16, embedded ? 0 : 8, 16, 24),
      children: [
        if (!embedded) ...[
          GuideShowcase(
            guideKey: GuideKeys.statsTitle,
            title: 'Статистика',
            description: 'Тоннаж по тренировкам и рабочие веса по упражнениям.',
            child: const PageTitle('Статистика'),
          ),
          const SizedBox(height: 12),
        ] else
          GuideShowcase(
            guideKey: GuideKeys.statsTitle,
            title: 'Статистика',
            description: 'Тоннаж по тренировкам и рабочие веса по упражнениям.',
            child: const SizedBox.shrink(),
          ),
        _PickerTrigger(
          caption: 'ТРЕНИРОВКА',
          label: selectedWorkout ?? _allLabel,
          enabled: workoutNames.isNotEmpty,
          onTap: () async {
            if (workoutNames.isEmpty) {
              showAppToast(context, 'Нет завершённых тренировок');
              return;
            }
            final picked = await showStatsWheel(
              context,
              names: [_allLabel, ...workoutNames],
              initial: selectedWorkout ?? _allLabel,
              title: 'Тренировка',
            );
            if (!context.mounted || picked == null) return;
            ref
                .read(appControllerProvider.notifier)
                .setStatsWorkout(picked == _allLabel ? null : picked);
          },
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 220,
          child: _ChartShell(
            title: 'Тоннаж по тренировкам',
            sub: 'кг',
            child: last12.isEmpty
                ? Center(
                    child: Text(
                      'Завершите тренировки — здесь появится тоннаж',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted),
                    ),
                  )
                : _LineChart(points: last12),
          ),
        ),
        const SizedBox(height: 12),
        _StatsPair(
          leftLabel: 'Последний',
          leftValue: '${_fmt(lastTon)} кг',
          rightLabel: 'За 30 дней',
          rightValue: '${_fmt(monthTon)} кг',
        ),
        const SizedBox(height: 12),
        _PickerTrigger(
          caption: 'УПРАЖНЕНИЕ',
          label: exercise ?? 'Нет упражнений',
          enabled: names.isNotEmpty,
          onTap: () async {
            if (names.isEmpty) {
              showAppToast(context, 'Нет упражнений');
              return;
            }
            final picked = await showStatsWheel(
              context,
              names: names,
              initial: exercise ?? names.first,
              title: 'Упражнение',
            );
            if (!context.mounted || picked == null) return;
            ref.read(appControllerProvider.notifier).setStatsExercise(picked);
          },
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 220,
          child: _ChartShell(
            title: 'Рабочий вес',
            sub: 'кг',
            child: wwLast12.isEmpty
                ? Center(
                    child: Text(
                      exercise == null
                          ? 'Добавьте шаблон или завершите тренировку'
                          : 'Пока нет обычных подходов по «$exercise»',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted),
                    ),
                  )
                : _LineChart(points: wwLast12, padZero: false, precise: true),
          ),
        ),
        const SizedBox(height: 12),
        _StatsPair(
          leftLabel: 'Сейчас',
          leftValue: currentWw == null ? '—' : '${_fmtKg(currentWw)} кг',
          rightLabel: '1ПМ',
          rightValue: currentOrm == null ? '—' : '${_fmt(currentOrm)} кг',
        ),
      ],
    );
  }
}

class _StatsPair extends StatelessWidget {
  const _StatsPair({
    required this.leftLabel,
    required this.leftValue,
    required this.rightLabel,
    required this.rightValue,
  });

  final String leftLabel;
  final String leftValue;
  final String rightLabel;
  final String rightValue;

  @override
  Widget build(BuildContext context) {
    Widget cell(String label, String value, {bool accent = false}) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: accent ? AppColors.accent : AppColors.fg,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          cell(leftLabel, leftValue),
          cell(rightLabel, rightValue, accent: true),
        ],
      ),
    );
  }
}

class _PickerTrigger extends StatelessWidget {
  const _PickerTrigger({
    required this.caption,
    required this.label,
    required this.onTap,
    required this.enabled,
  });

  final String caption;
  final String label;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppColors.radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppColors.radius),
        onTap: enabled ? onTap : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppColors.radius),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      caption,
                      style: monoStyle(
                        fontSize: 11,
                        letterSpacing: 0.4,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.expand_more, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

Future<String?> showStatsWheel(
  BuildContext context, {
  required List<String> names,
  required String initial,
  String title = 'Выбор',
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    enableDrag: false,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _WheelSheet(
      names: List<String>.from(names),
      initial: initial,
      title: title,
    ),
  );
}

class _WheelSheet extends StatefulWidget {
  const _WheelSheet({
    required this.names,
    required this.initial,
    required this.title,
  });

  final List<String> names;
  final String initial;
  final String title;

  @override
  State<_WheelSheet> createState() => _WheelSheetState();
}

class _WheelSheetState extends State<_WheelSheet> {
  static const itemExtent = 40.0;
  late FixedExtentScrollController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.names.indexOf(widget.initial);
    if (_index < 0) _index = 0;
    _controller = FixedExtentScrollController(initialItem: _index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _draft => widget.names[_index.clamp(0, widget.names.length - 1)];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(
          height: 340,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        'Отмена',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        widget.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(_draft),
                      child: Text(
                        'Готово',
                        style: TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: (_) => true,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      IgnorePointer(
                        child: Container(
                          height: itemExtent,
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: AppColors.fg.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      ListWheelScrollView.useDelegate(
                        controller: _controller,
                        itemExtent: itemExtent,
                        diameterRatio: 1.8,
                        perspective: 0.003,
                        squeeze: 1.0,
                        useMagnifier: false,
                        overAndUnderCenterOpacity: 0.45,
                        physics: const FixedExtentScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        onSelectedItemChanged: (i) =>
                            setState(() => _index = i),
                        childDelegate: ListWheelChildBuilderDelegate(
                          childCount: widget.names.length,
                          builder: (context, i) {
                            final on = i == _index;
                            return Center(
                              child: Text(
                                widget.names[i],
                                style: TextStyle(
                                  fontSize: on ? 20 : 18,
                                  fontWeight: on
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: on ? AppColors.fg : AppColors.muted,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChartShell extends StatelessWidget {
  const _ChartShell({
    required this.title,
    required this.sub,
    required this.child,
  });

  final String title;
  final String sub;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
              ),
              if (sub.isNotEmpty)
                Text(
                  sub,
                  style: TextStyle(color: AppColors.muted, fontSize: 14),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(child: child),
        ],
      ),
    );
  }
}

String _fmt(num n) => NumberFormat.decimalPattern('ru').format(n.round());

String _fmtKg(num n) {
  if (n == n.roundToDouble()) return _fmt(n);
  return NumberFormat('#0.#', 'ru').format(n);
}

List<(DateTime, double)> _sessionTonnageSeries(List<WorkoutSession> history) {
  final points = <(DateTime, double)>[];
  for (final h in history) {
    if (h.finishedAt == null) continue;
    points.add((h.finishedAt!, h.tonnage));
  }
  // Chronological: oldest left → newest right (history stream is newest-first).
  points.sort((a, b) => a.$1.compareTo(b.$1));
  return points;
}

List<(DateTime, double)> _workingWeightSeries(
  List<WorkoutSession> history,
  String exerciseName,
) {
  final points = <(DateTime, double)>[];
  for (final h in history) {
    if (h.finishedAt == null) continue;
    final ex = h.exercises.where((e) => e.name == exerciseName).firstOrNull;
    if (ex == null) continue;
    final ww = workingWeightForExercise(ex);
    if (ww == null) continue;
    points.add((h.finishedAt!, ww));
  }
  points.sort((a, b) => a.$1.compareTo(b.$1));
  return points;
}

List<(DateTime, double)> _exerciseOrmSeries(
  List<WorkoutSession> history,
  String exerciseName,
) {
  final points = <(DateTime, double)>[];
  for (final h in history) {
    if (h.finishedAt == null) continue;
    final ex = h.exercises.where((e) => e.name == exerciseName).firstOrNull;
    if (ex == null || ex.best1rm <= 0) continue;
    points.add((h.finishedAt!, ex.best1rm));
  }
  points.sort((a, b) => a.$1.compareTo(b.$1));
  return points;
}

class _LineChart extends StatefulWidget {
  const _LineChart({
    required this.points,
    this.padZero = true,
    this.precise = false,
  });

  final List<(DateTime, double)> points;
  final bool padZero;

  /// When true, show one decimal for weights (working weight); else round.
  final bool precise;

  @override
  State<_LineChart> createState() => _LineChartState();
}

class _LineChartState extends State<_LineChart> {
  int? _selected;

  String _valueLabel(double v) =>
      widget.precise ? '${_fmtKg(v)} кг' : '${_fmt(v)} кг';

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    final ys = points.map((p) => p.$2);
    final rawMax = ys.reduce((a, b) => a > b ? a : b);
    final rawMin = widget.padZero ? 0.0 : ys.reduce((a, b) => a < b ? a : b);
    final span = (rawMax - rawMin).abs();
    final pad = span <= 0 ? (rawMax == 0 ? 1.0 : rawMax * 0.08) : span * 0.12;
    final minY = widget.padZero
        ? 0.0
        : (rawMin - pad).clamp(0.0, double.infinity);
    final maxY = rawMax + pad;
    final fmt = DateFormat('d MMM', 'ru');
    final selected = _selected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LineChart(
            LineChartData(
              minY: minY,
              maxY: maxY <= minY ? minY + 1 : maxY,
              lineTouchData: LineTouchData(
                enabled: true,
                handleBuiltInTouches: true,
                touchSpotThreshold: 28,
                getTouchedSpotIndicator: (barData, spotIndexes) {
                  return spotIndexes.map((index) {
                    return TouchedSpotIndicatorData(
                      FlLine(color: AppColors.accent, strokeWidth: 1.2),
                      FlDotData(
                        show: true,
                        getDotPainter: (spot, percent, bar, idx) =>
                            FlDotCirclePainter(
                              radius: 7,
                              color: AppColors.accent,
                              strokeWidth: 3,
                              strokeColor: AppColors.bg,
                            ),
                      ),
                    );
                  }).toList();
                },
                touchTooltipData: LineTouchTooltipData(
                  fitInsideHorizontally: true,
                  fitInsideVertically: true,
                  maxContentWidth: 200,
                  tooltipBorderRadius: BorderRadius.circular(12),
                  tooltipPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  tooltipBorder: BorderSide(color: AppColors.border),
                  getTooltipColor: (_) => AppColors.surface,
                  getTooltipItems: (spots) {
                    return spots.map((s) {
                      final i = s.x.round().clamp(0, points.length - 1);
                      final p = points[i];
                      return LineTooltipItem(
                        '${fmt.format(p.$1)}\n${_valueLabel(p.$2)}',
                        monoStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.fg,
                        ),
                        textAlign: TextAlign.center,
                      );
                    }).toList();
                  },
                ),
                touchCallback: (event, response) {
                  final spot = response?.lineBarSpots?.firstOrNull;
                  if (spot == null) {
                    if (event is FlTapUpEvent ||
                        event is FlPanEndEvent ||
                        event is FlLongPressEnd) {
                      // keep last selection visible under the chart
                    }
                    return;
                  }
                  final i = spot.x.round().clamp(0, points.length - 1);
                  if (_selected != i) setState(() => _selected = i);
                },
              ),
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
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 46,
                    getTitlesWidget: (v, _) => Text(
                      widget.precise ? _fmtKg(v) : _fmt(v),
                      style: monoStyle(fontSize: 11, color: AppColors.muted),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 26,
                    interval: 1,
                    getTitlesWidget: (v, meta) {
                      final i = v.round();
                      if (i < 0 || i >= points.length) {
                        return const SizedBox.shrink();
                      }
                      if (points.length > 6 &&
                          i != 0 &&
                          i != points.length - 1 &&
                          i.isOdd) {
                        return const SizedBox.shrink();
                      }
                      return Text(
                        fmt.format(points[i].$1),
                        style: monoStyle(fontSize: 11, color: AppColors.muted),
                      );
                    },
                  ),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: [
                    for (var i = 0; i < points.length; i++)
                      FlSpot(i.toDouble(), points[i].$2),
                  ],
                  isCurved: false,
                  color: AppColors.accent,
                  barWidth: 2.4,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (spot, percent, bar, index) {
                      final on = selected == index;
                      return FlDotCirclePainter(
                        radius: on ? 6.5 : 4.5,
                        color: AppColors.accent,
                        strokeWidth: on ? 2.5 : 1.5,
                        strokeColor: AppColors.bg,
                      );
                    },
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    color: AppColors.accentSoft,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        _SelectionBanner(
          text: selected == null
              ? 'Нажмите на точку, чтобы увидеть точное значение'
              : '${fmt.format(points[selected].$1)}  ·  ${_valueLabel(points[selected].$2)}',
          active: selected != null,
        ),
      ],
    );
  }
}

class _SelectionBanner extends StatelessWidget {
  const _SelectionBanner({required this.text, required this.active});

  final String text;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: active ? AppColors.accentSoft : AppColors.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active
              ? AppColors.accent.withValues(alpha: 0.35)
              : AppColors.border,
        ),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: monoStyle(
          fontSize: active ? 17 : 13,
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          color: active ? AppColors.fg : AppColors.muted,
        ),
      ),
    );
  }
}
