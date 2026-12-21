import 'package:flutter_test/flutter_test.dart';
import 'package:gym_journal/domain/diet.dart';

void main() {
  test('week starts on Monday and budget is daily goal times days', () {
    final wednesday = DateTime(2026, 12, 23);
    final range = dietPeriodRange(DietMode.week, wednesday);
    expect(range.start, DateTime(2026, 12, 21));
    expect(range.end, DateTime(2026, 12, 28));
    expect(dietPeriodDays(DietMode.week, wednesday), 7);
    expect(dietPeriodBudget(2200, DietMode.week, wednesday), 15400);
  });

  test('month uses actual number of days', () {
    final dec = DateTime(2026, 12, 21);
    expect(dietPeriodDays(DietMode.month, dec), 31);
    expect(dietPeriodBudget(2200, DietMode.month, dec), 68200);
  });

  test('remaining turns yellow near the limit and red when over', () {
    expect(remainTone(4860, 15400), RemainTone.ok);
    expect(remainTone(180, 15400), RemainTone.warn);
    expect(remainTone(-420, 15400), RemainTone.over);
  });
}
