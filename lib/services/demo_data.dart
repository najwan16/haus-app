import '../models/haus_models.dart';

/// Fully local synthetic data source used only by Explore Demo.
/// It has no Supabase, Storage, camera, or notification side effects.
class DemoDataSource {
  DemoDataSource() {
    reset();
  }

  late Map<String, dynamic> profile;
  late Map<String, dynamic> plan;
  late List<WaterSlot> slots;
  late Map<String, List<WaterEvent>> historyByDay;
  late Map<String, dynamic> streak;

  void reset() {
    final now = DateTime.now();
    final today = todayKey(now);
    profile = {
      'user_id': 'demo-local-user',
      'name': 'Raka Demo',
      'weight_kg': 64.0,
      'activity_hours': 2.0,
    };
    plan = {
      'id': 'demo-local-plan',
      'mode': 'recommended',
      'target_ml': 1800,
      'is_active': true,
    };
    slots = const [
      WaterSlot(id: 'demo-slot-1', time: '07:30', ml: 300),
      WaterSlot(id: 'demo-slot-2', time: '10:00', ml: 300),
      WaterSlot(id: 'demo-slot-3', time: '12:30', ml: 300),
      WaterSlot(id: 'demo-slot-4', time: '15:00', ml: 300),
      WaterSlot(id: 'demo-slot-5', time: '17:30', ml: 300),
      WaterSlot(id: 'demo-slot-6', time: '20:00', ml: 300),
    ];
    historyByDay = {today: _eventsForDay(today, completedCount: 2)};
    for (var offset = 1; offset <= 6; offset++) {
      final day = todayKey(now.subtract(Duration(days: offset)));
      historyByDay[day] = _eventsForDay(day, completedCount: 6);
    }
    _refreshStreak();
  }

  List<WaterEvent> _eventsForDay(String day, {required int completedCount}) {
    return slots.map((slot) {
      final index = slots.indexOf(slot);
      final completed = index < completedCount;
      return WaterEvent(
        id: 'demo-event-$day-${index + 1}',
        scheduleId: slot.id!,
        day: day,
        time: slot.time,
        ml: slot.ml,
        status: completed ? 'completed' : 'pending',
        dailyTargetMl: plan['target_ml'] as int,
        evidencePath: completed ? 'demo://evidence/${slot.id}' : null,
        evidenceType: completed ? 'photo' : null,
        consumedMl: completed ? slot.ml : null,
        consumedAt: completed ? DateTime.parse('$day ${slot.time}:00') : null,
      );
    }).toList();
  }

  Future<List<WaterEvent>> history(String day) async =>
      List<WaterEvent>.of(historyByDay[day] ?? const []);

  void saveProfile({
    required String name,
    required double weight,
    required double hours,
  }) {
    profile = {
      ...profile,
      'name': name.trim(),
      'weight_kg': weight,
      'activity_hours': hours,
    };
  }

  void savePlan({
    required String mode,
    required int targetMl,
    required List<WaterSlot> nextSlots,
  }) {
    plan = {...plan, 'mode': mode, 'target_ml': targetMl};
    slots = List<WaterSlot>.of(nextSlots);
    final day = todayKey();
    historyByDay[day] = _eventsForDay(day, completedCount: 0);
    _refreshStreak();
  }

  void record({
    required WaterEvent event,
    required int volumeMl,
    required DateTime consumedAt,
  }) {
    final day = event.day ?? todayKey();
    final dayEvents = List<WaterEvent>.of(historyByDay[day] ?? const []);
    final index = dayEvents.indexWhere((candidate) => candidate.id == event.id);
    if (index < 0 || dayEvents[index].completed) return;
    dayEvents[index] = WaterEvent(
      id: event.id,
      scheduleId: event.scheduleId,
      day: day,
      time: event.time,
      ml: event.ml,
      status: 'completed',
      dailyTargetMl: event.dailyTargetMl ?? (plan['target_ml'] as int),
      evidencePath: 'demo://evidence/${event.id}',
      evidenceType: 'photo',
      consumedMl: volumeMl,
      consumedAt: consumedAt,
    );
    historyByDay[day] = dayEvents;
    if (day == todayKey()) {
      _refreshStreak();
    }
  }

  void _refreshStreak() {
    final target = plan['target_ml'] as int;
    final successfulDays = historyByDay.entries
        .where(
          (entry) =>
              DaySummary(entry.value, dailyTarget: target).consumedMl >= target,
        )
        .map((entry) => entry.key);
    final result = calculateStreak(successfulDays);
    final todayEvents = historyByDay[todayKey()] ?? const <WaterEvent>[];
    streak = {
      'current_streak': result.current,
      'longest_streak': result.longest,
      'today_ml': DaySummary(todayEvents).consumedMl,
      'today_target_ml': target,
    };
  }
}
