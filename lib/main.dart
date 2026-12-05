import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'core/kiosk/kiosk_platform.dart';
import 'core/reliability/reliability.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Reliability.instance.install();
  // Nothing here may keep the kiosk from starting.
  try {
    await KioskPlatform.enter().timeout(const Duration(seconds: 5));
  } catch (e) {
    Reliability.instance.log('full screen not set: $e');
  }
  final prefs = await SharedPreferences.getInstance();
  final repaired = await repairSettings(prefs);
  if (repaired.isNotEmpty) {
    Reliability.instance.log('damaged settings reset: ${repaired.join(', ')}');
  }
  Reliability.instance.startHeartbeat();
  runApp(
    ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
      child: const GirPuzzleApp(),
    ),
  );
}
