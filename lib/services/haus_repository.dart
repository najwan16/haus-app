import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/app_constants.dart';
import '../models/haus_models.dart';

class HausRepository {
  final SupabaseClient db;
  HausRepository(this.db);
  String get userId {
    final id = db.auth.currentUser?.id;
    if (id == null) throw StateError('An authenticated user is required.');
    return id;
  }

  Future<Map<String, dynamic>?> profile() async {
    final result = await db
        .from('profiles')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    return result;
  }

  Future<void> saveProfile({
    required String name,
    required double weight,
    required double hours,
  }) async {
    await db.from('profiles').upsert({
      'user_id': userId,
      'name': name.trim(),
      'weight_kg': weight,
      'activity_hours': hours,
    }, onConflict: 'user_id');
  }

  Future<Map<String, dynamic>?> currentPlan() async {
    return await db
        .from('hydration_plans')
        .select()
        .eq('user_id', userId)
        .eq('is_active', true)
        .maybeSingle();
  }

  Future<List<WaterSlot>> slots(String planId) async {
    final data = await db
        .from('reminder_schedules')
        .select()
        .eq('plan_id', planId)
        .eq('enabled', true)
        .order('scheduled_time');
    return (data as List)
        .map((x) => WaterSlot.fromMap(Map<String, dynamic>.from(x)))
        .toList();
  }

  Future<void> savePlan({
    required String mode,
    required int targetMl,
    required List<WaterSlot> slots,
  }) async {
    await db.rpc(
      'save_hydration_plan',
      params: {
        'p_mode': mode,
        'p_target_ml': targetMl,
        'p_slots': slots.map((e) => e.toMap()).toList(),
      },
    );
  }

  Future<List<WaterEvent>> loadDay() async {
    final day = todayKey();
    await db.rpc('ensure_daily_reminders', params: {'p_day': day});
    final active = await currentPlan();
    if (active == null) return [];
    final currentSlots = await slots(active['id'].toString());
    final ids = currentSlots.map((s) => s.id).whereType<String>().toSet();
    return visibleDayEvents(await history(day), ids);
  }

  Future<List<WaterEvent>> history(String day) async {
    final data = await db
        .from('daily_reminders')
        .select('*, water_intakes(volume_ml, consumed_at)')
        .eq('user_id', userId)
        .eq('day', day)
        .order('scheduled_time');
    return (data as List)
        .map((x) => WaterEvent.fromMap(Map<String, dynamic>.from(x)))
        .toList();
  }

  Future<Map<String, dynamic>> hydrationStreak() async {
    final result = await db.rpc('get_hydration_streak');
    if (result is List && result.isNotEmpty) {
      return Map<String, dynamic>.from(result.first as Map);
    }
    if (result is Map) return Map<String, dynamic>.from(result);
    return const {};
  }

  Future<WaterEvent?> event(String id) async {
    final data = await db
        .from('daily_reminders')
        .select('*, water_intakes(volume_ml, consumed_at)')
        .eq('user_id', userId)
        .eq('id', id)
        .maybeSingle();
    return data == null ? null : WaterEvent.fromMap(data);
  }

  Stream<List<Map<String, dynamic>>> dayUpdates() => db
      .from('daily_reminders')
      .stream(primaryKey: ['id'])
      .eq('user_id', userId);
  Future<void> completeEvent({
    required WaterEvent event,
    required String path,
    required String mediaType,
    required int actualVolumeMl,
    required DateTime consumedAt,
  }) async {
    await db.rpc(
      'complete_water_intake',
      params: {
        'p_daily_id': event.id,
        'p_path': path,
        'p_media_type': mediaType,
        'p_actual_volume_ml': actualVolumeMl,
        'p_consumed_at': consumedAt.toUtc().toIso8601String(),
      },
    );
  }

  Future<String> signedEvidenceUrl(String path) => db.storage
      .from(HausStorage.evidenceBucket)
      .createSignedUrl(path, HausLimits.signedEvidenceUrlSeconds);
}
