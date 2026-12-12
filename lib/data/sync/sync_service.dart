import 'dart:async';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/providers.dart';
import '../db/app_database.dart';

enum SyncStatus { idle, syncing, offline, error, disabled }

/// Chave que guarda de quem são os dados locais (id do usuário ou [kDemoOwner]).
const kLocalOwnerKey = 'local_owner';
const kDemoOwner = 'demo';

/// Dados do Modo Demonstração nunca vão para uma conta real: ao abrir o app
/// com o backend ligado, apaga os dados locais que vieram do demo (marcados
/// como [kDemoOwner], ou sem dono em instalações anteriores à 1.2.0, quando
/// só existia o modo demo) antes de qualquer login.
Future<void> discardDemoData(AppDatabase db, SharedPreferences prefs, {required bool loggedIn}) async {
  final owner = prefs.getString(kLocalOwnerKey);
  if (owner == kDemoOwner || (owner == null && !loggedIn)) {
    await db.wipeUserData();
    for (final k in prefs.getKeys().where((k) => k.startsWith('sync_')).toList()) {
      await prefs.remove(k);
    }
    await prefs.remove(kLocalOwnerKey);
  }
}

class SyncState {
  const SyncState(this.status, {this.lastSync, this.message});
  final SyncStatus status;
  final DateTime? lastSync;
  final String? message;
}

/// Descreve uma tabela sincronizada.
class SyncTable {
  const SyncTable(this.name, {this.boolColumns = const {}, this.dateColumns = const {}, this.pushFilter});
  final String name;
  final Set<String> boolColumns;
  final Set<String> dateColumns;
  final String? pushFilter;
}

/// Sincronização offline-first com o Supabase.
///
/// - Escritas sempre acontecem no SQLite local e marcam `dirty = 1`.
/// - push: envia linhas sujas (upsert); só limpa `dirty` se a linha não mudou
///   durante o envio.
/// - pull: busca linhas com `updated_at` maior que a marca d'água (relógio
///   do servidor) e aplica, exceto sobre linhas locais ainda sujas (a edição
///   local vence e sobe no próximo push).
/// - Exclusões são lógicas (`deleted = true`) para propagar entre aparelhos.
class SyncService {
  SyncService({required this.db, required this.client, required this.prefs});

  final AppDatabase db;
  final SupabaseClient client;
  final SharedPreferences prefs;

  static const _profileLocalId = 'me';
  static const _base = {'deleted'};
  static const _baseDates = {'updated_at'};

  static final tables = <SyncTable>[
    const SyncTable('profiles', boolColumns: {..._base, 'ai_context_allowed'}, dateColumns: _baseDates),
    const SyncTable('exercises', boolColumns: {..._base, 'is_custom'}, dateColumns: _baseDates, pushFilter: 'is_custom = 1'),
    const SyncTable('routines', boolColumns: {..._base, 'created_by_ai'}, dateColumns: _baseDates),
    const SyncTable('workout_templates', boolColumns: _base, dateColumns: _baseDates),
    const SyncTable('template_exercises', boolColumns: _base, dateColumns: _baseDates),
    const SyncTable('workout_sessions', boolColumns: _base, dateColumns: {..._baseDates, 'started_at', 'ended_at'}),
    const SyncTable('session_sets', boolColumns: {..._base, 'done'}, dateColumns: {..._baseDates, 'completed_at'}),
    const SyncTable('body_measurements', boolColumns: _base, dateColumns: {..._baseDates, 'date'}),
    const SyncTable('nutrition_logs', boolColumns: _base, dateColumns: {..._baseDates, 'date'}),
    const SyncTable('vulkan_conversations', boolColumns: _base, dateColumns: _baseDates),
    const SyncTable('vulkan_messages', boolColumns: _base, dateColumns: {..._baseDates, 'created_at'}),
  ];

  bool _running = false;
  final Map<String, List<String>> _columnsCache = {};

  String? get _userId => client.auth.currentUser?.id;

  String _watermarkKey(String table) => 'sync_wm_${_userId}_$table';

  DateTime? get lastSync {
    final v = prefs.getString('sync_last_${_userId ?? ''}');
    return v == null ? null : DateTime.tryParse(v);
  }

  /// Garante que os dados locais pertencem ao usuário atual. Se outro usuário
  /// entrar neste aparelho, os dados locais do anterior são apagados.
  Future<void> ensureOwner() async {
    final uid = _userId;
    if (uid == null) return;
    final owner = prefs.getString(kLocalOwnerKey);
    if (owner != null && owner != uid) {
      await db.wipeUserData();
      for (final k in prefs.getKeys().where((k) => k.startsWith('sync_')).toList()) {
        await prefs.remove(k);
      }
    }
    await prefs.setString(kLocalOwnerKey, uid);
  }

  Future<SyncState> sync() async {
    final uid = _userId;
    if (uid == null) return const SyncState(SyncStatus.disabled);
    if (_running) return const SyncState(SyncStatus.syncing);
    _running = true;
    try {
      await ensureOwner();
      for (final t in tables) {
        await _push(t, uid);
      }
      for (final t in tables) {
        await _pull(t, uid);
      }
      final now = DateTime.now().toUtc();
      await prefs.setString('sync_last_$uid', now.toIso8601String());
      return SyncState(SyncStatus.idle, lastSync: now);
    } on PostgrestException catch (e) {
      debugPrint('sync postgrest error: ${e.message}');
      return SyncState(SyncStatus.error, lastSync: lastSync, message: e.message);
    } catch (e) {
      final text = e.toString().toLowerCase();
      final offline = text.contains('socket') || text.contains('host lookup') || text.contains('connection');
      debugPrint('sync error: $e');
      return SyncState(offline ? SyncStatus.offline : SyncStatus.error, lastSync: lastSync, message: e.toString());
    } finally {
      _running = false;
    }
  }

  Future<List<String>> _localColumns(String table) async {
    final cached = _columnsCache[table];
    if (cached != null) return cached;
    final rows = await db.customSelect('PRAGMA table_info($table)').get();
    final cols = rows.map((r) => r.read<String>('name')).toList();
    _columnsCache[table] = cols;
    return cols;
  }

  Future<void> _push(SyncTable t, String uid) async {
    final where = ['dirty = 1', if (t.pushFilter != null) t.pushFilter!].join(' AND ');
    final rows = await db.customSelect('SELECT * FROM ${t.name} WHERE $where LIMIT 500').get();
    if (rows.isEmpty) return;
    final payload = <Map<String, dynamic>>[];
    final pushed = <(String, String)>[];
    for (final r in rows) {
      final data = Map<String, dynamic>.from(r.data)..remove('dirty');
      final localId = data['id'] as String;
      pushed.add((localId, data['updated_at'] as String));
      for (final c in t.boolColumns) {
        if (data.containsKey(c)) data[c] = data[c] == 1 || data[c] == true;
      }
      if (t.name == 'profiles') data['id'] = uid;
      data['user_id'] = uid;
      payload.add(data);
    }
    await client.from(t.name).upsert(payload, onConflict: 'id');
    await db.transaction(() async {
      for (final (id, updatedAt) in pushed) {
        await db.customStatement(
          'UPDATE ${t.name} SET dirty = 0 WHERE id = ? AND updated_at = ?',
          [id, updatedAt],
        );
      }
    });
    if (rows.length == 500) await _push(t, uid);
  }

  Future<void> _pull(SyncTable t, String uid) async {
    final cols = await _localColumns(t.name);
    var watermark = prefs.getString(_watermarkKey(t.name)) ?? '1970-01-01T00:00:00Z';
    while (true) {
      final List<dynamic> rows = await client
          .from(t.name)
          .select()
          .eq('user_id', uid)
          .gt('updated_at', watermark)
          .order('updated_at', ascending: true)
          .limit(500);
      if (rows.isEmpty) break;
      await db.transaction(() async {
        for (final raw in rows.cast<Map<String, dynamic>>()) {
          final data = <String, Object?>{};
          for (final c in cols) {
            if (c == 'dirty') continue;
            if (!raw.containsKey(c)) continue;
            var v = raw[c];
            if (t.boolColumns.contains(c)) v = (v == true) ? 1 : 0;
            if (t.dateColumns.contains(c) && v is String) v = DateTime.parse(v).toUtc().toIso8601String();
            data[c] = v;
          }
          if (t.name == 'profiles') data['id'] = _profileLocalId;
          final id = data['id'] as String;
          final local = await db.customSelect(
            'SELECT dirty FROM ${t.name} WHERE id = ?',
            variables: [Variable.withString(id)],
          ).getSingleOrNull();
          if (local != null && local.read<int>('dirty') == 1) continue;
          data['dirty'] = 0;
          final keys = data.keys.toList();
          final placeholders = List.filled(keys.length, '?').join(', ');
          await db.customStatement(
            'INSERT OR REPLACE INTO ${t.name} (${keys.join(', ')}) VALUES ($placeholders)',
            keys.map((k) => data[k]).toList(),
          );
        }
      });
      watermark = (rows.last as Map<String, dynamic>)['updated_at'] as String;
      await prefs.setString(_watermarkKey(t.name), watermark);
      if (rows.length < 500) break;
    }
  }
}

final syncServiceProvider = Provider<SyncService?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;
  return SyncService(db: ref.watch(databaseProvider), client: client, prefs: ref.watch(sharedPreferencesProvider));
});

/// Controla quando sincronizar: ao entrar, periodicamente e sob demanda.
class SyncController extends Notifier<SyncState> {
  Timer? _timer;

  @override
  SyncState build() {
    final service = ref.watch(syncServiceProvider);
    ref.onDispose(() => _timer?.cancel());
    if (service == null) return const SyncState(SyncStatus.disabled);
    _timer = Timer.periodic(const Duration(minutes: 3), (_) => syncNow());
    return SyncState(SyncStatus.idle, lastSync: service.lastSync);
  }

  Future<void> syncNow() async {
    final service = ref.read(syncServiceProvider);
    if (service == null || service.client.auth.currentUser == null) return;
    state = SyncState(SyncStatus.syncing, lastSync: state.lastSync);
    state = await service.sync();
  }
}

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(SyncController.new);
