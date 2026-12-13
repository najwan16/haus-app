class WaterSlot {
  final String? id;
  final String time;
  final int ml;
  const WaterSlot({this.id, required this.time, required this.ml});
  factory WaterSlot.fromMap(Map<String, dynamic> x) => WaterSlot(
    id: x['id']?.toString(),
    time: x['scheduled_time'].toString().substring(0, 5),
    ml: (x['volume_ml'] as num).toInt(),
  );
  Map<String, dynamic> toMap() => {'time': time, 'volume_ml': ml};
}

class WaterEvent {
  final String id, scheduleId, time, status;
  final int ml;
  final String? evidencePath, evidenceType;
  final String? day;
  final int? consumedMl;
  final DateTime? consumedAt;
  const WaterEvent({
    required this.id,
    required this.scheduleId,
    required this.time,
    required this.ml,
    required this.status,
    this.evidencePath,
    this.evidenceType,
    this.day,
    this.consumedMl,
    this.consumedAt,
  });
  factory WaterEvent.fromMap(Map<String, dynamic> x) => WaterEvent(
    id: x['id'].toString(),
    scheduleId: x['schedule_id'].toString(),
    day: x['day']?.toString(),
    time: x['scheduled_time'].toString().substring(0, 5),
    ml: (x['volume_ml'] as num).toInt(),
    status: x['status'].toString(),
    evidencePath: x['evidence_path']?.toString(),
    evidenceType: x['evidence_type']?.toString(),
    consumedMl: _firstRelatedInt(x['water_intakes'], 'volume_ml'),
    consumedAt: _firstRelatedDate(x['water_intakes'], 'consumed_at'),
  );
  bool get completed => status == 'completed';
  int get recordedMl => completed ? (consumedMl ?? ml) : ml;
  bool get completedLate {
    final actual = consumedAt?.toLocal();
    if (!completed || actual == null) return false;
    return actual.hour * 60 + actual.minute > eventMinute(this);
  }
}

int? _firstRelatedInt(Object? relation, String key) {
  final row = relation is List
      ? (relation.isEmpty ? null : relation.first)
      : relation;
  return row is Map && row[key] is num ? (row[key] as num).toInt() : null;
}

DateTime? _firstRelatedDate(Object? relation, String key) {
  final row = relation is List
      ? (relation.isEmpty ? null : relation.first)
      : relation;
  final value = row is Map ? row[key] : null;
  return value is String ? DateTime.tryParse(value) : null;
}

int eventMinute(WaterEvent event) {
  final parts = event.time.split(':');
  return int.parse(parts[0]) * 60 + int.parse(parts[1]);
}

/// Pending reminders remain actionable until the next scheduled reminder.
bool eventIsMissed(
  List<WaterEvent> dayEvents,
  WaterEvent event, {
  DateTime? now,
}) {
  if (event.completed) return false;
  final current = now ?? DateTime.now();
  final minuteNow = current.hour * 60 + current.minute;
  final minute = eventMinute(event);
  if (minuteNow < minute) return false;
  int? nextMinute;
  for (final candidate in dayEvents.map(eventMinute)) {
    if (candidate > minute && (nextMinute == null || candidate < nextMinute)) {
      nextMinute = candidate;
    }
  }
  return nextMinute != null && minuteNow >= nextMinute;
}

bool eventIsDue(List<WaterEvent> dayEvents, WaterEvent event, {DateTime? now}) {
  if (event.completed || eventIsMissed(dayEvents, event, now: now)) {
    return false;
  }
  final current = now ?? DateTime.now();
  return current.hour * 60 + current.minute >= eventMinute(event);
}

WaterSlot? nextScheduledSlot(
  List<WaterSlot> activeSlots,
  List<WaterEvent> dayEvents, {
  DateTime? now,
}) {
  final current = now ?? DateTime.now();
  var afterMinute = current.hour * 60 + current.minute;
  for (final event in dayEvents) {
    if (eventIsDue(dayEvents, event, now: current)) {
      afterMinute = eventMinute(event);
      break;
    }
  }

  final orderedSlots = List<WaterSlot>.of(activeSlots)
    ..sort((a, b) => _slotMinute(a).compareTo(_slotMinute(b)));
  for (final slot in orderedSlots) {
    if (_slotMinute(slot) > afterMinute) return slot;
  }
  return null;
}

int _slotMinute(WaterSlot slot) {
  final parts = slot.time.split(':');
  return int.parse(parts[0]) * 60 + int.parse(parts[1]);
}

class DaySummary {
  final List<WaterEvent> events;
  final int? dailyTarget;
  const DaySummary(this.events, {this.dailyTarget});
  int get targetMl => dailyTarget ?? events.fold(0, (v, e) => v + e.ml);
  int get consumedMl =>
      events.where((e) => e.completed).fold(0, (v, e) => v + e.recordedMl);
  int get completeCount => events.where((e) => e.completed).length;
  double get percent =>
      targetMl == 0 ? 0 : (consumedMl / targetMl).clamp(0.0, 1.0);
}

// Keep completed intake from replaced plans, but do not offer their pending slots.
List<WaterEvent> visibleDayEvents(
  List<WaterEvent> events,
  Set<String> activeIds,
) => events
    .where((e) => e.completed || activeIds.contains(e.scheduleId))
    .toList();

String todayKey([DateTime? d]) {
  final t = d ?? DateTime.now();
  return '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
}
