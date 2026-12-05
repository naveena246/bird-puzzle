import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Picks which painting a game uses, so visitors keep seeing new pictures.
///
/// It works like a shuffled deck: every picture is dealt once before any is
/// dealt again, and a new deck never starts with the picture that just ended
/// the previous one. The deck lives for the whole session, so the variety
/// carries across games, not just within one.
class PictureShuffle {
  PictureShuffle({math.Random? random}) : _rnd = random ?? math.Random();

  final math.Random _rnd;
  final List<int> _deck = [];
  int _count = 0;
  int? _last;

  /// The next picture index in `[0, count)`.
  int next(int count) {
    if (count <= 1) return 0;
    if (count != _count) {
      // The set of pictures changed; start a fresh deck.
      _count = count;
      _deck.clear();
    }
    if (_deck.isEmpty) {
      _deck
        ..addAll(List<int>.generate(count, (i) => i))
        ..shuffle(_rnd);
      if (_deck.first == _last) {
        final j = 1 + _rnd.nextInt(count - 1);
        final t = _deck[0];
        _deck[0] = _deck[j];
        _deck[j] = t;
      }
    }
    return _last = _deck.removeAt(0);
  }
}

final pictureShuffleProvider = Provider<PictureShuffle>(
  (ref) => PictureShuffle(),
);
