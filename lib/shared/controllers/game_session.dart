import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

class SessionState {
  const SessionState({
    this.elapsed = Duration.zero,
    this.moves = 0,
    this.done = 0,
    this.total = 0,
    this.completed = false,
    this.peeking = false,
    this.peeksUsed = 0,
  });
  final Duration elapsed;
  final int moves;
  final int done;
  final int total;
  final bool completed;
  final bool peeking;
  final int peeksUsed;

  double get fraction => total == 0 ? 0 : (done / total).clamp(0, 1);

  SessionState copyWith({
    Duration? elapsed,
    int? moves,
    int? done,
    int? total,
    bool? completed,
    bool? peeking,
    int? peeksUsed,
  }) => SessionState(
    elapsed: elapsed ?? this.elapsed,
    moves: moves ?? this.moves,
    done: done ?? this.done,
    total: total ?? this.total,
    completed: completed ?? this.completed,
    peeking: peeking ?? this.peeking,
    peeksUsed: peeksUsed ?? this.peeksUsed,
  );
}

/// Per-play session: timer, moves, progress, completion, hints.
/// Auto-disposed when the play screen leaves the tree, which also cancels the
/// timer so abandoned sessions never leak.
class GameSession extends Notifier<SessionState> {
  Timer? _timer;
  int _holds = 0; // popups open on top of the game stop the clock

  @override
  SessionState build() {
    ref.onDispose(() => _timer?.cancel());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!state.completed && _holds == 0) {
        state = state.copyWith(
          elapsed: state.elapsed + const Duration(seconds: 1),
        );
      }
    });
    return const SessionState();
  }

  /// Stops the clock while a popup (settings, help, "are you sure?") is open.
  /// Every [hold] must be matched by a [release].
  void hold() => _holds++;
  void release() {
    if (_holds > 0) _holds--;
  }

  void setTotal(int total) => state = state.copyWith(total: total, done: 0);
  void setProgress(int done) {
    // The last piece stops the clock at once: "time's up" must not appear
    // while the finished picture is still being shown off.
    if (state.total > 0 && done >= state.total) _timer?.cancel();
    state = state.copyWith(done: done);
  }

  void addMove() => state = state.copyWith(moves: state.moves + 1);
  void complete() {
    if (state.completed) return;
    _timer?.cancel();
    state = state.copyWith(completed: true, done: state.total);
  }

  void peek(bool on) {
    if (state.completed) return;
    state = state.copyWith(
      peeking: on,
      peeksUsed: on ? state.peeksUsed + 1 : state.peeksUsed,
    );
  }
}

final gameSessionProvider =
    NotifierProvider.autoDispose<GameSession, SessionState>(GameSession.new);
