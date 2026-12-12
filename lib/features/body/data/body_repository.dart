import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/providers.dart';
import '../../../data/db/app_database.dart';

/// Campos de medida corporal (chave → rótulo, unidade).
const kMeasurementFields = <String, (String, String)>{
  'weight': ('Peso', 'kg'),
  'bodyFat': ('% de gordura', '%'),
  'chest': ('Peito', 'cm'),
  'waist': ('Cintura', 'cm'),
  'hips': ('Quadril', 'cm'),
  'arm': ('Braço', 'cm'),
  'thigh': ('Coxa', 'cm'),
  'calf': ('Panturrilha', 'cm'),
  'neck': ('Pescoço', 'cm'),
};

double? measurementValue(BodyMeasurement m, String field) => switch (field) {
      'weight' => m.weight,
      'bodyFat' => m.bodyFat,
      'chest' => m.chest,
      'waist' => m.waist,
      'hips' => m.hips,
      'arm' => m.arm,
      'thigh' => m.thigh,
      'calf' => m.calf,
      'neck' => m.neck,
      _ => null,
    };

class BodyRepository {
  BodyRepository(this._db);
  final AppDatabase _db;

  Stream<List<BodyMeasurement>> watchMeasurements() => (_db.select(_db.bodyMeasurements)
        ..where((t) => t.deleted.equals(false))
        ..orderBy([(t) => OrderingTerm.asc(t.date)]))
      .watch();

  Future<void> saveMeasurement({String? id, required DateTime date, required Map<String, double?> values}) async {
    Value<double?> v(String k) => values.containsKey(k) ? Value(values[k]) : const Value.absent();
    final companion = BodyMeasurementsCompanion(
      id: Value(id ?? newId()),
      date: Value(date.toUtc()),
      weight: v('weight'),
      bodyFat: v('bodyFat'),
      chest: v('chest'),
      waist: v('waist'),
      hips: v('hips'),
      arm: v('arm'),
      thigh: v('thigh'),
      calf: v('calf'),
      neck: v('neck'),
      updatedAt: Value(nowUtc()),
      dirty: const Value(true),
    );
    await _db.into(_db.bodyMeasurements).insertOnConflictUpdate(companion);
  }

  Future<void> deleteMeasurement(String id) =>
      (_db.update(_db.bodyMeasurements)..where((t) => t.id.equals(id))).write(
        BodyMeasurementsCompanion(deleted: const Value(true), updatedAt: Value(nowUtc()), dirty: const Value(true)),
      );

  // ------------------------------------------------------------------ Fotos

  Stream<List<ProgressPhoto>> watchPhotos() =>
      (_db.select(_db.progressPhotos)..orderBy([(t) => OrderingTerm.desc(t.date)])).watch();

  /// Copia a foto para a pasta privada do app (não vai para a galeria nem
  /// para a nuvem).
  Future<void> addPhoto({required String sourcePath, required DateTime date, String pose = 'front', String note = ''}) async {
    final dir = await _photosDir();
    final id = newId();
    final ext = p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
    final dest = p.join(dir.path, '$id$ext');
    await File(sourcePath).copy(dest);
    await _db.into(_db.progressPhotos).insert(
          ProgressPhotosCompanion.insert(id: id, date: date.toUtc(), path: dest, pose: Value(pose), note: Value(note)),
        );
  }

  Future<void> deletePhoto(ProgressPhoto photo) async {
    try {
      final f = File(photo.path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
    await (_db.delete(_db.progressPhotos)..where((t) => t.id.equals(photo.id))).go();
  }

  static Future<Directory> _photosDir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'progress_photos'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }
}

final bodyRepositoryProvider = Provider<BodyRepository>((ref) => BodyRepository(ref.watch(databaseProvider)));

final measurementsProvider = StreamProvider<List<BodyMeasurement>>(
  (ref) => ref.watch(bodyRepositoryProvider).watchMeasurements(),
);

final photosProvider = StreamProvider<List<ProgressPhoto>>((ref) => ref.watch(bodyRepositoryProvider).watchPhotos());
