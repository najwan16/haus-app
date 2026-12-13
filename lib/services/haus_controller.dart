import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_constants.dart';
import '../models/haus_models.dart';
import 'haus_repository.dart';
import 'notification_service.dart';
import 'demo_data.dart';

enum HausStage { loading, failure, auth, profile, plan, home }

class HausController extends ChangeNotifier {
  final SupabaseClient db;
  final bool notificationsEnabled;
  late final HausRepository repo = HausRepository(db);
  HausController(this.db, {this.notificationsEnabled = true}) {
    _authSubscription = db.auth.onAuthStateChange.listen((event) {
      if (event.event == AuthChangeEvent.signedIn ||
          event.event == AuthChangeEvent.signedOut) {
        refreshStage();
      }
    });
    if (notificationsEnabled) {
      _tapSubscription = HausNotifications.instance.taps.stream.listen((
        payload,
      ) {
        acceptNotification(payload);
      });
      HausNotifications.instance
          .launchPayload()
          .then((payload) {
            if (payload != null) acceptNotification(payload);
          })
          .catchError((_) {});
    }
    refreshStage();
  }
  bool _demoMode = false;
  DemoDataSource? _demoData;
  bool get demoMode => _demoMode;
  DemoDataSource? get demoData => _demoData;
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription? _dailySubscription;
  StreamSubscription<String>? _tapSubscription;
  bool _disposed = false;
  int _homeSerial = 0;
  String? _subscribedUser;
  HausStage stage = HausStage.loading;
  Map<String, dynamic>? userProfile;
  Map<String, dynamic>? plan;
  List<WaterSlot> slots = [];
  List<WaterEvent> events = [];
  Map<String, dynamic>? streak;
  String? pendingScheduleId;
  String? error;
  bool busy = false;
  int _serial = 0;
  DaySummary get summary {
    final snapshotTarget = events
        .map((event) => event.dailyTargetMl)
        .whereType<int>()
        .firstOrNull;
    return DaySummary(
      events,
      dailyTarget: snapshotTarget ?? (plan?['target_ml'] as num?)?.toInt(),
    );
  }

  String get firstName =>
      (userProfile?['name'] ?? 'Teman').toString().split(' ').first;
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  WaterEvent? get pendingEvent {
    final id = pendingScheduleId;
    if (id == null) return null;
    for (final e in events) {
      if (e.scheduleId == id && e.day == todayKey() && !e.completed) {
        return e;
      }
    }
    return null;
  }

  void acceptNotification(String payload) {
    final parts = payload.split('|');
    if (parts.length != 2 || parts.first != todayKey()) {
      error = 'Pengingat ini sudah lewat. Lihat jadwal hari ini atau riwayat.';
      pendingScheduleId = null;
    } else {
      pendingScheduleId = parts.last;
    }
    notifyListeners();
  }

  void clearPending() {
    pendingScheduleId = null;
    notifyListeners();
  }

  Future<void> refreshStage() async {
    if (_demoMode) {
      stage = HausStage.home;
      notifyListeners();
      return;
    }
    final token = ++_serial;
    if (db.auth.currentUser == null) {
      _homeSerial++;
      await _dailySubscription?.cancel();
      _dailySubscription = null;
      _subscribedUser = null;
      plan = null;
      userProfile = null;
      events = [];
      slots = [];
      pendingScheduleId = null;
      stage = HausStage.auth;
      notifyListeners();
      return;
    }
    error = null;
    stage = HausStage.loading;
    notifyListeners();
    try {
      final profileData = await repo.profile();
      if (token != _serial) return;
      userProfile = profileData;
      if (profileData == null) {
        stage = HausStage.profile;
        notifyListeners();
        return;
      }
      final current = await repo.currentPlan();
      if (token != _serial) return;
      plan = current;
      if (plan == null) {
        stage = HausStage.plan;
        notifyListeners();
        return;
      }
      await loadHome(propagate: true);
      if (token != _serial) return;
      stage = HausStage.home;
      notifyListeners();
    } catch (e) {
      if (token != _serial) return;
      error = friendlyError(e);
      stage = HausStage.failure;
      notifyListeners();
    }
  }

  Future<void> loadHome({
    bool reschedule = true,
    bool propagate = false,
  }) async {
    if (_demoMode) {
      final data = _demoData!;
      plan = data.plan;
      slots = List<WaterSlot>.of(data.slots);
      events = await data.history(todayKey());
      streak = data.streak;
      stage = HausStage.home;
      notifyListeners();
      return;
    }
    final uid = db.auth.currentUser?.id;
    if (uid == null || _disposed) return;
    final token = ++_homeSerial;
    try {
      final current = await repo.currentPlan();
      if (current == null) return;
      final newSlots = await repo.slots(current['id'].toString());
      final newEvents = await repo.loadDay();
      if (_disposed || token != _homeSerial || db.auth.currentUser?.id != uid) {
        return;
      }
      plan = current;
      slots = newSlots;
      events = newEvents;
      try {
        streak = await repo.hydrationStreak();
      } catch (_) {
        // Keep the existing dashboard usable until migration 002 is installed.
        streak = null;
      }
      if (_disposed || token != _homeSerial || db.auth.currentUser?.id != uid) {
        return;
      }
      if (_subscribedUser != uid) {
        await _dailySubscription?.cancel();
        _subscribedUser = uid;
        _dailySubscription = repo.dayUpdates().listen(
          (_) {
            if (!_disposed && db.auth.currentUser?.id == uid) {
              loadHome(reschedule: false);
            }
          },
          onError: (Object e) {
            error = 'Sinkronisasi terputus. Tarik layar untuk mencoba lagi.';
            notifyListeners();
          },
        );
      }
      if (reschedule) {
        try {
          await HausNotifications.instance.scheduleAll(slots);
        } catch (e) {
          error = 'Pengingat: ${friendlyError(e)}';
        }
      }
      notifyListeners();
    } catch (e) {
      if (token != _homeSerial || db.auth.currentUser?.id != uid) return;
      error = friendlyError(e);
      notifyListeners();
      if (propagate) rethrow;
    }
  }

  Future<void> signIn(String email, String password) => run(() async {
    await db.auth.signInWithPassword(email: email.trim(), password: password);
    await refreshStage();
  });
  Future<void> enterDemoMode() async {
    _demoMode = true;
    _demoData = DemoDataSource();
    userProfile = _demoData!.profile;
    plan = _demoData!.plan;
    slots = List<WaterSlot>.of(_demoData!.slots);
    events = await _demoData!.history(todayKey());
    streak = _demoData!.streak;
    error = null;
    stage = HausStage.home;
    notifyListeners();
  }

  Future<void> exitDemoMode() async {
    _demoMode = false;
    _demoData = null;
    userProfile = null;
    plan = null;
    slots = [];
    events = [];
    streak = null;
    stage = HausStage.auth;
    error = null;
    pendingScheduleId = null;
    notifyListeners();
  }

  Future<void> signUp(String email, String password) => run(() async {
    final response = await db.auth.signUp(
      email: email.trim(),
      password: password,
    );
    if (response.session == null) {
      error = 'Periksa email untuk konfirmasi akun, kemudian login.';
    } else {
      await refreshStage();
    }
  });
  Future<void> signOut() => run(() async {
    if (_demoMode) {
      await exitDemoMode();
      return;
    }
    try {
      await HausNotifications.instance.cancelAll();
    } catch (_) {}
    await db.auth.signOut();
    await refreshStage();
  });
  Future<void> saveProfile(String name, double weight, double hours) =>
      run(() async {
        if (_demoMode) {
          _demoData!.saveProfile(name: name, weight: weight, hours: hours);
          userProfile = _demoData!.profile;
          await refreshStage();
          return;
        }
        await repo.saveProfile(name: name, weight: weight, hours: hours);
        await refreshStage();
      });
  Future<void> savePlan(
    String mode,
    int target,
    List<WaterSlot> schedule,
  ) => run(() async {
    if (_demoMode) {
      _demoData!.savePlan(mode: mode, targetMl: target, nextSlots: schedule);
      await loadHome(reschedule: false);
      return;
    }
    await repo.savePlan(mode: mode, targetMl: target, slots: schedule);
    bool permission = false;
    if (!kIsWeb) {
      try {
        permission = await HausNotifications.instance.requestPermission();
      } catch (_) {}
    }
    await refreshStage();
    if (!kIsWeb && !permission) {
      error =
          'Jadwal tersimpan. Aktifkan izin notifikasi HAUS di Pengaturan perangkat agar pengingat tampil.';
      notifyListeners();
    }
  });
  Future<void> recordDemo({
    required WaterEvent event,
    required int actualVolumeMl,
    required DateTime consumedAt,
  }) async {
    if (!_demoMode) throw StateError('Demo mode is not active.');
    await run(() async {
      _demoData!.record(
        event: event,
        volumeMl: actualVolumeMl,
        consumedAt: consumedAt,
      );
      await loadHome(reschedule: false);
    });
  }

  Future<List<WaterEvent>> demoHistory(String day) async {
    if (!_demoMode) throw StateError('Demo mode is not active.');
    return _demoData!.history(day);
  }

  void openProfile() {
    stage = HausStage.profile;
    notifyListeners();
  }

  Future<void> openPlanning() async {
    await _dailySubscription?.cancel();
    _dailySubscription = null;
    _subscribedUser = null;
    stage = HausStage.plan;
    notifyListeners();
  }

  Future<bool> record(
    WaterEvent event,
    XFile picked,
    String type, {
    required int actualVolumeMl,
    required DateTime consumedAt,
  }) async {
    if (busy) return false;
    bool saved = false;
    await run(() async {
      final existing = await repo.event(event.id);
      if (existing == null) {
        throw Exception('Jadwal tidak ditemukan. Muat ulang dashboard.');
      }
      if (existing.completed) {
        saved = true;
        await loadHome(reschedule: false);
        return;
      }
      if (event.day != todayKey()) {
        throw Exception('Tanggal jadwal sudah berubah. Kembali ke dashboard.');
      }
      if (actualVolumeMl < HausLimits.minIntakeVolumeMl ||
          actualVolumeMl > HausLimits.maxIntakeVolumeMl) {
        throw Exception('Jumlah air harus antara 50 dan 2.000 ml.');
      }
      if (todayKey(consumedAt) != event.day) {
        throw Exception('Waktu minum harus pada tanggal jadwal.');
      }
      if (await picked.length() > HausLimits.maxEvidenceBytes) {
        throw Exception(
          'Bukti melebihi 20 MB. Ambil foto atau video yang lebih singkat.',
        );
      }
      final path =
          '${repo.userId}/${event.id}/${DateTime.now().microsecondsSinceEpoch}.${type == 'photo' ? 'jpg' : 'mp4'}';
      final storage = db.storage.from(HausStorage.evidenceBucket);
      await storage.uploadBinary(
        path,
        await picked.readAsBytes(),
        fileOptions: FileOptions(
          contentType: type == 'photo' ? 'image/jpeg' : 'video/mp4',
          upsert: false,
        ),
      );
      try {
        await repo.completeEvent(
          event: event,
          path: path,
          mediaType: type,
          actualVolumeMl: actualVolumeMl,
          consumedAt: consumedAt,
        );
        saved = true;
      } catch (_) {
        // A lost response does not imply the database transaction rolled back.
        WaterEvent? confirmed;
        try {
          confirmed = await repo.event(event.id);
        } catch (_) {}
        if (confirmed?.completed == true) {
          saved = true;
          if (confirmed!.evidencePath != path) {
            try {
              await storage.remove([path]);
            } catch (_) {}
          }
        } else {
          // Only clean up after the server confirms no completion.
          if (confirmed != null) {
            try {
              await storage.remove([path]);
            } catch (_) {}
          }
          rethrow;
        }
      }
      clearPending();
      await loadHome(reschedule: false);
    });
    return saved;
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
    } catch (e) {
      error = friendlyError(e);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void clearError() {
    error = null;
    notifyListeners();
  }

  static String friendlyError(Object e) {
    if (e is TimeoutException) {
      return 'Koneksi terlalu lama. Periksa jaringan lalu coba lagi.';
    }
    if (e is SocketException) {
      return 'Tidak dapat terhubung ke internet. Periksa jaringan Anda.';
    }
    if (e is AuthException) {
      final message = e.message.toLowerCase();
      if (message.contains('invalid login credentials') ||
          message.contains('invalid_credentials')) {
        return 'Email atau kata sandi tidak sesuai.';
      }
      if (message.contains('email not confirmed')) {
        return 'Konfirmasi email Anda sebelum masuk.';
      }
      if (message.contains('user already registered')) {
        return 'Email ini sudah terdaftar. Silakan masuk.';
      }
      if (message.contains('password should be at least')) {
        return 'Kata sandi minimal 6 karakter.';
      }
      if (message.contains('network') || message.contains('connection')) {
        return 'Koneksi internet bermasalah. Periksa jaringan lalu coba lagi.';
      }
      return 'Autentikasi gagal. Periksa data akun Anda lalu coba lagi.';
    }
    if (e is PostgrestException) {
      if (e.code == '23505') return 'Data ini sudah pernah disimpan.';
      if (e.code == '42501') {
        return 'Akses ditolak. Periksa izin akun atau pengaturan Supabase.';
      }
      return 'Data gagal dimuat atau disimpan. Periksa koneksi lalu coba lagi.';
    }
    if (e is StorageException) {
      return 'Bukti gagal diunggah. Periksa koneksi dan coba lagi.';
    }
    final message = e.toString().replaceFirst('Exception: ', '');
    if (message.toLowerCase().contains('failed host lookup') ||
        message.toLowerCase().contains('connection refused')) {
      return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
    }
    return message;
  }

  @override
  void dispose() {
    _disposed = true;
    _homeSerial++;
    _serial++;
    _tapSubscription?.cancel();
    _authSubscription?.cancel();
    _dailySubscription?.cancel();
    super.dispose();
  }
}
