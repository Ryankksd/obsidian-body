import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/providers.dart';
import '../../../data/db/app_database.dart';

/// Exportação/importação de dados (LGPD — portabilidade).
class DataPortability {
  DataPortability(this._db);
  final AppDatabase _db;

  static const formatVersion = 1;

  /// JSON completo com todas as tabelas do usuário.
  Future<String> exportJson() async {
    final data = <String, dynamic>{
      'app': 'Obsidian Body',
      'format': formatVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
    };
    for (final t in kSyncedTables) {
      final where = t == 'exercises' ? 'WHERE is_custom = 1' : '';
      final rows = await _db.customSelect('SELECT * FROM $t $where').get();
      data[t] = [for (final r in rows) Map<String, dynamic>.from(r.data)..remove('dirty')];
    }
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// CSV de todas as séries concluídas (abre no Excel/Sheets).
  Future<String> exportSetsCsv() async {
    final rows = await _db.customSelect(
      'SELECT w.started_at, w.name AS workout, e.name AS exercise, s.set_index, s.set_type, s.weight, s.reps, s.rpe, s.rir '
      'FROM session_sets s '
      'JOIN workout_sessions w ON w.id = s.session_id '
      'LEFT JOIN exercises e ON e.id = s.exercise_id '
      'WHERE s.done = 1 AND s.deleted = 0 AND w.deleted = 0 AND w.ended_at IS NOT NULL '
      'ORDER BY w.started_at, s.exercise_order, s.set_index',
    ).get();
    String esc(Object? v) {
      final s = v?.toString() ?? '';
      return s.contains(RegExp(r'[;"\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
    }

    final b = StringBuffer('data;treino;exercicio;serie;tipo;carga_kg;reps;rpe;rir\n');
    for (final r in rows) {
      final date = DateTime.parse(r.read<String>('started_at')).toLocal();
      b.writeln([
        date.toIso8601String().substring(0, 16).replaceFirst('T', ' '),
        r.data['workout'],
        r.data['exercise'],
        (r.read<int>('set_index')) + 1,
        r.data['set_type'],
        _num(r.data['weight']),
        r.data['reps'],
        _num(r.data['rpe']),
        r.data['rir'] ?? '',
      ].map(esc).join(';'));
    }
    return b.toString();
  }

  static String _num(Object? v) {
    if (v is! num) return '';
    final d = v.toDouble();
    return (d == d.roundToDouble() ? d.toStringAsFixed(0) : d.toString()).replaceAll('.', ',');
  }

  /// Importa um JSON exportado (mescla: linhas com o mesmo id são substituídas).
  /// Retorna o número de linhas importadas.
  Future<int> importJson(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic> || decoded['app'] != 'Obsidian Body') {
      throw const FormatException('Arquivo não é um backup do Obsidian Body.');
    }
    var count = 0;
    await _db.transaction(() async {
      for (final t in kSyncedTables) {
        final rows = decoded[t];
        if (rows is! List) continue;
        final cols = (await _db.customSelect('PRAGMA table_info($t)').get()).map((r) => r.read<String>('name')).toSet();
        for (final row in rows.whereType<Map<String, dynamic>>()) {
          final data = <String, Object?>{
            for (final e in row.entries)
              if (cols.contains(e.key)) e.key: e.value is bool ? ((e.value as bool) ? 1 : 0) : e.value,
          };
          if (!data.containsKey('id')) continue;
          data['dirty'] = 1;
          final keys = data.keys.toList();
          await _db.customStatement(
            'INSERT OR REPLACE INTO $t (${keys.join(', ')}) VALUES (${List.filled(keys.length, '?').join(', ')})',
            keys.map((k) => data[k]).toList(),
          );
          count++;
        }
      }
    });
    return count;
  }

  /// Salva/compartilha um arquivo: diálogo "Salvar como" no Windows,
  /// compartilhamento nativo no Android.
  static Future<bool> saveOrShare({required String fileName, required String content, required String mime}) async {
    if (Platform.isAndroid) {
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, fileName));
      await file.writeAsString(content);
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: mime)], subject: 'Obsidian Body — $fileName'));
      return true;
    }
    final location = await getSaveLocation(suggestedName: fileName);
    if (location == null) return false;
    await File(location.path).writeAsString(content);
    return true;
  }

  static Future<String?> pickJson() async {
    const group = XTypeGroup(label: 'JSON', extensions: ['json'], mimeTypes: ['application/json']);
    final file = await openFile(acceptedTypeGroups: [group]);
    return file?.readAsString();
  }
}

final dataPortabilityProvider = Provider<DataPortability>((ref) => DataPortability(ref.watch(databaseProvider)));
