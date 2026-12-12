import 'package:drift/drift.dart';

/// Colunas comuns a todas as tabelas sincronizadas (offline-first).
/// - [updatedAt] sempre em UTC.
/// - [deleted] é exclusão lógica (tombstone) para propagar remoções.
/// - [dirty] marca linhas alteradas localmente que ainda não subiram.
mixin SyncColumns on Table {
  TextColumn get id => text()();
  DateTimeColumn get updatedAt => dateTime().clientDefault(() => DateTime.now().toUtc())();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  BoolColumn get dirty => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('Profile')
class Profiles extends Table with SyncColumns {
  TextColumn get name => text().withDefault(const Constant(''))();
  TextColumn get goal => text().withDefault(const Constant('hypertrophy'))();
  TextColumn get unit => text().withDefault(const Constant('kg'))();
  IntColumn get restSeconds => integer().withDefault(const Constant(90))();
  IntColumn get kcalGoal => integer().withDefault(const Constant(2500))();
  IntColumn get proteinGoal => integer().withDefault(const Constant(160))();
  IntColumn get carbsGoal => integer().withDefault(const Constant(280))();
  IntColumn get fatGoal => integer().withDefault(const Constant(70))();
  IntColumn get waterGoalMl => integer().withDefault(const Constant(3000))();
  BoolColumn get aiContextAllowed => boolean().withDefault(const Constant(true))();
}

@DataClassName('Exercise')
class Exercises extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get muscle => text()();
  TextColumn get secondaryMuscles => text().withDefault(const Constant(''))();
  TextColumn get equipment => text()();
  TextColumn get instructions => text().withDefault(const Constant(''))();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
}

/// Ficha (ex.: "Push Pull Legs").
@DataClassName('Routine')
class Routines extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  IntColumn get position => integer().withDefault(const Constant(0))();
  BoolColumn get createdByAi => boolean().withDefault(const Constant(false))();
}

/// Treino dentro de uma ficha (ex.: "Treino A — Push").
@DataClassName('WorkoutTemplate')
class WorkoutTemplates extends Table with SyncColumns {
  TextColumn get routineId => text()();
  TextColumn get name => text()();
  IntColumn get position => integer().withDefault(const Constant(0))();
}

/// Exercício planejado num treino, com as séries planejadas em JSON
/// (lista de [PlannedSet]).
@DataClassName('TemplateExercise')
class TemplateExercises extends Table with SyncColumns {
  TextColumn get templateId => text()();
  TextColumn get exerciseId => text()();
  IntColumn get position => integer().withDefault(const Constant(0))();
  TextColumn get setsJson => text().withDefault(const Constant('[]'))();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

/// Sessão de treino realizada (ou em andamento quando [endedAt] é nulo).
@DataClassName('WorkoutSession')
class WorkoutSessions extends Table with SyncColumns {
  TextColumn get templateId => text().nullable()();
  TextColumn get name => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

@DataClassName('SessionSet')
class SessionSets extends Table with SyncColumns {
  TextColumn get sessionId => text()();
  TextColumn get exerciseId => text()();
  IntColumn get exerciseOrder => integer().withDefault(const Constant(0))();
  IntColumn get setIndex => integer().withDefault(const Constant(0))();
  TextColumn get setType => text().withDefault(const Constant('normal'))();
  RealColumn get weight => real().withDefault(const Constant(0))();
  IntColumn get reps => integer().withDefault(const Constant(0))();
  RealColumn get rpe => real().nullable()();
  IntColumn get rir => integer().nullable()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  DateTimeColumn get completedAt => dateTime().nullable()();
}

@DataClassName('BodyMeasurement')
class BodyMeasurements extends Table with SyncColumns {
  DateTimeColumn get date => dateTime()();
  RealColumn get weight => real().nullable()();
  RealColumn get bodyFat => real().nullable()();
  RealColumn get chest => real().nullable()();
  RealColumn get waist => real().nullable()();
  RealColumn get hips => real().nullable()();
  RealColumn get arm => real().nullable()();
  RealColumn get thigh => real().nullable()();
  RealColumn get calf => real().nullable()();
  RealColumn get neck => real().nullable()();
}

/// Fotos de progresso: ficam SOMENTE no dispositivo (privacidade).
@DataClassName('ProgressPhoto')
class ProgressPhotos extends Table {
  TextColumn get id => text()();
  DateTimeColumn get date => dateTime()();
  TextColumn get path => text()();
  TextColumn get pose => text().withDefault(const Constant('front'))();
  TextColumn get note => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('NutritionLog')
class NutritionLogs extends Table with SyncColumns {
  DateTimeColumn get date => dateTime()();
  TextColumn get label => text().withDefault(const Constant(''))();
  IntColumn get kcal => integer().withDefault(const Constant(0))();
  IntColumn get protein => integer().withDefault(const Constant(0))();
  IntColumn get carbs => integer().withDefault(const Constant(0))();
  IntColumn get fat => integer().withDefault(const Constant(0))();
  IntColumn get waterMl => integer().withDefault(const Constant(0))();
}

@DataClassName('VulkanConversation')
class VulkanConversations extends Table with SyncColumns {
  TextColumn get title => text().withDefault(const Constant('Nova conversa'))();
}

@DataClassName('VulkanMessage')
class VulkanMessages extends Table with SyncColumns {
  TextColumn get conversationId => text()();
  TextColumn get role => text()();
  TextColumn get content => text()();
  DateTimeColumn get createdAt => dateTime().clientDefault(() => DateTime.now().toUtc())();
}
