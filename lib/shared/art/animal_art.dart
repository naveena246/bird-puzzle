import 'dart:math' as math;
import 'dart:ui';

import 'part.dart';
import 'shapes.dart';

/// Single source of truth for every animal's look. The same [Part] list drives
/// the full character, the silhouette, the footprints' companion art and the
/// "Build the Animal" pieces, so each animal keeps one identity everywhere.
///
/// NOTE: this is the temporary, code-drawn illustration set. Final hand-painted
/// artwork can replace it by registering image parts with the same part ids.
abstract final class AnimalArt {
  static const partIds = [
    'tail',
    'backLegs',
    'body',
    'frontLegs',
    'head',
    'extra',
  ];

  static final Map<String, List<Part>> _cache = {};

  static List<Part> parts(String id) =>
      _cache.putIfAbsent(id, () => _build(id));

  static Rect boundsOf(String id) {
    Rect? r;
    for (final p in parts(id)) {
      final b = p.bounds;
      r = r == null ? b : r.expandToInclude(b);
    }
    return r ?? const Rect.fromLTWH(0, 0, 100, 100);
  }

  static List<Part> _build(String id) {
    final list = switch (id) {
      'lion' => _lion(),
      'leopard' => _leopard(),
      'chital' => _deer(chital: true),
      'sambar' => _deer(chital: false),
      'nilgai' => _nilgai(),
      'hyena' => _hyena(),
      'jackal' => _jackal(),
      'peafowl' => _peafowl(),
      'langur' => _langur(),
      'mugger' => _mugger(),
      _ => throw ArgumentError('No art for $id'),
    };
    list.sort((a, b) => a.z.compareTo(b.z));
    return list;
  }

  // Palette shared by the illustrations (kept close to the Gir design tokens).
  static const _ink = Color(0xFF2B1D14);
  static const _white = Color(0xFFFFF4DE);
  static const _eye = Color(0xFF2A1A10);

  static Shape _eyeShape(double x, double y, [double r = 1.7]) =>
      Shape(oval(x, y, r, r), _eye, detail: true, outline: false);
  static Shape _shine(double x, double y) =>
      Shape(oval(x, y, 0.55, 0.55), _white, detail: true, outline: false);

  // ---------------------------------------------------------------- big cats
  static List<Part> _lion() {
    const fur = Color(0xFFD9A441),
        belly = Color(0xFFEBCB86),
        mane = Color(0xFF8B5A2B),
        dark = Color(0xFF5A3A1E);
    return [
      Part('tail', 0, [
        Shape(
          smooth([
            const Offset(21, 47),
            const Offset(10, 52),
            const Offset(7, 62),
            const Offset(9, 72),
            const Offset(12, 72),
            const Offset(12, 62),
            const Offset(15, 53),
            const Offset(22, 51),
          ]),
          fur,
        ),
        Shape(oval(10.5, 74, 3.6, 5.5), dark),
      ]),
      Part('backLegs', 1, [
        Shape(limb(30, 52, 90, 11, 9), darken(fur, .12)),
        Shape(limb(39, 52, 90, 11, 9), fur),
        Shape(oval(30, 90, 6, 2.6), fur, outline: true),
        Shape(oval(39, 90, 6, 2.6), fur),
      ]),
      Part('body', 2, [
        Shape(
          smooth([
            const Offset(21, 48),
            const Offset(32, 38),
            const Offset(50, 37),
            const Offset(66, 41),
            const Offset(72, 52),
            const Offset(66, 62),
            const Offset(48, 66),
            const Offset(30, 63),
            const Offset(22, 57),
          ]),
          fur,
        ),
        Shape(
          smooth([
            const Offset(30, 62),
            const Offset(48, 66),
            const Offset(66, 62),
            const Offset(58, 58),
            const Offset(40, 59),
          ]),
          belly,
          detail: true,
          outline: false,
        ),
      ]),
      Part('frontLegs', 3, [
        Shape(limb(60, 52, 90, 12, 10), darken(fur, .12)),
        Shape(limb(69, 52, 90, 12, 10), fur),
        Shape(oval(60, 90, 6.4, 2.8), fur),
        Shape(oval(69, 90, 6.4, 2.8), fur),
      ]),
      Part('extra', 4, [
        // The mane: a big shaggy ring behind the face.
        Shape(
          smooth([
            const Offset(66, 28),
            const Offset(74, 18),
            const Offset(86, 17),
            const Offset(94, 26),
            const Offset(97, 38),
            const Offset(93, 52),
            const Offset(84, 59),
            const Offset(72, 57),
            const Offset(64, 48),
            const Offset(62, 37),
          ]),
          mane,
        ),
        Shape(
          smooth([
            const Offset(70, 30),
            const Offset(78, 24),
            const Offset(88, 26),
            const Offset(92, 36),
            const Offset(88, 48),
            const Offset(78, 52),
            const Offset(70, 45),
          ]),
          darken(mane, .15),
          detail: true,
          outline: false,
        ),
      ]),
      Part('head', 5, [
        Shape(
          smooth([
            const Offset(72, 36),
            const Offset(78, 29),
            const Offset(87, 30),
            const Offset(92, 38),
            const Offset(91, 47),
            const Offset(84, 52),
            const Offset(76, 50),
            const Offset(72, 43),
          ]),
          fur,
        ),
        Shape(oval(86, 45, 6.2, 4.4), belly, detail: true, outline: false),
        Shape(oval(91.5, 40.5, 2.1, 1.6), _ink, detail: true, outline: false),
        Shape(oval(75.5, 29.5, 3, 3), fur),
        Shape(oval(75.5, 29.8, 1.4, 1.4), _ink, detail: true, outline: false),
        _eyeShape(83, 37, 1.5),
        _shine(83.4, 36.5),
        Shape(
          Path()
            ..moveTo(88, 49)
            ..quadraticBezierTo(90, 51, 92, 49),
          _ink,
          detail: true,
          strokeOnly: true,
          strokeWidth: 0.9,
        ),
      ]),
    ];
  }

  static List<Part> _leopard() {
    const fur = Color(0xFFE2AE48), belly = Color(0xFFF1D79A);
    Shape spot(double x, double y, [double r = 2.3]) => Shape(
      ring(x, y, r),
      _ink,
      detail: true,
      strokeOnly: true,
      strokeWidth: 1.5,
    );
    return [
      Part('tail', 0, [
        Shape(
          smooth([
            const Offset(21, 50),
            const Offset(9, 52),
            const Offset(4, 44),
            const Offset(5, 33),
            const Offset(9, 33),
            const Offset(9, 43),
            const Offset(14, 47),
            const Offset(22, 54),
          ]),
          fur,
        ),
        Shape(oval(7, 32, 3, 3.5), _ink),
      ]),
      Part('backLegs', 1, [
        Shape(limb(29, 54, 90, 10, 8), darken(fur, .12)),
        Shape(limb(38, 54, 90, 10, 8), fur),
        Shape(oval(29, 90, 5.5, 2.4), fur),
        Shape(oval(38, 90, 5.5, 2.4), fur),
        spot(30, 66, 1.4),
        spot(39, 68, 1.4),
      ]),
      Part('body', 2, [
        Shape(
          smooth([
            const Offset(20, 52),
            const Offset(30, 42),
            const Offset(50, 41),
            const Offset(66, 44),
            const Offset(71, 53),
            const Offset(65, 62),
            const Offset(48, 65),
            const Offset(30, 64),
            const Offset(21, 58),
          ]),
          fur,
        ),
        Shape(
          smooth([
            const Offset(30, 63),
            const Offset(48, 65),
            const Offset(65, 61),
            const Offset(56, 58),
            const Offset(40, 58),
          ]),
          belly,
          detail: true,
          outline: false,
        ),
        spot(32, 48),
        spot(42, 46),
        spot(52, 46),
        spot(61, 49),
        spot(36, 56),
        spot(47, 54),
        spot(57, 55),
        spot(26, 54),
      ]),
      Part('frontLegs', 3, [
        Shape(limb(60, 54, 90, 11, 9), darken(fur, .12)),
        Shape(limb(68, 54, 90, 11, 9), fur),
        Shape(oval(60, 90, 5.8, 2.5), fur),
        Shape(oval(68, 90, 5.8, 2.5), fur),
        spot(61, 68, 1.4),
        spot(69, 66, 1.4),
      ]),
      Part('head', 5, [
        Shape(
          smooth([
            const Offset(68, 38),
            const Offset(75, 30),
            const Offset(85, 31),
            const Offset(91, 39),
            const Offset(90, 48),
            const Offset(83, 53),
            const Offset(74, 51),
            const Offset(69, 45),
          ]),
          fur,
        ),
        Shape(oval(85, 46, 5.6, 4), belly, detail: true, outline: false),
        Shape(oval(90.5, 41.5, 2, 1.5), _ink, detail: true, outline: false),
        Shape(oval(73, 31, 3, 3.2), fur),
        Shape(oval(73, 31.3, 1.4, 1.4), _ink, detail: true, outline: false),
        Shape(oval(81, 31, 3, 3.2), fur),
        _eyeShape(82, 38, 1.5),
        _shine(82.4, 37.5),
        spot(76, 38, 1),
        spot(78, 44, 1),
      ]),
    ];
  }

  // ------------------------------------------------------------------ deer
  static List<Part> _deer({required bool chital}) {
    final fur = chital ? const Color(0xFFC77B42) : const Color(0xFF6E4C39);
    final belly = chital ? _white : const Color(0xFF9A7A62);
    final antlerC = chital ? const Color(0xFFE9D9B5) : const Color(0xFFD7C49C);
    final sc = chital ? 1.0 : 1.08;
    Offset p(double x, double y) =>
        Offset(50 + (x - 50) * sc, 52 + (y - 52) * sc);
    Shape dot(double x, double y) =>
        Shape(oval(x, y, 1.15, 1.15), _white, detail: true, outline: false);
    return [
      Part('tail', 0, [
        Shape(
          smooth([p(21, 46), p(14, 46), p(12, 54), p(20, 54)]),
          chital ? fur : darken(fur, .1),
        ),
        Shape(
          smooth([p(17, 51), p(13, 56), p(19, 56)]),
          _white,
          detail: true,
          outline: false,
        ),
      ]),
      Part('backLegs', 1, [
        Shape(limb(30 * sc + 50 * (1 - sc), 56, 90, 8, 4.5), darken(fur, .14)),
        Shape(limb(38 * sc + 50 * (1 - sc), 56, 90, 8.5, 4.8), fur),
        Shape(oval(30 * sc + 50 * (1 - sc), 90, 3, 1.5), _ink, outline: false),
        Shape(oval(38 * sc + 50 * (1 - sc), 90, 3, 1.5), _ink, outline: false),
      ]),
      Part('body', 2, [
        Shape(
          smooth([
            p(20, 50),
            p(28, 40),
            p(46, 38),
            p(62, 41),
            p(70, 49),
            p(66, 60),
            p(48, 64),
            p(30, 63),
            p(21, 58),
          ]),
          fur,
        ),
        Shape(
          smooth([p(28, 62), p(46, 64), p(62, 60), p(52, 57), p(38, 58)]),
          belly,
          detail: true,
          outline: false,
        ),
        if (chital) ...[
          dot(30, 46),
          dot(38, 44),
          dot(46, 43),
          dot(54, 44),
          dot(62, 47),
          dot(34, 52),
          dot(42, 51),
          dot(50, 51),
          dot(58, 53),
          dot(26, 52),
          dot(46, 57),
          dot(36, 58),
        ],
      ]),
      Part('frontLegs', 3, [
        Shape(
          limb(60 * sc + 50 * (1 - sc), 54, 90, 7.5, 4.2),
          darken(fur, .14),
        ),
        Shape(limb(68 * sc + 50 * (1 - sc), 54, 90, 8, 4.4), fur),
        Shape(
          oval(60 * sc + 50 * (1 - sc), 90, 2.8, 1.4),
          _ink,
          outline: false,
        ),
        Shape(
          oval(68 * sc + 50 * (1 - sc), 90, 2.8, 1.4),
          _ink,
          outline: false,
        ),
      ]),
      Part('extra', 4, [
        // Antlers: sambar thick, chital elegant with three tines.
        Shape(
          Path()
            ..moveTo(78, 26)
            ..quadraticBezierTo(74, 12, 80, 5)
            ..moveTo(77, 18)
            ..quadraticBezierTo(70, 13, 68, 7)
            ..moveTo(82, 26)
            ..quadraticBezierTo(90, 14, 88, 6)
            ..moveTo(86, 17)
            ..quadraticBezierTo(94, 14, 95, 8),
          antlerC,
          strokeOnly: true,
          strokeWidth: chital ? 2.2 : 3.2,
        ),
      ]),
      Part('head', 5, [
        // neck + head
        Shape(
          smooth([
            p(62, 44),
            p(70, 30),
            p(78, 24),
            p(84, 28),
            p(82, 38),
            p(74, 52),
            p(66, 54),
          ]),
          fur,
        ),
        Shape(
          smooth([
            const Offset(76, 25),
            const Offset(86, 24),
            const Offset(95, 33),
            const Offset(95, 38),
            const Offset(88, 39),
            const Offset(80, 36),
          ]),
          fur,
        ),
        Shape(oval(94.5, 35, 2.1, 1.7), _ink, detail: true, outline: false),
        Shape(
          smooth([
            const Offset(74, 24),
            const Offset(70, 17),
            const Offset(76, 20),
          ]),
          fur,
        ),
        Shape(
          smooth([
            const Offset(80, 23),
            const Offset(84, 17),
            const Offset(85, 23),
          ]),
          fur,
        ),
        _eyeShape(85, 29, 1.5), _shine(85.4, 28.6),
        Shape(
          smooth([p(66, 54), p(74, 50), p(80, 38), p(72, 52)]),
          belly,
          detail: true,
          outline: false,
        ),
      ]),
    ];
  }

  static List<Part> _nilgai() {
    const fur = Color(0xFF7F8A98),
        belly = Color(0xFFE6E2D6),
        dark = Color(0xFF424B57);
    return [
      Part('tail', 0, [
        Shape(
          smooth([
            const Offset(20, 44),
            const Offset(12, 50),
            const Offset(10, 62),
            const Offset(15, 62),
            const Offset(17, 52),
            const Offset(22, 49),
          ]),
          fur,
        ),
        Shape(oval(12.5, 64, 2.8, 4.5), dark),
      ]),
      Part('backLegs', 1, [
        Shape(limb(29, 55, 90, 8.5, 5), darken(fur, .14)),
        Shape(limb(37, 55, 90, 9, 5.2), fur),
        Shape(rrect(35, 80, 39.4, 84, 2), _white, detail: true, outline: false),
        Shape(oval(29, 90, 3.2, 1.5), _ink, outline: false),
        Shape(oval(37, 90, 3.2, 1.5), _ink, outline: false),
      ]),
      Part('body', 2, [
        // sloped back: higher at the shoulder
        Shape(
          smooth([
            const Offset(19, 50),
            const Offset(27, 42),
            const Offset(44, 40),
            const Offset(60, 34),
            const Offset(70, 40),
            const Offset(70, 54),
            const Offset(62, 62),
            const Offset(46, 64),
            const Offset(30, 63),
            const Offset(21, 58),
          ]),
          fur,
        ),
        Shape(
          smooth([
            const Offset(27, 62),
            const Offset(46, 64),
            const Offset(62, 61),
            const Offset(50, 57),
            const Offset(36, 58),
          ]),
          belly,
          detail: true,
          outline: false,
        ),
      ]),
      Part('frontLegs', 3, [
        Shape(limb(60, 54, 90, 8.5, 4.6), darken(fur, .14)),
        Shape(limb(68, 54, 90, 9, 4.8), fur),
        Shape(rrect(66, 78, 70.4, 84, 2), _white, detail: true, outline: false),
        Shape(oval(60, 90, 3, 1.5), _ink, outline: false),
        Shape(oval(68, 90, 3, 1.5), _ink, outline: false),
      ]),
      Part('extra', 4, [
        Shape(
          Path()
            ..moveTo(80, 24)
            ..quadraticBezierTo(80, 14, 83, 10)
            ..moveTo(84, 25)
            ..quadraticBezierTo(87, 17, 91, 15),
          dark,
          strokeOnly: true,
          strokeWidth: 2.4,
        ),
      ]),
      Part('head', 5, [
        Shape(
          smooth([
            const Offset(60, 40),
            const Offset(68, 30),
            const Offset(76, 25),
            const Offset(83, 28),
            const Offset(81, 40),
            const Offset(72, 54),
            const Offset(64, 54),
          ]),
          fur,
        ),
        Shape(
          smooth([
            const Offset(76, 26),
            const Offset(87, 26),
            const Offset(96, 36),
            const Offset(96, 41),
            const Offset(88, 42),
            const Offset(79, 37),
          ]),
          fur,
        ),
        Shape(oval(95.3, 38.5, 2.1, 1.7), _ink, detail: true, outline: false),
        Shape(
          smooth([
            const Offset(71, 49),
            const Offset(78, 42),
            const Offset(80, 48),
            const Offset(74, 54),
          ]),
          _white,
          detail: true,
          outline: false,
        ),
        Shape(
          smooth([
            const Offset(75, 25),
            const Offset(70, 18),
            const Offset(78, 22),
          ]),
          fur,
        ),
        _eyeShape(86, 31.5, 1.5),
        _shine(86.4, 31),
      ]),
    ];
  }

  static List<Part> _hyena() {
    const fur = Color(0xFFA79B83), belly = Color(0xFFD7CDB4);
    Shape stripe(double x, double y1, double y2) => Shape(
      Path()
        ..moveTo(x, y1)
        ..quadraticBezierTo(x + 2.5, (y1 + y2) / 2, x - 0.5, y2),
      _ink,
      detail: true,
      strokeOnly: true,
      strokeWidth: 1.7,
    );
    return [
      Part('tail', 0, [
        Shape(
          smooth([
            const Offset(19, 48),
            const Offset(10, 52),
            const Offset(7, 62),
            const Offset(12, 66),
            const Offset(15, 58),
            const Offset(21, 53),
          ]),
          fur,
        ),
        Shape(oval(10.6, 63, 3.3, 4.6), _ink),
      ]),
      Part('backLegs', 1, [
        Shape(limb(29, 54, 90, 9.5, 6.5, lean: -1), darken(fur, .14)),
        Shape(limb(37, 54, 90, 10, 6.8, lean: -1), fur),
        Shape(oval(29, 90, 4.6, 2.2), fur),
        Shape(oval(37, 90, 4.6, 2.2), fur),
        stripe(36, 62, 76),
      ]),
      Part('body', 2, [
        Shape(
          smooth([
            const Offset(19, 54),
            const Offset(26, 46),
            const Offset(42, 42),
            const Offset(58, 33),
            const Offset(70, 40),
            const Offset(70, 54),
            const Offset(62, 63),
            const Offset(46, 65),
            const Offset(30, 64),
            const Offset(21, 60),
          ]),
          fur,
        ),
        Shape(
          smooth([
            const Offset(28, 63),
            const Offset(46, 65),
            const Offset(62, 62),
            const Offset(50, 58),
            const Offset(36, 59),
          ]),
          belly,
          detail: true,
          outline: false,
        ),
        stripe(30, 46, 60),
        stripe(38, 44, 60),
        stripe(46, 42, 60),
        stripe(54, 38, 58),
        stripe(62, 37, 56),
      ]),
      Part('frontLegs', 3, [
        Shape(limb(60, 54, 90, 10, 6.2), darken(fur, .14)),
        Shape(limb(68, 54, 90, 10.5, 6.5), fur),
        Shape(oval(60, 90, 4.4, 2.1), fur),
        Shape(oval(68, 90, 4.4, 2.1), fur),
        stripe(68, 62, 76),
      ]),
      Part('extra', 4, [
        // erect crest along the back
        Shape(
          poly([
            const Offset(40, 42),
            const Offset(44, 34),
            const Offset(48, 41),
            const Offset(52, 31),
            const Offset(56, 38),
            const Offset(60, 28),
            const Offset(64, 36),
            const Offset(68, 32),
            const Offset(70, 41),
          ]),
          _ink,
        ),
      ]),
      Part('head', 5, [
        Shape(
          smooth([
            const Offset(64, 40),
            const Offset(72, 32),
            const Offset(82, 30),
            const Offset(90, 38),
            const Offset(95, 46),
            const Offset(88, 52),
            const Offset(78, 52),
            const Offset(68, 50),
          ]),
          fur,
        ),
        Shape(oval(92.5, 44, 3.2, 2.4), _ink, detail: true, outline: false),
        Shape(
          poly([
            const Offset(71, 33),
            const Offset(70, 20),
            const Offset(79, 29),
          ]),
          fur,
        ),
        Shape(
          poly([
            const Offset(73, 31),
            const Offset(72.5, 24),
            const Offset(77, 29),
          ]),
          _ink,
          detail: true,
          outline: false,
        ),
        _eyeShape(84, 38, 1.5),
        _shine(84.4, 37.6),
        stripe(76, 34, 44),
      ]),
    ];
  }

  static List<Part> _jackal() {
    const fur = Color(0xFFD3A260),
        belly = Color(0xFFF0DDB5),
        dark = Color(0xFF6B4A2B);
    return [
      Part('tail', 0, [
        Shape(
          smooth([
            const Offset(21, 48),
            const Offset(10, 52),
            const Offset(6, 63),
            const Offset(11, 69),
            const Offset(16, 62),
            const Offset(22, 54),
          ]),
          fur,
        ),
        Shape(
          smooth([
            const Offset(6, 63),
            const Offset(11, 69),
            const Offset(14, 65),
            const Offset(10, 60),
          ]),
          dark,
        ),
      ]),
      Part('backLegs', 1, [
        Shape(limb(30, 54, 90, 8, 5), darken(fur, .14)),
        Shape(limb(38, 54, 90, 8.4, 5.2), fur),
        Shape(oval(30, 90, 4, 1.9), fur),
        Shape(oval(38, 90, 4, 1.9), fur),
      ]),
      Part('body', 2, [
        Shape(
          smooth([
            const Offset(20, 50),
            const Offset(28, 42),
            const Offset(46, 41),
            const Offset(62, 43),
            const Offset(69, 50),
            const Offset(65, 60),
            const Offset(48, 63),
            const Offset(30, 62),
            const Offset(21, 57),
          ]),
          fur,
        ),
        Shape(
          smooth([
            const Offset(28, 61),
            const Offset(48, 63),
            const Offset(64, 59),
            const Offset(52, 56),
            const Offset(38, 57),
          ]),
          belly,
          detail: true,
          outline: false,
        ),
        Shape(
          smooth([
            const Offset(24, 46),
            const Offset(46, 40),
            const Offset(66, 44),
            const Offset(46, 45),
          ]),
          dark,
          detail: true,
          outline: false,
        ),
      ]),
      Part('frontLegs', 3, [
        Shape(limb(60, 54, 90, 8.4, 5), darken(fur, .14)),
        Shape(limb(67, 54, 90, 8.8, 5.2), fur),
        Shape(oval(60, 90, 4, 1.9), fur),
        Shape(oval(67, 90, 4, 1.9), fur),
      ]),
      Part('head', 5, [
        Shape(
          smooth([
            const Offset(62, 46),
            const Offset(70, 36),
            const Offset(79, 33),
            const Offset(86, 38),
            const Offset(80, 50),
            const Offset(70, 54),
          ]),
          fur,
        ),
        Shape(
          smooth([
            const Offset(78, 36),
            const Offset(88, 38),
            const Offset(97, 46),
            const Offset(96, 50),
            const Offset(87, 50),
            const Offset(79, 46),
          ]),
          fur,
        ),
        Shape(oval(96, 47, 2.2, 1.8), _ink, detail: true, outline: false),
        Shape(
          poly([
            const Offset(72, 36),
            const Offset(69, 21),
            const Offset(80, 33),
          ]),
          fur,
        ),
        Shape(
          poly([
            const Offset(74, 34),
            const Offset(72, 26),
            const Offset(78, 33),
          ]),
          belly,
          detail: true,
          outline: false,
        ),
        _eyeShape(86, 41, 1.5),
        _shine(86.4, 40.6),
      ]),
    ];
  }

  // ---------------------------------------------------------------- others
  static List<Part> _peafowl() {
    const blue = Color(0xFF2E6F9E),
        teal = Color(0xFF1E8A78),
        green = Color(0xFF4F9A4A),
        gold = Color(0xFFD9A441);
    final fan = <Shape>[
      Shape(
        Path()
          ..moveTo(36, 62)
          ..arcTo(
            Rect.fromCircle(center: const Offset(36, 62), radius: 38),
            -150 * math.pi / 180,
            120 * math.pi / 180,
            false,
          )
          ..close(),
        const Color(0xFF3F8F5A),
      ),
    ];
    // Fan of the train: 11 plumes radiating from the tail base with eye-spots.
    for (var i = 0; i < 11; i++) {
      final ang = -150 + i * 12; // degrees from east, sweeping over the back
      final r = ang * math.pi / 180;
      const c = Offset(36, 62);
      final len = 40.0 + (i % 2) * 3;
      final tip = c + Offset(len * math.cos(r), len * math.sin(r));
      fan.add(
        Shape(
          Path()
            ..moveTo(c.dx, c.dy)
            ..lineTo(tip.dx, tip.dy),
          green,
          strokeOnly: true,
          strokeWidth: 2.3,
        ),
      );
      fan.add(Shape(oval(tip.dx, tip.dy, 3.4, 4.2), teal));
      fan.add(
        Shape(
          oval(tip.dx, tip.dy, 1.9, 2.4),
          blue,
          detail: true,
          outline: false,
        ),
      );
      fan.add(
        Shape(
          oval(tip.dx, tip.dy, 0.9, 1.1),
          gold,
          detail: true,
          outline: false,
        ),
      );
    }
    return [
      Part('tail', 0, fan),
      Part('backLegs', 1, [
        Shape(
          Path()
            ..moveTo(48, 66)
            ..lineTo(47, 88)
            ..moveTo(47, 88)
            ..lineTo(42, 91)
            ..moveTo(47, 88)
            ..lineTo(52, 91),
          const Color(0xFF8A6A48),
          strokeOnly: true,
          strokeWidth: 2.2,
        ),
      ]),
      Part('body', 2, [
        Shape(
          smooth([
            const Offset(34, 56),
            const Offset(44, 46),
            const Offset(60, 48),
            const Offset(66, 58),
            const Offset(58, 70),
            const Offset(44, 72),
            const Offset(35, 66),
          ]),
          green,
        ),
        Shape(
          smooth([
            const Offset(46, 52),
            const Offset(58, 52),
            const Offset(62, 58),
            const Offset(54, 64),
            const Offset(46, 60),
          ]),
          const Color(0xFF79B35B),
          detail: true,
          outline: false,
        ),
        Shape(
          smooth([
            const Offset(36, 58),
            const Offset(30, 66),
            const Offset(26, 80),
            const Offset(34, 72),
            const Offset(40, 66),
          ]),
          teal,
        ),
      ]),
      Part('frontLegs', 3, [
        Shape(
          Path()
            ..moveTo(55, 68)
            ..lineTo(55, 88)
            ..moveTo(55, 88)
            ..lineTo(50, 91)
            ..moveTo(55, 88)
            ..lineTo(60, 91),
          const Color(0xFF8A6A48),
          strokeOnly: true,
          strokeWidth: 2.2,
        ),
      ]),
      Part('extra', 4, [
        // crest
        Shape(
          Path()
            ..moveTo(70, 22)
            ..lineTo(68, 11)
            ..moveTo(72, 21)
            ..lineTo(72, 9)
            ..moveTo(74, 22)
            ..lineTo(77, 11),
          blue,
          strokeOnly: true,
          strokeWidth: 1.4,
        ),
        Shape(oval(68, 10.5, 1.6, 1.6), blue, outline: false),
        Shape(oval(72, 8.5, 1.6, 1.6), blue, outline: false),
        Shape(oval(77, 10.5, 1.6, 1.6), blue, outline: false),
      ]),
      Part('head', 5, [
        Shape(
          smooth([
            const Offset(58, 54),
            const Offset(62, 40),
            const Offset(68, 28),
            const Offset(74, 22),
            const Offset(80, 25),
            const Offset(78, 32),
            const Offset(72, 42),
            const Offset(68, 56),
          ]),
          blue,
        ),
        Shape(oval(75, 26, 5, 4.6), blue),
        Shape(
          poly([
            const Offset(78, 25),
            const Offset(88, 28),
            const Offset(79, 30),
          ]),
          const Color(0xFFD9A441),
        ),
        Shape(oval(75, 25, 1.3, 1.3), _eye, detail: true, outline: false),
        Shape(oval(75.6, 27.4, 3.6, 2.6), _white, detail: true, outline: false),
      ]),
    ];
  }

  static List<Part> _langur() {
    const fur = Color(0xFFCFC7A8),
        dark = Color(0xFF2E2620),
        belly = Color(0xFFE8E0C4);
    return [
      Part('tail', 0, [
        Shape(
          smooth([
            const Offset(36, 76),
            const Offset(24, 78),
            const Offset(14, 68),
            const Offset(14, 50),
            const Offset(22, 38),
            const Offset(26, 42),
            const Offset(20, 52),
            const Offset(20, 64),
            const Offset(28, 70),
            const Offset(38, 70),
          ]),
          fur,
        ),
        Shape(
          smooth([
            const Offset(22, 38),
            const Offset(26, 42),
            const Offset(30, 38),
            const Offset(26, 33),
          ]),
          dark,
        ),
      ]),
      Part('backLegs', 1, [
        Shape(
          smooth([
            const Offset(34, 72),
            const Offset(46, 70),
            const Offset(60, 78),
            const Offset(62, 88),
            const Offset(52, 90),
            const Offset(42, 84),
            const Offset(34, 82),
          ]),
          fur,
        ),
        Shape(oval(58, 90, 6.5, 2.6), dark, detail: false),
      ]),
      Part('body', 2, [
        Shape(
          smooth([
            const Offset(36, 56),
            const Offset(46, 36),
            const Offset(60, 34),
            const Offset(68, 46),
            const Offset(66, 66),
            const Offset(56, 78),
            const Offset(40, 78),
            const Offset(34, 68),
          ]),
          fur,
        ),
        Shape(
          smooth([
            const Offset(48, 50),
            const Offset(60, 50),
            const Offset(62, 66),
            const Offset(54, 74),
            const Offset(46, 68),
          ]),
          belly,
          detail: true,
          outline: false,
        ),
      ]),
      Part('frontLegs', 3, [
        Shape(
          smooth([
            const Offset(58, 48),
            const Offset(68, 54),
            const Offset(76, 68),
            const Offset(76, 82),
            const Offset(68, 82),
            const Offset(66, 70),
            const Offset(56, 60),
          ]),
          fur,
        ),
        Shape(oval(72, 84, 5.4, 3), dark),
      ]),
      Part('head', 5, [
        Shape(
          smooth([
            const Offset(46, 38),
            const Offset(46, 24),
            const Offset(56, 15),
            const Offset(68, 17),
            const Offset(73, 28),
            const Offset(68, 40),
            const Offset(56, 43),
          ]),
          fur,
        ),
        Shape(
          smooth([
            const Offset(53, 24),
            const Offset(64, 22),
            const Offset(69, 30),
            const Offset(64, 39),
            const Offset(55, 37),
          ]),
          dark,
        ),
        Shape(oval(70, 31, 4, 3), dark, detail: true),
        Shape(oval(61, 28, 1.5, 1.5), _white, detail: true, outline: false),
        Shape(oval(61, 28.3, 0.9, 0.9), _eye, detail: true, outline: false),
        Shape(
          smooth([
            const Offset(50, 17),
            const Offset(56, 10),
            const Offset(62, 15),
          ]),
          fur,
        ),
      ]),
    ];
  }

  static List<Part> _mugger() {
    const hide = Color(0xFF6D6A47),
        belly = Color(0xFFB9B27E),
        dark = Color(0xFF3F3D28);
    Shape scute(double x, double y) =>
        Shape(oval(x, y, 1.9, 1.3), dark, detail: true, outline: false);
    return [
      Part('tail', 0, [
        Shape(
          smooth([
            const Offset(30, 54),
            const Offset(16, 56),
            const Offset(5, 66),
            const Offset(2, 76),
            const Offset(8, 74),
            const Offset(16, 66),
            const Offset(28, 64),
          ]),
          hide,
        ),
        for (var i = 0; i < 5; i++) scute(26 - i * 5, 56 + i * 2.5),
      ]),
      Part('backLegs', 1, [
        Shape(
          smooth([
            const Offset(28, 66),
            const Offset(38, 66),
            const Offset(36, 78),
            const Offset(30, 84),
            const Offset(24, 82),
            const Offset(27, 74),
          ]),
          darken(hide, .12),
        ),
        Shape(oval(26, 84, 5, 2.2), darken(hide, .12)),
      ]),
      Part('body', 2, [
        Shape(
          smooth([
            const Offset(28, 56),
            const Offset(44, 49),
            const Offset(62, 51),
            const Offset(68, 58),
            const Offset(62, 68),
            const Offset(44, 71),
            const Offset(30, 66),
          ]),
          hide,
        ),
        Shape(
          smooth([
            const Offset(34, 67),
            const Offset(46, 70),
            const Offset(62, 67),
            const Offset(48, 64),
          ]),
          belly,
          detail: true,
          outline: false,
        ),
        for (var i = 0; i < 6; i++) ...[
          scute(34 + i * 5.4, 53 - (i == 0 ? 0 : 0.3)),
          scute(36 + i * 5.2, 58),
        ],
      ]),
      Part('frontLegs', 3, [
        Shape(
          smooth([
            const Offset(58, 66),
            const Offset(68, 66),
            const Offset(72, 76),
            const Offset(70, 84),
            const Offset(62, 84),
            const Offset(60, 76),
          ]),
          darken(hide, .12),
        ),
        Shape(oval(66, 85, 6.5, 2.4), darken(hide, .12)),
      ]),
      Part('head', 5, [
        Shape(
          smooth([
            const Offset(62, 52),
            const Offset(72, 46),
            const Offset(88, 47),
            const Offset(97, 52),
            const Offset(97, 58),
            const Offset(86, 61),
            const Offset(70, 64),
            const Offset(62, 62),
          ]),
          hide,
        ),
        Shape(
          smooth([
            const Offset(72, 62),
            const Offset(86, 61),
            const Offset(97, 58),
            const Offset(96, 62),
            const Offset(84, 66),
            const Offset(72, 66),
          ]),
          belly,
          detail: true,
          outline: false,
        ),
        Shape(oval(95.5, 51.5, 1.3, 1), _ink, detail: true, outline: false),
        Shape(oval(70, 47.5, 3.2, 2.4), hide),
        Shape(
          oval(70, 47, 1.4, 1.4),
          const Color(0xFFD9A441),
          detail: true,
          outline: false,
        ),
        Shape(oval(70.2, 47, 0.6, 1.1), _eye, detail: true, outline: false),
        for (var i = 0; i < 5; i++)
          Shape(
            poly([
              Offset(80 + i * 3.4, 61.2),
              Offset(81.2 + i * 3.4, 63.6),
              Offset(82.4 + i * 3.4, 61.2),
            ]),
            _white,
            detail: true,
            outline: false,
          ),
      ]),
    ];
  }
}
