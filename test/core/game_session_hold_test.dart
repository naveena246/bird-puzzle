import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/shared/controllers/game_session.dart';

/// A popup open on top of a game (settings, help, "are you sure?") stops the
/// game clock, so reading it costs the visitor none of their time.
void main() {
  test('the clock stops while a popup holds it, and carries on after', () {
    fakeAsync((async) {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      c.listen(gameSessionProvider, (_, _) {});
      final s = c.read(gameSessionProvider.notifier);

      async.elapse(const Duration(seconds: 3));
      expect(c.read(gameSessionProvider).elapsed.inSeconds, 3);

      s.hold();
      async.elapse(const Duration(seconds: 10));
      expect(c.read(gameSessionProvider).elapsed.inSeconds, 3);

      s.release();
      async.elapse(const Duration(seconds: 2));
      expect(c.read(gameSessionProvider).elapsed.inSeconds, 5);
    });
  });

  test('two popups: the clock waits for both', () {
    fakeAsync((async) {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      c.listen(gameSessionProvider, (_, _) {});
      final s = c.read(gameSessionProvider.notifier);
      s.hold();
      s.hold();
      s.release();
      async.elapse(const Duration(seconds: 5));
      expect(c.read(gameSessionProvider).elapsed.inSeconds, 0);
      s.release();
      s.release(); // an extra release never goes negative
      async.elapse(const Duration(seconds: 1));
      expect(c.read(gameSessionProvider).elapsed.inSeconds, 1);
    });
  });
}
