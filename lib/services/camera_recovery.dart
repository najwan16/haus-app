import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_constants.dart';
import '../models/haus_models.dart';
import 'haus_repository.dart';

class RecoveredEvidence {
  final WaterEvent event;
  final XFile file;
  final String type;
  RecoveredEvidence(this.event, this.file, this.type);
}

class CameraRecovery {
  static Future<void> remember(
    String userId,
    String eventId,
    String type,
  ) async {
    if (kIsWeb) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(HausStorage.pendingCameraKey, [
      userId,
      eventId,
      type,
    ]);
  }

  static Future<void> clear() async {
    if (kIsWeb) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(HausStorage.pendingCameraKey);
    await prefs.remove(HausStorage.recoveredCameraPathKey);
  }

  static Future<RecoveredEvidence?> recover(HausRepository repo) async {
    if (kIsWeb) return null;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(HausStorage.pendingCameraKey);
    if (saved == null || saved.length != 3 || saved[0] != repo.userId) {
      return null;
    }
    var path = prefs.getString(HausStorage.recoveredCameraPathKey);
    if (path == null) {
      final lost = await ImagePicker().retrieveLostData();
      if (lost.exception != null) throw lost.exception!;
      if (lost.files == null || lost.files!.isEmpty) return null;
      path = lost.files!.first.path;
      await prefs.setString(HausStorage.recoveredCameraPathKey, path);
    }
    if (!await File(path).exists()) {
      await clear();
      return null;
    }
    final event = await repo.event(saved[1]);
    if (event == null || event.completed || event.day != todayKey()) {
      await clear();
      return null;
    }
    return RecoveredEvidence(event, XFile(path), saved[2]);
  }
}
