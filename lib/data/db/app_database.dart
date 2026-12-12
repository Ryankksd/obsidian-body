import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../seed/exercise_seed.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// Tabelas que sincronizam com o Supabase (nome SQL local == nome no Postgres).
const kSyncedTables = <String>[
  'profiles',
  'exercises',
  'routines',
  'workout_templates',
  'template_exercises',
  'workout_sessions',
  'session_sets',
  'body_measurements',
  'nutrition_logs',
  'vulkan_conversations',
  'vulkan_messages',
];

@DriftDatabase(
  tables: [
    Profiles,
    Exercises,
    Routines,
    WorkoutTemplates,
    TemplateExercises,
    WorkoutSessions,
    SessionSets,
    BodyMeasurements,
    ProgressPhotos,
    NutritionLogs,
    VulkanConversations,
    VulkanMessages,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  /// Banco em memória para testes.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  /// Banco na pasta de suporte do app (AppData no Windows, dados privados no
  /// Android) — e não em "Documentos", que é o padrão do drift_flutter.
  static QueryExecutor _openConnection() => driftDatabase(
        name: 'obsidian_body',
        native: const DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory),
      );

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await customStatement('CREATE INDEX IF NOT EXISTS idx_sets_session ON session_sets (session_id)');
          await customStatement('CREATE INDEX IF NOT EXISTS idx_sets_exercise ON session_sets (exercise_id)');
          await customStatement('CREATE INDEX IF NOT EXISTS idx_sessions_started ON workout_sessions (started_at)');
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_messages_conv ON vulkan_messages (conversation_id, created_at)',
          );
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await seedExercises();
        },
      );

  /// Garante que a biblioteca base exista (idempotente; não sobrescreve).
  Future<void> seedExercises() async {
    await batch((b) {
      b.insertAll(
        exercises,
        [
          for (final e in kSeedExercises)
            ExercisesCompanion.insert(
              id: e.id,
              name: e.name,
              muscle: e.muscle,
              equipment: e.equipment,
              secondaryMuscles: Value(e.secondary),
              instructions: Value(e.instructions),
              isCustom: const Value(false),
              dirty: const Value(false),
            ),
        ],
        mode: InsertMode.insertOrIgnore,
      );
    });
  }

  /// Apaga todos os dados do usuário (mantém a biblioteca base).
  Future<void> wipeUserData() async {
    await transaction(() async {
      for (final t in kSyncedTables) {
        if (t == 'exercises') {
          await customStatement('DELETE FROM exercises WHERE is_custom = 1');
        } else {
          await customStatement('DELETE FROM $t');
        }
      }
      await delete(progressPhotos).go();
    });
  }
}

extension WatchTables on AppDatabase {
  /// Reexecuta [load] sempre que qualquer uma das [tables] mudar.
  /// Usa `tableUpdates`, que dispara em toda escrita (sem deduplicação).
  Stream<T> watchTables<T>(List<TableInfo<Table, Object?>> tables, Future<T> Function() load) async* {
    yield await load();
    await for (final _ in tableUpdates(TableUpdateQuery.onAllTables(tables))) {
      yield await load();
    }
  }
}
