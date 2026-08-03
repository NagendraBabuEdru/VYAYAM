import 'package:flutter_test/flutter_test.dart';
import 'package:vyayam/data/breath_techniques.dart';

void main() {
  group('Breath techniques', () {
    test('cycle and session length are derived from the phases', () {
      const box = BreathTechniques.box;
      expect(box.cycleSeconds, 16); // 4+4+4+4
      expect(box.cycles, 4); // ~64s target / 16
      expect(box.totalSeconds, 64);

      const coherent = BreathTechniques.coherent;
      expect(coherent.cycleSeconds, 10); // 5+5
      expect(coherent.cycles, 6);
      expect(coherent.totalSeconds, 60);
    });

    test('every technique has phases, a pattern, and runs ~1 minute', () {
      for (final t in BreathTechniques.all) {
        expect(t.phases, isNotEmpty);
        expect(t.pattern.trim(), isNotEmpty);
        expect(t.benefit.trim(), isNotEmpty);
        // Sessions land in a sensible 45s–100s window.
        expect(t.totalSeconds, inInclusiveRange(45, 100));
        // At least one inhale and one exhale.
        expect(t.phases.any((p) => p.kind == BreathPhaseKind.inhale), isTrue);
        expect(t.phases.any((p) => p.kind == BreathPhaseKind.exhale), isTrue);
      }
    });

    test('technique ids are unique', () {
      final ids = BreathTechniques.all.map((t) => t.id).toSet();
      expect(ids.length, BreathTechniques.all.length);
    });
  });
}
