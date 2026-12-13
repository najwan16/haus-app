import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:haus/models/haus_models.dart';
import 'package:haus/services/haus_repository.dart';

void main() {
  test('repository reads scheduled_time from actual table contract', () async {
    final client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient((request) async {
        expect(request.url.path, '/rest/v1/reminder_schedules');
        expect(request.url.queryParameters['plan_id'], 'eq.plan-a');
        expect(request.url.queryParameters['enabled'], 'eq.true');
        return http.Response(
          jsonEncode([
            {'id': 'slot-a', 'scheduled_time': '08:30:00', 'volume_ml': 250},
          ]),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final slots = await HausRepository(client).slots('plan-a');
    expect(slots.single.time, '08:30');
    expect(slots.single.id, 'slot-a');
    // The RPC contract uses "time", while table reads use "scheduled_time".
    expect(slots.single.toMap(), {'time': '08:30', 'volume_ml': 250});
    await client.dispose();
  });
  test('completed intake survives plan replacement; old pending does not', () {
    const completed = WaterEvent(
      id: '1',
      scheduleId: 'old',
      time: '08:00',
      ml: 250,
      status: 'completed',
    );
    const obsolete = WaterEvent(
      id: '2',
      scheduleId: 'old-pending',
      time: '09:00',
      ml: 250,
      status: 'pending',
    );
    const current = WaterEvent(
      id: '3',
      scheduleId: 'new',
      time: '10:00',
      ml: 500,
      status: 'pending',
    );
    final visible = visibleDayEvents([completed, obsolete, current], {'new'});
    expect(visible.map((e) => e.id), ['1', '3']);
    final summary = DaySummary(visible, dailyTarget: 2000);
    expect(summary.consumedMl, 250);
    expect(summary.targetMl, 2000);
    expect(summary.percent, 0.125);
  });
  test('progress caps at 100 percent without discarding consumed volume', () {
    const summary = DaySummary([
      WaterEvent(
        id: '1',
        scheduleId: 'old',
        time: '08:00',
        ml: 1000,
        status: 'completed',
      ),
      WaterEvent(
        id: '2',
        scheduleId: 'new',
        time: '10:00',
        ml: 1000,
        status: 'completed',
      ),
    ], dailyTarget: 1000);
    expect(summary.consumedMl, 2000);
    expect(summary.percent, 1);
  });
  test('database event preserves its calendar day and evidence metadata', () {
    final event = WaterEvent.fromMap({
      'id': 'e',
      'schedule_id': 's',
      'day': '2026-11-13',
      'scheduled_time': '09:15:00',
      'volume_ml': 200,
      'status': 'completed',
      'evidence_path': 'user/e/file.jpg',
      'evidence_type': 'photo',
    });
    expect(event.day, '2026-11-13');
    expect(event.time, '09:15');
    expect(event.evidenceType, 'photo');
    expect(event.completed, isTrue);
  });
  test('dashboard uses the daily target snapshot from the reminder', () {
    final event = WaterEvent.fromMap({
      'id': 'snapshot-event',
      'schedule_id': 'slot',
      'day': '2026-11-14',
      'scheduled_time': '09:00:00',
      'volume_ml': 500,
      'daily_target_ml': 1500,
      'status': 'completed',
      'evidence_path': 'user/evidence.jpg',
      'evidence_type': 'photo',
      'water_intakes': [
        {'volume_ml': 500, 'consumed_at': '2026-11-14T03:15:00.000Z'},
      ],
    });

    expect(event.dailyTargetMl, 1500);
    expect(DaySummary([event]).targetMl, 500);
    expect(
      DaySummary([event], dailyTarget: event.dailyTargetMl).targetMl,
      1500,
    );
  });
  test('actual intake volume and time override the schedule suggestion', () {
    final event = WaterEvent.fromMap({
      'id': 'late-intake',
      'schedule_id': 'slot',
      'day': '2026-11-14',
      'scheduled_time': '09:00:00',
      'volume_ml': 400,
      'status': 'completed',
      'evidence_path': 'user/evidence.jpg',
      'evidence_type': 'photo',
      'water_intakes': [
        {'volume_ml': 275, 'consumed_at': '2026-11-14T03:15:00.000Z'},
      ],
    });

    expect(event.ml, 400, reason: 'scheduled amount remains available');
    expect(event.recordedMl, 275);
    expect(event.consumedAt?.toUtc(), DateTime.utc(2026, 11, 14, 3, 15));
    expect(event.completedLate, isTrue);
    expect(DaySummary([event]).consumedMl, 275);
  });
  test(
    'date keys use local calendar values including year and leap boundaries',
    () {
      expect(todayKey(DateTime(2026, 1, 1)), '2026-01-01');
      expect(todayKey(DateTime(2024, 2, 29, 23, 59)), '2024-02-29');
    },
  );
  test('an explicit target is retained with no intake', () {
    const summary = DaySummary([], dailyTarget: 2000);
    expect(summary.targetMl, 2000);
    expect(summary.percent, 0);
  });
  test('a pending slot expires when the next slot begins', () {
    const morning = WaterEvent(
      id: 'morning',
      scheduleId: 'morning-slot',
      time: '09:00',
      ml: 250,
      status: 'pending',
    );
    const evening = WaterEvent(
      id: 'evening',
      scheduleId: 'evening-slot',
      time: '21:00',
      ml: 250,
      status: 'pending',
    );
    const events = [morning, evening];
    expect(eventIsDue(events, morning, now: DateTime(2026, 11, 14, 9)), isTrue);
    expect(
      eventIsMissed(events, morning, now: DateTime(2026, 11, 14, 20, 59)),
      isFalse,
    );
    expect(
      eventIsMissed(events, morning, now: DateTime(2026, 11, 14, 21)),
      isTrue,
    );
    expect(
      eventIsDue(events, morning, now: DateTime(2026, 11, 14, 21)),
      isFalse,
    );
    expect(
      eventIsDue(events, evening, now: DateTime(2026, 11, 14, 21)),
      isTrue,
    );
  });
  test('next slot follows immediately after the active schedule', () {
    const morningSlot = WaterSlot(id: 'morning-slot', time: '09:00', ml: 250);
    const middaySlot = WaterSlot(id: 'midday-slot', time: '11:00', ml: 250);
    const eveningSlot = WaterSlot(id: 'evening-slot', time: '21:00', ml: 250);
    const morningEvent = WaterEvent(
      id: 'morning-event',
      scheduleId: 'morning-slot',
      day: '2026-11-14',
      time: '09:00',
      ml: 250,
      status: 'pending',
    );
    const eveningEvent = WaterEvent(
      id: 'evening-event',
      scheduleId: 'evening-slot',
      day: '2026-11-14',
      time: '21:00',
      ml: 250,
      status: 'pending',
    );
    const middayEvent = WaterEvent(
      id: 'midday-event',
      scheduleId: 'midday-slot',
      day: '2026-11-14',
      time: '11:00',
      ml: 250,
      status: 'pending',
    );
    const slots = [morningSlot, middaySlot, eveningSlot];
    const events = [morningEvent, middayEvent, eveningEvent];
    expect(
      nextScheduledSlot(slots, events, now: DateTime(2026, 11, 14, 8))?.time,
      '09:00',
    );
    expect(
      nextScheduledSlot(slots, events, now: DateTime(2026, 11, 14, 9))?.time,
      '11:00',
    );
    expect(
      nextScheduledSlot(slots, events, now: DateTime(2026, 11, 14, 15))?.time,
      '21:00',
    );
    expect(
      nextScheduledSlot(slots, events, now: DateTime(2026, 11, 14, 21)),
      isNull,
    );
  });
}
