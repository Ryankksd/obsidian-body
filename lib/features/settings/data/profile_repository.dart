import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../data/db/app_database.dart';
import '../../workouts/domain/training_models.dart';

/// O perfil local usa sempre o id fixo [ProfileRepository.localId];
/// a sincronização traduz para o UUID do usuário no Supabase.
class ProfileRepository {
  ProfileRepository(this._db);

  static const localId = 'me';
  final AppDatabase _db;

  Future<void> ensure({String? name}) async {
    await _db.into(_db.profiles).insert(
          ProfilesCompanion.insert(id: localId, name: Value(name ?? '')),
          mode: InsertMode.insertOrIgnore,
        );
    if (name != null && name.isNotEmpty) {
      final current = await get();
      if (current.name.isEmpty) await update(ProfilesCompanion(name: Value(name)));
    }
  }

  Future<Profile> get() async {
    final p = await (_db.select(_db.profiles)..where((t) => t.id.equals(localId))).getSingleOrNull();
    if (p != null) return p;
    await ensure();
    return (_db.select(_db.profiles)..where((t) => t.id.equals(localId))).getSingle();
  }

  Stream<Profile> watch() async* {
    await ensure();
    yield* (_db.select(_db.profiles)..where((t) => t.id.equals(localId))).watchSingle();
  }

  Future<void> update(ProfilesCompanion changes) async {
    await (_db.update(_db.profiles)..where((t) => t.id.equals(localId))).write(
      changes.copyWith(updatedAt: Value(nowUtc()), dirty: const Value(true)),
    );
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) => ProfileRepository(ref.watch(databaseProvider)));

final profileProvider = StreamProvider<Profile>((ref) => ref.watch(profileRepositoryProvider).watch());

/// Unidade preferida (kg por padrão enquanto carrega).
final unitProvider = Provider<WeightUnit>((ref) {
  final p = ref.watch(profileProvider).value;
  return WeightUnit.fromKey(p?.unit);
});
