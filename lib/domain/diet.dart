enum DietMode { day, week, month, stats }

enum DishUnit { pack, piece, g100, custom }

extension DietModeLabel on DietMode {
  String get label => switch (this) {
    DietMode.day => 'День',
    DietMode.week => 'Неделя',
    DietMode.month => 'Месяц',
    DietMode.stats => 'Статистика',
  };

  static DietMode fromName(String? name) {
    return DietMode.values.firstWhere(
      (e) => e.name == name,
      orElse: () => DietMode.week,
    );
  }
}

extension DishUnitLabel on DishUnit {
  String get label => switch (this) {
    DishUnit.pack => 'Пачка',
    DishUnit.piece => 'Шт',
    DishUnit.g100 => '100 г',
    DishUnit.custom => 'Своя',
  };

  String quantityLabel(num quantity, {String? customUnit}) {
    final unit = switch (this) {
      DishUnit.pack => _plural(quantity, 'пачка', 'пачки', 'пачек'),
      DishUnit.piece => 'шт',
      DishUnit.g100 => '×100 г',
      DishUnit.custom =>
        (customUnit == null || customUnit.trim().isEmpty)
            ? 'ед.'
            : customUnit.trim(),
    };
    final qty = quantity == quantity.roundToDouble()
        ? quantity.round().toString()
        : quantity.toString();
    return '$qty $unit';
  }

  static DishUnit fromName(String? name) {
    return DishUnit.values.firstWhere(
      (e) => e.name == name,
      orElse: () => DishUnit.pack,
    );
  }
}

String _plural(num n, String one, String few, String many) {
  final v = n.round().abs();
  final mod10 = v % 10;
  final mod100 = v % 100;
  if (mod10 == 1 && mod100 != 11) return one;
  if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) return few;
  return many;
}

class Dish {
  const Dish({
    required this.id,
    required this.name,
    required this.unit,
    required this.kcalPerUnit,
    this.customUnit,
  });

  final String id;
  final String name;
  final DishUnit unit;
  final String? customUnit;
  final int kcalPerUnit;

  String get unitLabel {
    if (unit == DishUnit.custom &&
        customUnit != null &&
        customUnit!.trim().isNotEmpty) {
      return customUnit!.trim();
    }
    return unit.label.toLowerCase();
  }

  Dish copyWith({
    String? id,
    String? name,
    DishUnit? unit,
    String? customUnit,
    int? kcalPerUnit,
  }) {
    return Dish(
      id: id ?? this.id,
      name: name ?? this.name,
      unit: unit ?? this.unit,
      customUnit: customUnit ?? this.customUnit,
      kcalPerUnit: kcalPerUnit ?? this.kcalPerUnit,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'unit': unit.name,
    'customUnit': customUnit,
    'kcalPerUnit': kcalPerUnit,
  };

  static Dish fromJson(Map<String, dynamic> json) {
    return Dish(
      id: json['id'] as String,
      name: json['name'] as String,
      unit: DishUnitLabel.fromName(json['unit'] as String?),
      customUnit: json['customUnit'] as String?,
      kcalPerUnit: (json['kcalPerUnit'] as num?)?.round() ?? 0,
    );
  }
}

class FoodEntry {
  const FoodEntry({
    required this.id,
    required this.name,
    required this.unit,
    required this.unitLabel,
    required this.kcalPerUnit,
    required this.quantity,
    required this.eatenOn,
    this.dishId,
  });

  final String id;
  final String? dishId;
  final String name;
  final DishUnit unit;
  final String unitLabel;
  final int kcalPerUnit;
  final double quantity;
  final DateTime eatenOn;

  int get kcal => (kcalPerUnit * quantity).round();

  Map<String, dynamic> toJson() => {
    'id': id,
    'dishId': dishId,
    'name': name,
    'unit': unit.name,
    'unitLabel': unitLabel,
    'kcalPerUnit': kcalPerUnit,
    'quantity': quantity,
    'eatenOn': eatenOn.toIso8601String(),
  };

  static FoodEntry fromJson(Map<String, dynamic> json) {
    return FoodEntry(
      id: json['id'] as String,
      dishId: json['dishId'] as String?,
      name: json['name'] as String,
      unit: DishUnitLabel.fromName(json['unit'] as String?),
      unitLabel: (json['unitLabel'] as String?) ?? 'пачка',
      kcalPerUnit: (json['kcalPerUnit'] as num?)?.round() ?? 0,
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0,
      eatenOn:
          DateTime.tryParse(json['eatenOn'] as String? ?? '') ?? DateTime.now(),
    );
  }
}

class BodyWeight {
  const BodyWeight({required this.day, required this.kg});

  final DateTime day;
  final double kg;

  Map<String, dynamic> toJson() => {'day': dayKey(day), 'kg': kg};

  static BodyWeight fromJson(Map<String, dynamic> json) {
    return BodyWeight(
      day: parseDayKey(json['day'] as String? ?? '') ?? DateTime.now(),
      kg: (json['kg'] as num?)?.toDouble() ?? 0,
    );
  }
}

class DietSettings {
  const DietSettings({this.dailyKcal, this.mode = DietMode.week});

  final int? dailyKcal;
  final DietMode mode;

  bool get hasTarget => dailyKcal != null && dailyKcal! > 0;
}

DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String dayKey(DateTime value) {
  final d = dateOnly(value);
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$m-$day';
}

DateTime? parseDayKey(String raw) {
  final parts = raw.split('-');
  if (parts.length != 3) return DateTime.tryParse(raw);
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}

({DateTime start, DateTime end}) dietPeriodRange(DietMode mode, DateTime now) {
  final today = dateOnly(now);
  switch (mode) {
    case DietMode.day:
    case DietMode.stats:
      return (start: today, end: today.add(const Duration(days: 1)));
    case DietMode.week:
      final monday = today.subtract(Duration(days: today.weekday - 1));
      return (start: monday, end: monday.add(const Duration(days: 7)));
    case DietMode.month:
      final start = DateTime(today.year, today.month, 1);
      final end = DateTime(today.year, today.month + 1, 1);
      return (start: start, end: end);
  }
}

int dietPeriodDays(DietMode mode, DateTime now) {
  final tracking = mode == DietMode.stats ? DietMode.week : mode;
  final range = dietPeriodRange(tracking, now);
  return range.end.difference(range.start).inDays;
}

int dietPeriodBudget(int dailyKcal, DietMode mode, DateTime now) {
  return dailyKcal * dietPeriodDays(mode, now);
}

bool inRange(DateTime value, DateTime start, DateTime end) {
  final d = dateOnly(value);
  return !d.isBefore(start) && d.isBefore(end);
}

int eatenKcalInPeriod(List<FoodEntry> entries, DietMode mode, DateTime now) {
  final tracking = mode == DietMode.stats ? DietMode.week : mode;
  final range = dietPeriodRange(tracking, now);
  return entries
      .where((e) => inRange(e.eatenOn, range.start, range.end))
      .fold(0, (s, e) => s + e.kcal);
}

enum RemainTone { ok, warn, over }

RemainTone remainTone(int remain, int budget) {
  if (remain < 0) return RemainTone.over;
  if (budget > 0 && remain <= (budget * 0.1).round()) return RemainTone.warn;
  return RemainTone.ok;
}

List<FoodEntry> entriesInPeriod(
  List<FoodEntry> entries,
  DietMode mode,
  DateTime now,
) {
  final range = dietPeriodRange(mode, now);
  final list =
      entries.where((e) => inRange(e.eatenOn, range.start, range.end)).toList()
        ..sort((a, b) => b.eatenOn.compareTo(a.eatenOn));
  return list;
}

class AggregatedFood {
  const AggregatedFood({
    required this.name,
    required this.quantity,
    required this.unitLabel,
    required this.kcal,
  });

  final String name;
  final double quantity;
  final String unitLabel;
  final int kcal;
}

List<AggregatedFood> aggregateMonthEntries(List<FoodEntry> entries) {
  final map = <String, AggregatedFood>{};
  for (final e in entries) {
    final key = '${e.name}|${e.unitLabel}';
    final prev = map[key];
    if (prev == null) {
      map[key] = AggregatedFood(
        name: e.name,
        quantity: e.quantity,
        unitLabel: e.unitLabel,
        kcal: e.kcal,
      );
    } else {
      map[key] = AggregatedFood(
        name: e.name,
        quantity: prev.quantity + e.quantity,
        unitLabel: e.unitLabel,
        kcal: prev.kcal + e.kcal,
      );
    }
  }
  final list = map.values.toList()..sort((a, b) => b.kcal.compareTo(a.kcal));
  return list;
}

List<(DateTime, double)> weeklyKcalSeries(
  List<FoodEntry> entries,
  DateTime now, {
  int weeks = 6,
}) {
  final today = dateOnly(now);
  final thisMonday = today.subtract(Duration(days: today.weekday - 1));
  return List.generate(weeks, (i) {
    final start = thisMonday.subtract(Duration(days: 7 * (weeks - 1 - i)));
    final end = start.add(const Duration(days: 7));
    final kcal = entries
        .where((e) => inRange(e.eatenOn, start, end))
        .fold(0, (s, e) => s + e.kcal);
    return (start, kcal.toDouble());
  });
}

double? weightDeltaKg(List<BodyWeight> weights, DateTime now, {int days = 30}) {
  if (weights.isEmpty) return null;
  final sorted = [...weights]..sort((a, b) => a.day.compareTo(b.day));
  final latest = sorted.last;
  final cutoff = dateOnly(now).subtract(Duration(days: days));
  BodyWeight? baseline;
  for (final w in sorted) {
    if (!w.day.isAfter(cutoff)) baseline = w;
  }
  baseline ??= sorted.first;
  if (baseline.day == latest.day && sorted.length < 2) return 0;
  return latest.kg - baseline.kg;
}
