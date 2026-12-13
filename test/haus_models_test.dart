import 'package:flutter_test/flutter_test.dart';
import 'package:haus/models/haus_models.dart';

void main() {
  test('volume dan progres dihitung dari jadwal completed saja', () {
    const events = [
      WaterEvent(
        id: '1',
        scheduleId: 'a',
        time: '08:00',
        ml: 250,
        status: 'completed',
      ),
      WaterEvent(
        id: '2',
        scheduleId: 'b',
        time: '10:00',
        ml: 250,
        status: 'pending',
      ),
    ];
    final summary = DaySummary(events);
    expect(summary.targetMl, 500);
    expect(summary.consumedMl, 250);
    expect(summary.percent, 0.5);
    expect(summary.completeCount, 1);
  });
  test('jadwal kosong aman', () {
    expect(const DaySummary([]).percent, 0);
  });

  test('streak counts consecutive successful calendar days', () {
    final result = calculateStreak([
      '2026-01-01',
      '2026-01-02',
      '2026-01-03',
      '2026-01-06',
    ], today: DateTime(2026, 1, 3));
    expect(result.current, 3);
    expect(result.longest, 3);
  });

  test('streak anchors on yesterday when today is incomplete', () {
    final result = calculateStreak([
      '2026-02-27',
      '2026-02-28',
    ], today: DateTime(2026, 3, 1));
    expect(result.current, 2);
    expect(result.longest, 2);
  });

  test('streak handles leap-day calendar arithmetic', () {
    final result = calculateStreak([
      '2024-02-28',
      '2024-02-29',
      '2024-03-01',
    ], today: DateTime(2024, 3, 1));
    expect(result.current, 3);
    expect(result.longest, 3);
  });

  test('malformed required rows fail safely', () {
    expect(
      () => WaterEvent.fromMap({
        'id': 'event',
        'schedule_id': 'schedule',
        'scheduled_time': '08:00:00',
        'volume_ml': 'not-a-number',
        'status': 'pending',
      }),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => calculateStreak(['not-a-date']),
      throwsA(isA<FormatException>()),
    );
  });
}
