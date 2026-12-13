class WaterSlot {
  final String? id;
  final String time;
  final int ml;
  const WaterSlot({this.id, required this.time, required this.ml});
  factory WaterSlot.fromMap(Map<String, dynamic> x) => WaterSlot(
    id: x['id']?.toString(),
    time: _requiredTime(x['scheduled_time']),
    ml: _requiredInt(x['volume_ml'], 'volume_ml'),
  );
  Map<String, dynamic> toMap() => {'time': time, 'volume_ml': ml};
}

class WaterEvent {
  final String id, scheduleId, time, status;
  final int ml;
  final String? evidencePath, evidenceType;
  final String? day;
  final int? dailyTargetMl;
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
    this.dailyTargetMl,
    this.consumedMl,
    this.consumedAt,
  });
  factory WaterEvent.fromMap(Map<String, dynamic> x) => WaterEvent(
    id: _requiredString(x['id'], 'id'),
    scheduleId: _requiredString(x['schedule_id'], 'schedule_id'),
    day: x['day']?.toString(),
    time: _requiredTime(x['scheduled_time']),
    ml: _requiredInt(x['volume_ml'], 'volume_ml'),
    status: _requiredString(x['status'], 'status'),
    evidencePath: x['evidence_path']?.toString(),
    evidenceType: x['evidence_type']?.toString(),
    dailyTargetMl: x['daily_target_ml'] is num
        ? (x['daily_target_ml'] as num).toInt()
        : null,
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

String _requiredString(Object? value, String field) {
  final text = value?.toString();
  if (text == null || text.isEmpty || text == 'null') {
    throw FormatException('Missing required field: $field');
  }
  return text;
}

int _requiredInt(Object? value, String field) {
  if (value is num) return value.toInt();
  throw FormatException('Invalid numeric field: $field');
}

String _requiredTime(Object? value) {
  final text = _requiredString(value, 'scheduled_time');
  if (text.length < 5) throw const FormatException('Invalid scheduled_time');
  return text.substring(0, 5);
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

class StreakResult {
  final int current;
  final int longest;
  const StreakResult({required this.current, required this.longest});
}

/// Calculates the calendar-day rule used by the local demo.
/// The live Supabase RPC remains authoritative for authenticated data.
StreakResult calculateStreak(
  Iterable<String> successfulDays, {
  DateTime? today,
}) {
  final normalized = successfulDays.map(_dateOnly).toSet();
  if (normalized.isEmpty) return const StreakResult(current: 0, longest: 0);

  final ordered = normalized.toList()..sort();
  var longest = 1;
  var run = 1;
  for (var index = 1; index < ordered.length; index++) {
    if (ordered[index].difference(ordered[index - 1]).inDays == 1) {
      run++;
      if (run > longest) longest = run;
    } else {
      run = 1;
    }
  }

  final anchor = _calendarDay(today ?? DateTime.now());
  var cursor = anchor;
  if (!normalized.contains(cursor)) {
    cursor = cursor.subtract(const Duration(days: 1));
  }
  var current = 0;
  while (normalized.contains(cursor)) {
    current++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return StreakResult(current: current, longest: longest);
}

DateTime _dateOnly(String value) {
  final parsed = DateTime.tryParse(value);
  if (parsed == null) throw FormatException('Invalid calendar day: $value');
  return _calendarDay(parsed);
}

DateTime _calendarDay(DateTime value) =>
    DateTime(value.year, value.month, value.day);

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
