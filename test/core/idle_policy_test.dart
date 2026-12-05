import 'package:flutter_test/flutter_test.dart';
import 'package:gir_puzzle/core/kiosk/idle_policy.dart';

void main() {
  const policy = IdlePolicy(
    timeout: Duration(seconds: 90),
    warningLead: Duration(seconds: 15),
  );

  test('active before the warning window', () {
    expect(policy.status(const Duration(seconds: 10)).phase, IdlePhase.active);
    expect(policy.status(const Duration(seconds: 74)).phase, IdlePhase.active);
  });

  test('warning shows a countdown for the last 15 seconds', () {
    final s = policy.status(const Duration(seconds: 75));
    expect(s.phase, IdlePhase.warning);
    expect(s.remainingSeconds, 15);
    expect(policy.status(const Duration(seconds: 89)).remainingSeconds, 1);
  });

  test('resets at the timeout', () {
    expect(policy.status(const Duration(seconds: 90)).phase, IdlePhase.reset);
    expect(policy.status(const Duration(minutes: 5)).phase, IdlePhase.reset);
  });

  test('a finger down (drag in progress) is never reset, however long', () {
    expect(
      policy.status(const Duration(minutes: 10), interacting: true).phase,
      IdlePhase.active,
    );
  });

  test('timeout and warning are configurable', () {
    const p = IdlePolicy(
      timeout: Duration(seconds: 30),
      warningLead: Duration(seconds: 5),
    );
    expect(p.status(const Duration(seconds: 24)).phase, IdlePhase.active);
    expect(p.status(const Duration(seconds: 25)).phase, IdlePhase.warning);
    expect(p.status(const Duration(seconds: 30)).phase, IdlePhase.reset);
  });
}
