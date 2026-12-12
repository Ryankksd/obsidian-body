import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../body/data/body_repository.dart';
import '../../exercises/data/exercise_repository.dart';
import '../../progress/domain/progress_stats.dart';
import '../../progress/presentation/progress_providers.dart';
import '../../settings/data/profile_repository.dart';
import '../../workouts/data/routine_repository.dart';
import '../../workouts/data/session_repository.dart';
import '../../workouts/domain/training_models.dart';
import '../data/demo_vulkan_client.dart';
import '../data/vulkan_client.dart';
import '../data/vulkan_repository.dart';
import '../domain/context_builder.dart';
import '../domain/vulkan_scope.dart';

final vulkanClientProvider = Provider<VulkanClient>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  if (auth.isDemo) return const DemoVulkanClient();
  return EdgeVulkanClient(tokenProvider: () => auth.accessToken);
});

/// Resumo de contexto do usuário (null se ele não permitiu).
final vulkanContextProvider = FutureProvider<String?>((ref) async {
  final profile = await ref.watch(profileProvider.future);
  if (!profile.aiContextAllowed) return null;
  final stats = await ref.watch(progressStatsProvider.future);
  final exercises = await ref.watch(exerciseMapProvider.future);
  final sets = await ref.watch(allLoggedSetsProvider.future);
  final measurements = ref.watch(measurementsProvider).value ?? const [];
  final routines = ref.watch(routinesProvider).value ?? const [];
  final history = ref.watch(sessionHistoryProvider).value ?? const [];
  final user = ref.watch(currentUserProvider);
  final lastWeight = measurements.reversed.map((m) => m.weight).whereType<double>().firstOrNull;
  final lastFat = measurements.reversed.map((m) => m.bodyFat).whereType<double>().firstOrNull;
  return VulkanContextBuilder.build(
    name: profile.name.isNotEmpty ? profile.name : (user?.name ?? 'atleta'),
    goal: TrainingGoal.fromKey(profile.goal),
    unit: WeightUnit.fromKey(profile.unit),
    stats: stats,
    exerciseNames: {for (final e in exercises.values) e.id: e.name},
    stagnantExerciseIds: ProgressStats.stagnantExercises(sets),
    bodyWeight: lastWeight,
    bodyFat: lastFat,
    routineNames: routines.map((r) => r.routine.name).toList(),
    lastWorkout: history.firstOrNull?.session.startedAt.toLocal(),
  );
});

class VulkanChatState {
  const VulkanChatState({this.conversationId, this.streamingText = '', this.streaming = false, this.error, this.pendingUserText});

  final String? conversationId;
  final String streamingText;
  final bool streaming;
  final String? error;
  final String? pendingUserText;

  VulkanChatState copyWith({String? conversationId, String? streamingText, bool? streaming, String? error, bool clearError = false, String? pendingUserText, bool clearPending = false}) =>
      VulkanChatState(
        conversationId: conversationId ?? this.conversationId,
        streamingText: streamingText ?? this.streamingText,
        streaming: streaming ?? this.streaming,
        error: clearError ? null : (error ?? this.error),
        pendingUserText: clearPending ? null : (pendingUserText ?? this.pendingUserText),
      );
}

class VulkanChatController extends Notifier<VulkanChatState> {
  StreamSubscription<String>? _sub;

  @override
  VulkanChatState build() {
    ref.onDispose(() => _sub?.cancel());
    return const VulkanChatState();
  }

  VulkanRepository get _repo => ref.read(vulkanRepositoryProvider);

  void openConversation(String? id) {
    if (state.streaming) return;
    state = VulkanChatState(conversationId: id);
  }

  void newConversation() => openConversation(null);

  Future<void> send(String text) async {
    final message = text.trim();
    if (message.isEmpty || state.streaming) return;

    final inConversation = state.conversationId != null;
    var conversationId = state.conversationId;
    conversationId ??= await _repo.createConversation(message);
    await _repo.addMessage(conversationId, 'user', message);

    // Limite do Vulkan: só treino. Fora do escopo e cumprimentos são
    // respondidos aqui mesmo, sem chamar a IA (nem gastar a cota diária).
    final verdict = VulkanScope.classify(message, inConversation: inConversation);
    if (verdict == ScopeVerdict.offTopic || verdict == ScopeVerdict.greeting) {
      final name = _userName();
      final reply = verdict == ScopeVerdict.offTopic ? VulkanScope.refusal(name) : VulkanScope.greetingReply(name);
      await _repo.addMessage(conversationId, 'assistant', reply);
      state = VulkanChatState(conversationId: conversationId);
      return;
    }

    state = VulkanChatState(conversationId: conversationId, streaming: true);

    final history = await _repo.messages(conversationId);
    final turns = [for (final m in history) ChatTurn(m.role, m.content)];
    String? context;
    try {
      context = await ref.read(vulkanContextProvider.future);
    } catch (_) {
      context = null;
    }
    final name = _userName();

    final buffer = StringBuffer();
    final completer = Completer<void>();
    try {
      final stream = ref.read(vulkanClientProvider).stream(messages: turns, userName: name, context: context);
      _sub = stream.listen(
        (delta) {
          buffer.write(delta);
          state = state.copyWith(streamingText: buffer.toString());
        },
        onError: (Object e) {
          state = state.copyWith(error: e is VulkanException ? e.message : 'O Vulkan se enrolou. Tente de novo.');
          if (!completer.isCompleted) completer.complete();
        },
        onDone: () {
          if (!completer.isCompleted) completer.complete();
        },
        cancelOnError: true,
      );
      await completer.future;
    } on VulkanException catch (e) {
      state = state.copyWith(error: e.message);
    } catch (_) {
      state = state.copyWith(error: 'O Vulkan se enrolou. Tente de novo.');
    }

    final reply = buffer.toString().trim();
    if (reply.isNotEmpty) await _repo.addMessage(conversationId, 'assistant', reply);
    state = state.copyWith(streaming: false, streamingText: '');
  }

  String _userName() {
    final profile = ref.read(profileProvider).value;
    final user = ref.read(currentUserProvider);
    final name = (profile?.name.isNotEmpty ?? false) ? profile!.name : (user?.name ?? '');
    return name.isEmpty ? 'atleta' : name;
  }

  Future<void> stop() async {
    await _sub?.cancel();
    final partial = state.streamingText.trim();
    if (partial.isNotEmpty && state.conversationId != null) {
      await _repo.addMessage(state.conversationId!, 'assistant', '$partial\n\n_(resposta interrompida)_');
    }
    state = state.copyWith(streaming: false, streamingText: '');
  }

  void clearError() => state = state.copyWith(clearError: true);
}

final vulkanChatProvider = NotifierProvider<VulkanChatController, VulkanChatState>(VulkanChatController.new);
