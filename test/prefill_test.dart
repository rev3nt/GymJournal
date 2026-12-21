import 'package:flutter_test/flutter_test.dart';
import 'package:gym_journal/domain/models.dart';
import 'package:gym_journal/domain/prefill.dart';

Approach _set({required double weight, required int reps}) {
  final at = DateTime(2026, 1, 1);
  return Approach(
    id: 'set-$weight-$reps',
    at: at,
    legs: [
      SetLeg(
        id: 'leg-$weight-$reps',
        weight: weight,
        reps: reps,
        type: SetType.normal,
        at: at,
      ),
    ],
  );
}

void main() {
  test('uses last workout reps when switching to an exercise with history', () {
    final resolved = resolveExerciseInputs(
      past: [_set(weight: 80, reps: 5), _set(weight: 80, reps: 6)],
      currentSetsLen: 0,
    );
    expect(resolved.weight, 80);
    expect(resolved.reps, 5);
  });

  test('keeps in-session draft instead of falling back to 8', () {
    final resolved = resolveExerciseInputs(
      draft: const ExerciseInputDraft(weight: 70, reps: 10),
      past: [_set(weight: 80, reps: 5)],
      currentSetsLen: 0,
    );
    expect(resolved.weight, 70);
    expect(resolved.reps, 10);
  });

  test('uses last current set when past sets are already matched', () {
    final resolved = resolveExerciseInputs(
      past: [_set(weight: 80, reps: 5)],
      currentSetsLen: 1,
      lastCurrentSet: _set(weight: 82.5, reps: 4),
    );
    expect(resolved.weight, 82.5);
    expect(resolved.reps, 4);
  });

  test('falls back to 8 only when there is no draft or history', () {
    final resolved = resolveExerciseInputs(past: const [], currentSetsLen: 0);
    expect(resolved.weight, 60);
    expect(resolved.reps, 8);
  });

  test('keeps next past weight when the logged set is not heavier', () {
    final past = [
      _set(weight: 30, reps: 10),
      _set(weight: 60, reps: 10),
      _set(weight: 60, reps: 8),
    ];
    final resolved = resolveExerciseInputs(
      past: past,
      currentSetsLen: 1,
      lastCurrentSet: _set(weight: 35, reps: 10),
    );
    expect(resolved.weight, 60);
    expect(resolved.reps, 10);
  });

  test('carries heavier logged weight into the next set', () {
    final past = [
      _set(weight: 30, reps: 10),
      _set(weight: 60, reps: 10),
      _set(weight: 60, reps: 8),
    ];
    final afterFirst = resolveExerciseInputs(
      past: past,
      currentSetsLen: 1,
      lastCurrentSet: _set(weight: 35, reps: 10),
    );
    expect(afterFirst.weight, 60);
    expect(afterFirst.reps, 10);

    final afterSecond = resolveExerciseInputs(
      past: past,
      currentSetsLen: 2,
      lastCurrentSet: _set(weight: 65, reps: 8),
    );
    expect(afterSecond.weight, 65);
    expect(afterSecond.reps, 8);
  });

  test('carries heavier weight even when it already exceeds the next past set', () {
    final resolved = resolveExerciseInputs(
      past: [_set(weight: 30, reps: 10), _set(weight: 60, reps: 10)],
      currentSetsLen: 1,
      lastCurrentSet: _set(weight: 70, reps: 10),
    );
    expect(resolved.weight, 70);
    expect(resolved.reps, 10);
  });
}
