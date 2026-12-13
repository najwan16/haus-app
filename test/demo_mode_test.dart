import 'package:flutter_test/flutter_test.dart';
import 'package:haus/models/haus_models.dart';
import 'package:haus/services/demo_data.dart';

void main() {
  test(
    'demo dataset is synthetic and contains meaningful current data',
    () async {
      final demo = DemoDataSource();
      final today = await demo.history(todayKey());

      expect(demo.profile['user_id'], 'demo-local-user');
      expect(demo.profile['name'], 'Raka Demo');
      expect(demo.plan['target_ml'], 1800);
      expect(today, hasLength(6));
      expect(today.where((event) => event.completed), hasLength(2));
      expect(demo.streak['current_streak'], 6);
      expect(
        today.every(
          (event) => event.evidencePath?.startsWith('demo://') ?? true,
        ),
        isTrue,
      );
    },
  );

  test(
    'demo intake updates only local state and reset restores the fixture',
    () async {
      final demo = DemoDataSource();
      final today = await demo.history(todayKey());
      final pending = today.firstWhere((event) => !event.completed);

      demo.record(event: pending, volumeMl: 425, consumedAt: DateTime.now());
      final updated = await demo.history(todayKey());
      final saved = updated.firstWhere((event) => event.id == pending.id);
      expect(saved.completed, isTrue);
      expect(saved.recordedMl, 425);
      expect(saved.evidencePath, startsWith('demo://'));

      demo.reset();
      final reset = await demo.history(todayKey());
      expect(reset.where((event) => event.completed), hasLength(2));
      expect(
        reset.any((event) => event.id == pending.id && event.completed),
        isFalse,
      );
    },
  );

  test('demo schedule changes do not use the Supabase repository', () async {
    final demo = DemoDataSource();
    demo.savePlan(
      mode: 'manual',
      targetMl: 1000,
      nextSlots: const [
        WaterSlot(id: 'local-1', time: '09:00', ml: 500),
        WaterSlot(id: 'local-2', time: '18:00', ml: 500),
      ],
    );

    expect(demo.plan['mode'], 'manual');
    expect(demo.plan['target_ml'], 1000);
    expect(demo.slots.map((slot) => slot.id), ['local-1', 'local-2']);
    final updated = await demo.history(todayKey());
    expect(updated, hasLength(2));
    expect(updated.every((event) => event.dailyTargetMl == 1000), isTrue);
  });
}
