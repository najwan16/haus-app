/// Product and integration limits shared by the UI and services.
abstract final class HausLimits {
  static const minIntakeVolumeMl = 50;
  static const maxIntakeVolumeMl = 2000;
  static const minDailyTargetMl = 500;
  static const maxDailyTargetMl = 6000;
  static const maxScheduleCount = 12;
  static const maxEvidenceBytes = 20 * 1024 * 1024;
  static const evidenceVideoDuration = Duration(seconds: 20);
  static const notificationDays = 30;
  static const homeRefreshInterval = Duration(seconds: 30);
  static const signedEvidenceUrlSeconds = 90;
}

abstract final class HausStorage {
  static const evidenceBucket = 'intake-evidence';
  static const pendingCameraKey = 'haus_pending_camera';
  static const recoveredCameraPathKey = 'haus_recovered_camera_path';
}
