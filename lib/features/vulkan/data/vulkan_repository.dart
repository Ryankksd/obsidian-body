import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../data/db/app_database.dart';

/// Histórico de conversas com o Vulkan (local + sincronizado).
class VulkanRepository {
  VulkanRepository(this._db);
  final AppDatabase _db;

  Stream<List<VulkanConversation>> watchConversations() => (_db.select(_db.vulkanConversations)
        ..where((t) => t.deleted.equals(false))
        ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
      .watch();

  Stream<List<VulkanMessage>> watchMessages(String conversationId) => (_db.select(_db.vulkanMessages)
        ..where((t) => t.conversationId.equals(conversationId) & t.deleted.equals(false))
        ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
      .watch();

  Future<List<VulkanMessage>> messages(String conversationId) => (_db.select(_db.vulkanMessages)
        ..where((t) => t.conversationId.equals(conversationId) & t.deleted.equals(false))
        ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
      .get();

  Future<String> createConversation(String title) async {
    final id = newId();
    await _db.into(_db.vulkanConversations).insert(
          VulkanConversationsCompanion.insert(id: id, title: Value(_shorten(title))),
        );
    return id;
  }

  Future<String> addMessage(String conversationId, String role, String content) async {
    final id = newId();
    await _db.into(_db.vulkanMessages).insert(
          VulkanMessagesCompanion.insert(id: id, conversationId: conversationId, role: role, content: content),
        );
    await (_db.update(_db.vulkanConversations)..where((t) => t.id.equals(conversationId)))
        .write(VulkanConversationsCompanion(updatedAt: Value(nowUtc()), dirty: const Value(true)));
    return id;
  }

  Future<void> updateMessage(String id, String content) =>
      (_db.update(_db.vulkanMessages)..where((t) => t.id.equals(id))).write(
        VulkanMessagesCompanion(content: Value(content), updatedAt: Value(nowUtc()), dirty: const Value(true)),
      );

  Future<void> deleteConversation(String id) async {
    await (_db.update(_db.vulkanMessages)..where((t) => t.conversationId.equals(id))).write(
      VulkanMessagesCompanion(deleted: const Value(true), updatedAt: Value(nowUtc()), dirty: const Value(true)),
    );
    await (_db.update(_db.vulkanConversations)..where((t) => t.id.equals(id))).write(
      VulkanConversationsCompanion(deleted: const Value(true), updatedAt: Value(nowUtc()), dirty: const Value(true)),
    );
  }

  static String _shorten(String s) {
    final clean = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return clean.length <= 48 ? clean : '${clean.substring(0, 45)}…';
  }
}

final vulkanRepositoryProvider = Provider<VulkanRepository>((ref) => VulkanRepository(ref.watch(databaseProvider)));

final vulkanConversationsProvider = StreamProvider<List<VulkanConversation>>(
  (ref) => ref.watch(vulkanRepositoryProvider).watchConversations(),
);

final vulkanMessagesProvider = StreamProvider.family<List<VulkanMessage>, String>(
  (ref, id) => ref.watch(vulkanRepositoryProvider).watchMessages(id),
);
