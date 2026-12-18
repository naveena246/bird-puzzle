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

/// Portrait crops of the bundled watercolour paintings. Card 1 of the hub deck
/// uses its crop directly; games 2-14 have faces built in game_faces.dart. The
/// six picture-puzzle games (1-5 and 7) show the bird paintings.
PaintedCrop posterCrop(int gameId) => switch (gameId) {
  1 => const PaintedCrop('assets/puzzles/birds/peafowl.webp', .5, .5, 1.0),
  2 => const PaintedCrop('assets/puzzles/birds/green_pigeon.webp', .5, .5, 1.0),
  3 => const PaintedCrop('assets/puzzles/birds/parakeet.webp', .5, .5, 1.0),
  4 => const PaintedCrop('assets/puzzles/birds/eagle_owl.webp', .5, .5, 1.0),
  5 => const PaintedCrop('assets/puzzles/birds/barbet.webp', .5, .5, 1.0),
  6 => const PaintedCrop('assets/puzzles/river.jpg', .5, .72, .8),
  7 => const PaintedCrop('assets/puzzles/birds/spotted_dove.webp', .5, .5, 1.0),
  8 => const PaintedCrop('assets/puzzles/lion.webp', .72, .62, .62),
  9 => const PaintedCrop('assets/puzzles/leopard.jpg', .6, .75, .62),
  10 => const PaintedCrop('assets/puzzles/peacock.jpg', .6, .25, .8),
  11 => const PaintedCrop('assets/puzzles/peacock.jpg', .3, .55, .6),
  12 => const PaintedCrop('assets/puzzles/peacock.jpg', .62, .6, .55),
  13 => const PaintedCrop('assets/puzzles/river.jpg', .86, .28, .5),
  _ => const PaintedCrop('assets/puzzles/lion.webp', .4, .25, .9),
};
