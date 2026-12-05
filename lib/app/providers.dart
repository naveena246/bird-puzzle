import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/audio/audio_service.dart';
import '../data/models/wildlife.dart';
import '../data/repositories/wildlife_repository.dart';

final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('override in main'),
);

final wildlifeProvider = FutureProvider<WildlifeData>(
  (ref) => const WildlifeRepository().load(),
);

final audioProvider = Provider<AudioService>((ref) {
  final svc = AudioService();
  svc.muted = ref.read(mutedProvider);
  ref.onDispose(svc.dispose);
  return svc;
});

/// Persisted language (gu default for the Gujarat kiosk).
class LocaleNotifier extends Notifier<Locale> {
  static const key = 'locale';
  @override
  Locale build() =>
      Locale(ref.read(sharedPrefsProvider).getString(key) ?? 'gu');
  void set(Locale l) {
    state = l;
    ref.read(sharedPrefsProvider).setString(key, l.languageCode);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);

class MutedNotifier extends Notifier<bool> {
  static const key = 'muted';
  @override
  bool build() => ref.read(sharedPrefsProvider).getBool(key) ?? false;
  void set(bool v) {
    state = v;
    ref.read(sharedPrefsProvider).setBool(key, v);
    ref.read(audioProvider).setMuted(v);
  }
}

final mutedProvider = NotifierProvider<MutedNotifier, bool>(MutedNotifier.new);

/// Configurable kiosk inactivity timeout (seconds), persisted. Default 90.
class IdleSecondsNotifier extends Notifier<int> {
  static const key = 'idleSeconds';
  @override
  int build() => ref.read(sharedPrefsProvider).getInt(key) ?? 90;
  void set(int v) {
    state = v;
    ref.read(sharedPrefsProvider).setInt(key, v);
  }
}

final idleSecondsProvider = NotifierProvider<IdleSecondsNotifier, int>(
  IdleSecondsNotifier.new,
);

/// Where the visitor was on the game chooser, so coming back from a game puts
/// them in the same view, filter and position instead of the start of the deck.
/// Plain mutable memory (not reactive): the chooser reads it once when it opens.
class HubMemory {
  /// Index into `GameCategory.values`, or null for every game.
  int? filter;

  /// Index into the chooser's view modes (deck, list, tile).
  int view = 0;

  /// Focused card in the deck.
  int page = 0;

  /// Scroll offset in the list and tile views.
  double scroll = 0;

  void reset() {
    filter = null;
    view = 0;
    page = 0;
    scroll = 0;
  }
}

final hubMemoryProvider = Provider<HubMemory>((ref) => HubMemory());
