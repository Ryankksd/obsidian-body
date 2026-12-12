import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../data/db/app_database.dart';

class DayNutrition {
  const DayNutrition({required this.logs});
  final List<NutritionLog> logs;

  int get kcal => logs.fold(0, (s, l) => s + l.kcal);
  int get protein => logs.fold(0, (s, l) => s + l.protein);
  int get carbs => logs.fold(0, (s, l) => s + l.carbs);
  int get fat => logs.fold(0, (s, l) => s + l.fat);
  int get waterMl => logs.fold(0, (s, l) => s + l.waterMl);
}

class NutritionRepository {
  NutritionRepository(this._db);
  final AppDatabase _db;

  Stream<DayNutrition> watchDay(DateTime day) {
    final start = DateTime(day.year, day.month, day.day).toUtc();
    final end = DateTime(day.year, day.month, day.day + 1).toUtc();
    return (_db.select(_db.nutritionLogs)
          ..where((t) => t.deleted.equals(false) & t.date.isBiggerOrEqualValue(start) & t.date.isSmallerThanValue(end))
          ..orderBy([(t) => OrderingTerm.asc(t.date)]))
        .watch()
        .map((logs) => DayNutrition(logs: logs));
  }

  Future<void> add({String label = '', int kcal = 0, int protein = 0, int carbs = 0, int fat = 0, int waterMl = 0, DateTime? at}) =>
      _db.into(_db.nutritionLogs).insert(NutritionLogsCompanion.insert(
            id: newId(),
            date: (at ?? DateTime.now()).toUtc(),
            label: Value(label),
            kcal: Value(kcal),
            protein: Value(protein),
            carbs: Value(carbs),
            fat: Value(fat),
            waterMl: Value(waterMl),
          ));

  Future<void> remove(String id) => (_db.update(_db.nutritionLogs)..where((t) => t.id.equals(id))).write(
        NutritionLogsCompanion(deleted: const Value(true), updatedAt: Value(nowUtc()), dirty: const Value(true)),
      );
}

final nutritionRepositoryProvider =
    Provider<NutritionRepository>((ref) => NutritionRepository(ref.watch(databaseProvider)));

final todayNutritionProvider = StreamProvider<DayNutrition>(
  (ref) => ref.watch(nutritionRepositoryProvider).watchDay(DateTime.now()),
);
