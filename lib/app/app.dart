import '../features/coming_soon/coming_soon_screen.dart';

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoLocalizations, DefaultCupertinoLocalizations;
import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/kiosk_constants.dart';
import '../core/reliability/healing.dart';
import '../core/reliability/reliability.dart';
import '../core/kiosk/idle_watcher.dart';
import '../core/perf/perf.dart';
import '../core/theme/app_theme.dart';
import '../features/hub/hub_screen.dart';
import '../features/welcome/welcome_screen.dart';
import '../games/registry.dart';
import '../l10n/gen/app_localizations.dart';
import '../shared/controllers/game_session.dart';
import '../shared/widgets/game_shell.dart';
import '../shared/widgets/kiosk_frame.dart';
import '../shared/widgets/brand_footer.dart';
import 'providers.dart';

final _routerKey = GlobalKey<NavigatorState>();

GoRouter buildRouter() => GoRouter(
  navigatorKey: _routerKey,
  routes: [
    GoRoute(
      path: '/',
      pageBuilder: (c, s) => _fade(
        s,
        // Android's back button must never close the kiosk app.
        PopScope(
          canPop: false,
          child: Consumer(
            builder: (c, ref, _) => KeyedSubtree(
              key: ValueKey(ref.watch(healProvider)),
              child: WelcomeScreen(onStart: () => c.go('/hub')),
            ),
          ),
        ),
      ),
    ),
    GoRoute(
      path: '/hub',
      pageBuilder: (c, s) => _fade(
        s,
        // Back from the chooser goes to the start screen, not out of the app.
        PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              ProviderScope.containerOf(c).read(hubMemoryProvider).reset();
              c.go('/');
            }
          },
          child: Consumer(
            builder: (_, ref, _) => KeyedSubtree(
              key: ValueKey(ref.watch(healProvider)),
              child: HubScreen(
                onPlay: (id) => c.go('/play/$id'),
                onHome: () => c.go('/'),
              ),
            ),
          ),
        ),
      ),
    ),
    GoRoute(
      path: '/play/:id',
      pageBuilder: (c, s) {
        final def = gameById(int.parse(s.pathParameters['id']!));
        return _fade(
          s,
          Consumer(
            builder: (c2, ref, _) {
              final w = ref.watch(wildlifeProvider);
              final heal = ref.watch(healProvider);
              if (ref.read(breakerProvider).isOpen('game ${def.id}')) {
                return RestingNotice(onBack: () => c.go('/hub'));
              }
              return w.when(
                data: (data) => def.needsArt
                    ? ComingSoonScreen(def: def, onBack: () => c.go('/hub'))
                    // A new key rebuilds a failed game from scratch.
                    : KeyedSubtree(
                        key: ValueKey(heal),
                        child: FaultPoint(
                          // Each visit gets its own clock and score, even
                          // while the previous game is still fading out.
                          child: ProviderScope(
                            overrides: [
                              gameSessionProvider.overrideWith(GameSession.new),
                            ],
                            child: GameShell(
                              def: def,
                              wildlife: data,
                              onHome: () => c.go('/hub'),
                              onExit: () => c.go('/hub'),
                            ),
                          ),
                        ),
                      ),
                loading: () => const SizedBox.shrink(),
                // The bundled content failed to load: show nothing alarming
                // and let recovery try again.
                error: (e, _) {
                  Reliability.instance.reportBroken();
                  return const BrokenPlaceholder();
                },
              );
            },
          ),
        );
      },
    ),
  ],
);

CustomTransitionPage<void> _fade(GoRouterState s, Widget child) =>
    CustomTransitionPage<void>(
      key: s.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 380),
      transitionsBuilder: (c, a, _, w) => FadeTransition(
        opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
        // No touches while a screen is still fading in, so a double tap on
        // "Done" cannot also press whatever appears underneath it.
        child: AbsorbPointer(
          absorbing: a.status == AnimationStatus.forward,
          child: w,
        ),
      ),
    );

class GirPuzzleApp extends ConsumerStatefulWidget {
  const GirPuzzleApp({super.key});
  @override
  ConsumerState<GirPuzzleApp> createState() => _GirPuzzleAppState();
}

class _GirPuzzleAppState extends ConsumerState<GirPuzzleApp> {
  late final GoRouter router = buildRouter();

  @override
  void initState() {
    super.initState();
    // Music starts with the start screen, not only after the first tap.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(audioProvider).startAmbient();
    });
    Reliability.instance.onBrokenScreen = _heal;
  }

  @override
  void dispose() {
    Reliability.instance.onBrokenScreen = null;
    super.dispose();
  }

  String get _path => router.routeInformationProvider.value.uri.path;

  /// Part of the screen failed. Rebuild it; if the same game keeps failing,
  /// go back to the games and rest it; elsewhere fall back to the start.
  void _heal() {
    if (!mounted) return;
    final path = _path;
    final inGame = path.startsWith('/play/');
    final what = inGame ? 'game ${path.split('/').last}' : 'screen $path';
    final tripped = ref.read(breakerProvider).fail(what);
    Reliability.instance.log(
      tripped ? '$what keeps failing: resting it' : 'rebuilding $what',
    );
    if (tripped) {
      Reliability.instance.brokenGame.value = false;
      ref.read(hubMemoryProvider).reset();
      router.go(inGame ? '/hub' : '/');
      return;
    }
    ref.invalidate(wildlifeProvider);
    ref.read(healProvider.notifier).rebuild();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      locale: locale,
      theme: buildGirTheme(),
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        _CupertinoFallback(),
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => PerfMonitor(
        child: KioskFrame(
          child: BrandFooter(
            child: KioskIdleWatcher(
              // Welcome screen: no timer. Chooser: the configured timeout.
              // Inside a game: a shorter one.
              secondsFor: (configured) {
                final path = router.routeInformationProvider.value.uri.path;
                // The start screen only times out a popup left open on it.
                if (path == '/') {
                  final open = _routerKey.currentState?.canPop() ?? false;
                  return open ? configured : 0;
                }
                if (path.startsWith('/play')) {
                  return KioskDefaults.gameIdleTimeout.inSeconds;
                }
                return configured;
              },
              onReset: () {
                _routerKey.currentState?.popUntil((route) => route.isFirst);
                ref.read(hubMemoryProvider).reset();
                router.go('/');
              },
              child: Material(
                type: MaterialType.transparency,
                child: Maintenance(
                  isResting: () => _path == '/',
                  onMemoryPressure: () {
                    final lite = ref.read(liteModeProvider.notifier);
                    if (!lite.manual) lite.setAuto(true);
                  },
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Flutter ships no Cupertino strings for Gujarati and this app uses no
/// Cupertino widgets; the English defaults keep the framework satisfied.
class _CupertinoFallback extends LocalizationsDelegate<CupertinoLocalizations> {
  const _CupertinoFallback();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      SynchronousFuture(const DefaultCupertinoLocalizations());
  @override
  bool shouldReload(_CupertinoFallback old) => false;
}
