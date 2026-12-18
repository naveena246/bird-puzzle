import 'dart:ui';

/// Wildlife Tangram figures: five birds. Each is the standard seven pieces
/// (2 large triangles, 1 medium triangle, 2 small triangles, 1 square, 1
/// parallelogram) assembled with zero overlap, in a unit square. Verified by
/// test/games/tangram_test.dart. NEEDS REVIEW by a designer.
class TangramFigure {
  const TangramFigure(this.birdId, this.pieces);
  final String birdId;
  final Map<String, List<Offset>> pieces;
}

const tangramFigures = <TangramFigure>[
  TangramFigure('goose', {
    'LT1': [
      Offset(0.29200, 0.60400),
      Offset(0.70800, 0.60400),
      Offset(0.50000, 0.81200),
    ],
    'LT2': [
      Offset(0.50000, 0.60400),
      Offset(0.91600, 0.60400),
      Offset(0.70800, 0.39600),
    ],
    'MT': [
      Offset(0.29200, 0.60400),
      Offset(0.50000, 0.60400),
      Offset(0.50000, 0.39600),
    ],
    'PAR': [
      Offset(0.29200, 0.60400),
      Offset(0.29200, 0.39600),
      Offset(0.39600, 0.29200),
      Offset(0.39600, 0.50000),
    ],
    'SQ': [
      Offset(0.29200, 0.18800),
      Offset(0.39600, 0.29200),
      Offset(0.29200, 0.39600),
      Offset(0.18800, 0.29200),
    ],
    'ST1': [
      Offset(0.08400, 0.18800),
      Offset(0.29200, 0.18800),
      Offset(0.18800, 0.29200),
    ],
    'ST2': [
      Offset(0.91600, 0.60400),
      Offset(0.91600, 0.39600),
      Offset(0.81200, 0.50000),
    ],
  }),
  TangramFigure('flying bird', {
    'LT1': [
      Offset(0.08000, 0.45333),
      Offset(0.45333, 0.45333),
      Offset(0.26667, 0.64000),
    ],
    'LT2': [
      Offset(0.45333, 0.45333),
      Offset(0.82667, 0.45333),
      Offset(0.64000, 0.64000),
    ],
    'SQ': [
      Offset(0.45333, 0.45333),
      Offset(0.54667, 0.54667),
      Offset(0.45333, 0.64000),
      Offset(0.36000, 0.54667),
    ],
    'ST1': [
      Offset(0.36000, 0.45333),
      Offset(0.54667, 0.45333),
      Offset(0.45333, 0.36000),
    ],
    'ST2': [
      Offset(0.36000, 0.73333),
      Offset(0.54667, 0.73333),
      Offset(0.45333, 0.64000),
    ],
    'MT': [
      Offset(0.08000, 0.45333),
      Offset(0.08000, 0.26667),
      Offset(0.26667, 0.45333),
    ],
    'PAR': [
      Offset(0.64000, 0.45333),
      Offset(0.82667, 0.45333),
      Offset(0.92000, 0.36000),
      Offset(0.73333, 0.36000),
    ],
  }),
  TangramFigure('owl', {
    'LT1': [
      Offset(0.29200, 0.34400),
      Offset(0.29200, 0.76000),
      Offset(0.50000, 0.55200),
    ],
    'LT2': [
      Offset(0.70800, 0.34400),
      Offset(0.70800, 0.76000),
      Offset(0.50000, 0.55200),
    ],
    'SQ': [
      Offset(0.50000, 0.34400),
      Offset(0.60400, 0.44800),
      Offset(0.50000, 0.55200),
      Offset(0.39600, 0.44800),
    ],
    'ST1': [
      Offset(0.29200, 0.13600),
      Offset(0.29200, 0.34400),
      Offset(0.39600, 0.24000),
    ],
    'ST2': [
      Offset(0.70800, 0.13600),
      Offset(0.70800, 0.34400),
      Offset(0.60400, 0.24000),
    ],
    'MT': [
      Offset(0.50000, 0.55200),
      Offset(0.50000, 0.76000),
      Offset(0.70800, 0.76000),
    ],
    'PAR': [
      Offset(0.39600, 0.65600),
      Offset(0.50000, 0.55200),
      Offset(0.50000, 0.76000),
      Offset(0.39600, 0.86400),
    ],
  }),
  TangramFigure('peacock', {
    'LT1': [
      Offset(0.08400, 0.65600),
      Offset(0.50000, 0.65600),
      Offset(0.29200, 0.44800),
    ],
    'LT2': [
      Offset(0.50000, 0.24000),
      Offset(0.50000, 0.65600),
      Offset(0.29200, 0.44800),
    ],
    'MT': [
      Offset(0.50000, 0.65600),
      Offset(0.50000, 0.44800),
      Offset(0.70800, 0.65600),
    ],
    'PAR': [
      Offset(0.60400, 0.34400),
      Offset(0.70800, 0.44800),
      Offset(0.70800, 0.65600),
      Offset(0.60400, 0.55200),
    ],
    'SQ': [
      Offset(0.70800, 0.24000),
      Offset(0.81200, 0.34400),
      Offset(0.70800, 0.44800),
      Offset(0.60400, 0.34400),
    ],
    'ST1': [
      Offset(0.70800, 0.24000),
      Offset(0.91600, 0.24000),
      Offset(0.81200, 0.34400),
    ],
    'ST2': [
      Offset(0.39600, 0.76000),
      Offset(0.60400, 0.76000),
      Offset(0.50000, 0.65600),
    ],
  }),
  TangramFigure('parakeet', {
    'LT1': [
      Offset(0.44800, 0.24000),
      Offset(0.44800, 0.65600),
      Offset(0.65600, 0.44800),
    ],
    'LT2': [
      Offset(0.44800, 0.24000),
      Offset(0.44800, 0.65600),
      Offset(0.24000, 0.44800),
    ],
    'SQ': [
      Offset(0.55200, 0.13600),
      Offset(0.65600, 0.24000),
      Offset(0.55200, 0.34400),
      Offset(0.44800, 0.24000),
    ],
    'ST1': [
      Offset(0.55200, 0.13600),
      Offset(0.76000, 0.13600),
      Offset(0.65600, 0.24000),
    ],
    'PAR': [
      Offset(0.24000, 0.44800),
      Offset(0.34400, 0.55200),
      Offset(0.34400, 0.76000),
      Offset(0.24000, 0.65600),
    ],
    'MT': [
      Offset(0.24000, 0.65600),
      Offset(0.24000, 0.86400),
      Offset(0.44800, 0.86400),
    ],
    'ST2': [
      Offset(0.44800, 0.65600),
      Offset(0.65600, 0.65600),
      Offset(0.55200, 0.55200),
    ],
  }),
];
