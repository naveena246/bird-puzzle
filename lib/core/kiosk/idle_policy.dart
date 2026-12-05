enum IdlePhase { active, warning, reset }

class IdleStatus {
  const IdleStatus(this.phase, this.remainingSeconds);
  final IdlePhase phase;

  /// Seconds left before the automatic reset (only meaningful in [IdlePhase.warning]).
  final int remainingSeconds;
}

/// Pure kiosk inactivity policy (no timers, fully unit-testable).
///
/// The visitor sees a countdown banner for the last [warningLead] before the
/// kiosk returns to the welcome screen. While the visitor is physically
/// interacting (a finger is down, e.g. dragging a piece) the status is always
/// [IdlePhase.active], so an in-progress interaction is never reset.
class IdlePolicy {
  const IdlePolicy({
    this.timeout = const Duration(seconds: 90),
    this.warningLead = const Duration(seconds: 15),
  });
  final Duration timeout;
  final Duration warningLead;

  IdleStatus status(Duration idleFor, {bool interacting = false}) {
    if (interacting) return const IdleStatus(IdlePhase.active, 0);
    if (idleFor >= timeout) return const IdleStatus(IdlePhase.reset, 0);
    if (idleFor >= timeout - warningLead) {
      final remaining = timeout - idleFor;
      return IdleStatus(
        IdlePhase.warning,
        (remaining.inMilliseconds / 1000).ceil(),
      );
    }
    return const IdleStatus(IdlePhase.active, 0);
  }
}
