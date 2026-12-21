import 'models.dart';

const kDefaultPrefillWeight = 60.0;
const kDefaultPrefillReps = 8;

class PrefillValues {
  const PrefillValues({required this.weight, required this.reps});

  final double weight;
  final int reps;
}

SetLeg? mainLegOf(Approach approach) {
  if (approach.legs.isEmpty) return null;
  return approach.legs.firstWhere(
    (l) => l.type == SetType.normal,
    orElse: () => approach.legs.first,
  );
}

/// Resolves weight/reps when switching to an exercise.
///
/// Order: in-session draft → next unfinished set from last workout →
/// last set of the current session → last set of the previous workout →
/// defaults (60 / 8) only when there is no history.
///
/// If the last logged set in this session is heavier than the next set
/// from the previous workout, that heavier weight is kept and only the
/// reps come from the previous workout.
PrefillValues resolveExerciseInputs({
  ExerciseInputDraft? draft,
  required List<Approach> past,
  required int currentSetsLen,
  Approach? lastCurrentSet,
}) {
  if (draft != null && draft.reps > 0) {
    return PrefillValues(weight: draft.weight, reps: draft.reps);
  }

  if (currentSetsLen < past.length) {
    final next = mainLegOf(past[currentSetsLen]);
    if (next != null && next.reps > 0) {
      return PrefillValues(
        weight: _weightForNextSet(next.weight, lastCurrentSet),
        reps: next.reps,
      );
    }
  }

  final currentMain = lastCurrentSet == null ? null : mainLegOf(lastCurrentSet);
  if (currentMain != null && currentMain.reps > 0) {
    return PrefillValues(weight: currentMain.weight, reps: currentMain.reps);
  }

  if (past.isNotEmpty) {
    final last = mainLegOf(past.last);
    if (last != null && last.reps > 0) {
      return PrefillValues(weight: last.weight, reps: last.reps);
    }
  }

  return const PrefillValues(
    weight: kDefaultPrefillWeight,
    reps: kDefaultPrefillReps,
  );
}

double _weightForNextSet(double nextPastWeight, Approach? lastCurrentSet) {
  final currentMain = lastCurrentSet == null ? null : mainLegOf(lastCurrentSet);
  if (currentMain != null && currentMain.weight > nextPastWeight) {
    return currentMain.weight;
  }
  return nextPastWeight;
}
