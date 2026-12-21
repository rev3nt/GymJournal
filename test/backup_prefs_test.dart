import 'package:flutter_test/flutter_test.dart';
import 'package:gym_journal/data/backup.dart';
import 'package:gym_journal/domain/models.dart';

void main() {
  test('round-trips exercise ×2 prefs and still reads version 1 backups', () {
    const codec = BackupCodec();
    final encoded = codec.encode(
      BackupData(
        templates: [
          const WorkoutTemplate(id: 'tpl-1', name: 'Push', exercises: []),
        ],
        workouts: const [],
        exercisePrefs: const {'Жим лёжа': true, 'Присед': false},
      ),
    );
    final decoded = codec.decode(encoded);
    expect(decoded.exercisePrefs['Жим лёжа'], isTrue);
    expect(decoded.exercisePrefs['Присед'], isFalse);

    const v1 = '''
{
  "version": 1,
  "app": "lift_log",
  "templates": [],
  "workouts": []
}
''';
    final legacy = codec.decode(v1);
    expect(legacy.version, 1);
    expect(legacy.exercisePrefs, isEmpty);
    expect(legacy.dishes, isEmpty);
  });
}
