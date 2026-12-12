import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/utils/text_utils.dart';
import '../../../data/db/app_database.dart';

class ExerciseFilter {
  const ExerciseFilter({this.query = '', this.muscle, this.equipment, this.onlyCustom = false});

  final String query;
  final String? muscle;
  final String? equipment;
  final bool onlyCustom;

  ExerciseFilter copyWith({String? query, String? muscle, String? equipment, bool? onlyCustom, bool clearMuscle = false, bool clearEquipment = false}) =>
      ExerciseFilter(
        query: query ?? this.query,
        muscle: clearMuscle ? null : (muscle ?? this.muscle),
        equipment: clearEquipment ? null : (equipment ?? this.equipment),
        onlyCustom: onlyCustom ?? this.onlyCustom,
      );
}

class ExerciseRepository {
  ExerciseRepository(this._db);

  final AppDatabase _db;

  static String normalize(String s) => normalizeText(s);

  Stream<List<Exercise>> watch(ExerciseFilter filter) {
    final q = _db.select(_db.exercises)
      ..where((t) => t.deleted.equals(false))
      ..orderBy([(t) => OrderingTerm.asc(t.name)]);
    if (filter.muscle != null) q.where((t) => t.muscle.equals(filter.muscle!));
    if (filter.equipment != null) q.where((t) => t.equipment.equals(filter.equipment!));
    if (filter.onlyCustom) q.where((t) => t.isCustom.equals(true));
    final needle = normalize(filter.query.trim());
    return q.watch().map((list) {
      if (needle.isEmpty) return list;
      final terms = needle.split(RegExp(r'\s+'));
      return list.where((e) {
        final hay = normalize('${e.name} ${e.muscle} ${e.equipment}');
        return terms.every(hay.contains);
      }).toList();
    });
  }

  Future<List<Exercise>> all() =>
      (_db.select(_db.exercises)..where((t) => t.deleted.equals(false))).get();

  Future<Exercise?> byId(String id) =>
      (_db.select(_db.exercises)..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<Exercise?> watchById(String id) =>
      (_db.select(_db.exercises)..where((t) => t.id.equals(id))).watchSingleOrNull();

  Future<String> createCustom({
    required String name,
    required String muscle,
    required String equipment,
    String secondary = '',
    String instructions = '',
  }) async {
    final id = 'custom_${newId()}';
    await _db.into(_db.exercises).insert(
          ExercisesCompanion.insert(
            id: id,
            name: name.trim(),
            muscle: muscle,
            equipment: equipment,
            secondaryMuscles: Value(secondary),
            instructions: Value(instructions.trim()),
            isCustom: const Value(true),
          ),
        );
    return id;
  }

  Future<void> updateCustom(String id, ExercisesCompanion changes) =>
      (_db.update(_db.exercises)..where((t) => t.id.equals(id) & t.isCustom.equals(true)))
          .write(changes.copyWith(updatedAt: Value(nowUtc()), dirty: const Value(true)));

  Future<void> deleteCustom(String id) => updateCustom(id, const ExercisesCompanion(deleted: Value(true)));

  /// Encontra o exercício mais parecido pelo nome (usado ao salvar fichas do
  /// Vulkan). Retorna null se nada razoável for encontrado.
  Future<Exercise?> bestMatch(String name) async {
    final target = normalize(name).replaceAll(RegExp(r'[^a-z0-9 ]'), ' ').trim();
    if (target.isEmpty) return null;
    final list = await all();
    Exercise? best;
    var bestScore = 0.0;
    final targetTokens = target.split(RegExp(r'\s+')).where((t) => t.length > 1).toSet();
    for (final e in list) {
      final n = normalize(e.name).replaceAll(RegExp(r'[^a-z0-9 ]'), ' ').trim();
      if (n == target) return e;
      final tokens = n.split(RegExp(r'\s+')).where((t) => t.length > 1).toSet();
      if (tokens.isEmpty) continue;
      final inter = tokens.intersection(targetTokens).length;
      final score = inter / (tokens.union(targetTokens).length);
      if (score > bestScore) {
        bestScore = score;
        best = e;
      }
    }
    return bestScore >= 0.5 ? best : null;
  }
}

final exerciseRepositoryProvider = Provider<ExerciseRepository>((ref) => ExerciseRepository(ref.watch(databaseProvider)));

final exerciseFilterProvider = NotifierProvider<ExerciseFilterNotifier, ExerciseFilter>(ExerciseFilterNotifier.new);

class ExerciseFilterNotifier extends Notifier<ExerciseFilter> {
  @override
  ExerciseFilter build() => const ExerciseFilter();

  void set(ExerciseFilter f) => state = f;
}

final filteredExercisesProvider = StreamProvider<List<Exercise>>((ref) {
  final filter = ref.watch(exerciseFilterProvider);
  return ref.watch(exerciseRepositoryProvider).watch(filter);
});

/// Mapa id → exercício (para resolver nomes rapidamente na UI).
final exerciseMapProvider = StreamProvider<Map<String, Exercise>>((ref) {
  return ref
      .watch(exerciseRepositoryProvider)
      .watch(const ExerciseFilter())
      .map((list) => {for (final e in list) e.id: e});
});

final exerciseByIdProvider = StreamProvider.family<Exercise?, String>(
  (ref, id) => ref.watch(exerciseRepositoryProvider).watchById(id),
);
