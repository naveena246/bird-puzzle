import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/wildlife.dart';

/// Loads wildlife content from the bundled JSON. Adding an animal means adding
/// an entry to assets/data/wildlife.json (plus art registered in AnimalArt).
class WildlifeRepository {
  const WildlifeRepository();
  Future<WildlifeData> load() async {
    final raw = await rootBundle.loadString('assets/data/wildlife.json');
    return WildlifeData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }
}
