import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/haptics.dart';
import '../../../core/services/notification_service.dart';
import '../data/session_repository.dart';

final activeSessionProvider = StreamProvider<SessionView?>(
  (ref) => ref.watch(sessionRepositoryProvider).watchActive(),
);

final sessionViewProvider = StreamProvider.family<SessionView?, String>(
  (ref, id) => ref.watch(sessionRepositoryProvider).watchSession(id),
);

/// Relógio de 1 s para cronômetros.
final tickerProvider = StreamProvider<DateTime>(
  (ref) => Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now()),
);

class RestTimerState {
  const RestTimerState({this.endsAt, this.total = Duration.zero, this.label});
  final DateTime? endsAt;
  final Duration total;
  final String? label;

  bool get running => endsAt != null && endsAt!.isAfter(DateTime.now());

  Duration remaining(DateTime now) {
    if (endsAt == null) return Duration.zero;
    final r = endsAt!.difference(now);
    return r.isNegative ? Duration.zero : r;
  }
}

/// Timer de descanso: dispara automaticamente ao concluir uma série,
/// agenda uma notificação (funciona com o app em segundo plano) e vibra ao
/// terminar no Android.
class RestTimerController extends Notifier<RestTimerState> {
  Timer? _timer;

  @override
  RestTimerState build() {
    ref.onDispose(() => _timer?.cancel());
    return const RestTimerState();
  }

  void start(Duration duration, {String? label}) {
    if (duration <= Duration.zero) return;
    _timer?.cancel();
    final endsAt = DateTime.now().add(duration);
    state = RestTimerState(endsAt: endsAt, total: duration, label: label);
    NotificationService.instance.scheduleRestEnd(duration, exerciseName: label);
    _timer = Timer(duration, () {
      Haptics.celebrate();
      state = const RestTimerState();
    });
  }

  void add(Duration delta) {
    final s = state;
    if (s.endsAt == null) return;
    final newEnd = s.endsAt!.add(delta);
    final remaining = newEnd.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      skip();
      return;
    }
    start(remaining, label: s.label);
    state = RestTimerState(endsAt: newEnd, total: s.total + delta, label: s.label);
  }

  void skip() {
    _timer?.cancel();
    NotificationService.instance.cancelRest();
    state = const RestTimerState();
  }
}

final restTimerProvider = NotifierProvider<RestTimerController, RestTimerState>(RestTimerController.new);
