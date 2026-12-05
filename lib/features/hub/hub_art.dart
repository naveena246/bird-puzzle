import '../../shared/art/painted.dart';

/// Which painted crop represents each game on the hub and "coming soon" card.
PaintedCrop hubCrop(int gameId) => switch (gameId) {
  1 => PaintedCrop.lion,
  2 => PaintedCrop.leopard,
  3 => PaintedCrop.peafowl,
  4 => PaintedCrop.chital,
  5 => PaintedCrop.langur,
  6 => PaintedCrop.mugger,
  7 => PaintedCrop.river,
  8 => PaintedCrop.lion,
  9 => PaintedCrop.leopard,
  10 => PaintedCrop.river,
  11 => PaintedCrop.peafowl,
  12 => PaintedCrop.chital,
  13 => PaintedCrop.langur,
  _ => PaintedCrop.forest,
};

/// Portrait crops of the four bundled watercolour paintings. Card 1 of the hub
/// deck uses its crop directly; games 2-14 have faces built in game_faces.dart.
PaintedCrop posterCrop(int gameId) => switch (gameId) {
  1 => const PaintedCrop('assets/puzzles/lion.webp', .5, .5, 1.0),
  2 => const PaintedCrop('assets/puzzles/leopard.jpg', .5, .5, 1.0),
  3 => const PaintedCrop('assets/puzzles/peacock.jpg', .45, .5, .95),
  4 => const PaintedCrop('assets/puzzles/peacock.jpg', .72, .6, .6),
  5 => const PaintedCrop('assets/puzzles/river.jpg', .72, .3, .62),
  6 => const PaintedCrop('assets/puzzles/river.jpg', .5, .72, .8),
  7 => const PaintedCrop('assets/puzzles/river.jpg', .5, .5, 1.0),
  8 => const PaintedCrop('assets/puzzles/lion.webp', .72, .62, .62),
  9 => const PaintedCrop('assets/puzzles/leopard.jpg', .6, .75, .62),
  10 => const PaintedCrop('assets/puzzles/peacock.jpg', .6, .25, .8),
  11 => const PaintedCrop('assets/puzzles/peacock.jpg', .3, .55, .6),
  12 => const PaintedCrop('assets/puzzles/peacock.jpg', .62, .6, .55),
  13 => const PaintedCrop('assets/puzzles/river.jpg', .86, .28, .5),
  _ => const PaintedCrop('assets/puzzles/lion.webp', .4, .25, .9),
};
