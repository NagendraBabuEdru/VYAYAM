/// What the circle should do during a phase.
enum BreathPhaseKind { inhale, hold, exhale }

class BreathPhase {
  final String label;
  final int seconds;
  final BreathPhaseKind kind;
  const BreathPhase(this.label, this.seconds, this.kind);
}

/// A guided breathing pattern. One [phases] list = one cycle, repeated to fill
/// roughly [targetSeconds]. Each has a distinct benefit so users can pick the
/// technique that fits the moment (focus, sleep, calm, energy).
class BreathTechnique {
  final String id;
  final String name;
  final String emoji;
  final String benefit; // one-line "why"
  final String pattern; // short human summary, e.g. "in 4 · hold 4 · out 4"
  final List<BreathPhase> phases;
  final int targetSeconds;

  const BreathTechnique({
    required this.id,
    required this.name,
    required this.emoji,
    required this.benefit,
    required this.pattern,
    required this.phases,
    this.targetSeconds = 60,
  });

  int get cycleSeconds => phases.fold(0, (sum, p) => sum + p.seconds);

  /// Whole cycles needed to reach ~[targetSeconds] (min 3).
  int get cycles => (targetSeconds / cycleSeconds).round().clamp(3, 12);

  int get totalSeconds => cycleSeconds * cycles;
}

class BreathTechniques {
  BreathTechniques._();

  static const box = BreathTechnique(
    id: 'box',
    name: 'Box breathing',
    emoji: '🧊',
    benefit: 'Focus & reset between meetings',
    pattern: 'in 4 · hold 4 · out 4 · hold 4',
    phases: [
      BreathPhase('Breathe in', 4, BreathPhaseKind.inhale),
      BreathPhase('Hold', 4, BreathPhaseKind.hold),
      BreathPhase('Breathe out', 4, BreathPhaseKind.exhale),
      BreathPhase('Hold', 4, BreathPhaseKind.hold),
    ],
    targetSeconds: 64,
  );

  static const relax478 = BreathTechnique(
    id: 'relax478',
    name: '4-7-8 relax',
    emoji: '🌙',
    benefit: 'Wind down and fall asleep easier',
    pattern: 'in 4 · hold 7 · out 8',
    phases: [
      BreathPhase('Breathe in', 4, BreathPhaseKind.inhale),
      BreathPhase('Hold', 7, BreathPhaseKind.hold),
      BreathPhase('Breathe out', 8, BreathPhaseKind.exhale),
    ],
    targetSeconds: 76,
  );

  static const coherent = BreathTechnique(
    id: 'coherent',
    name: 'Calm 5-5',
    emoji: '🌊',
    benefit: 'Balance the nerves, steady the heart',
    pattern: 'in 5 · out 5',
    phases: [
      BreathPhase('Breathe in', 5, BreathPhaseKind.inhale),
      BreathPhase('Breathe out', 5, BreathPhaseKind.exhale),
    ],
    targetSeconds: 60,
  );

  static const extendedExhale = BreathTechnique(
    id: 'ease',
    name: 'Ease anxiety',
    emoji: '🍃',
    benefit: 'Longer out-breath melts tension',
    pattern: 'in 4 · hold 2 · out 6',
    phases: [
      BreathPhase('Breathe in', 4, BreathPhaseKind.inhale),
      BreathPhase('Hold', 2, BreathPhaseKind.hold),
      BreathPhase('Breathe out', 6, BreathPhaseKind.exhale),
    ],
    targetSeconds: 60,
  );

  static const energize = BreathTechnique(
    id: 'energize',
    name: 'Energize',
    emoji: '⚡',
    benefit: 'A quick, brisk wake-up',
    pattern: 'in 4 · out 2',
    phases: [
      BreathPhase('Breathe in', 4, BreathPhaseKind.inhale),
      BreathPhase('Breathe out', 2, BreathPhaseKind.exhale),
    ],
    targetSeconds: 60,
  );

  static const all = [box, relax478, coherent, extendedExhale, energize];
}
