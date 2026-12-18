import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../controllers/learning_stats_controller.dart';

/// Pengingat belajar harian (notifikasi lokal; Android & iOS).
///
/// Cara kerja: yang dijadwalkan adalah notifikasi sekali-tayang untuk
/// [_daysAhead] hari ke depan, dihitung ulang setiap aplikasi dibuka atau
/// setelah kamu belajar. Karena itu:
///  * jika hari ini sudah belajar, pengingat hari ini dilewati;
///  * pesan memuat streak terbaru;
///  * jika aplikasi tidak dibuka beberapa hari, pengingat berhenti sendiri.
///
/// Di web notifikasi terjadwal tidak didukung, jadi layanan ini tidak aktif.
class ReminderService {
  ReminderService._();

  static final ReminderService instance = ReminderService._();

  static const String _kEnabled = 'bioverse_reminder_enabled';
  static const String _kHour = 'bioverse_reminder_hour';
  static const String _kMinute = 'bioverse_reminder_minute';
  static const String _kLastStudy = 'bioverse_last_study_date';

  static const String _channelId = 'bioverse_daily_reminder';
  static const String _channelName = 'Pengingat belajar harian';

  static const int defaultHour = 19;
  static const int defaultMinute = 0;

  static const int _baseId = 4100; // 4100..4104 untuk hari 0..4
  static const int _daysAhead = 5;
  static const int _testId = 4999;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Pengingat untuk belajar dan menjaga streak',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
    iOS: DarwinNotificationDetails(),
  );

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _listening = false;
  Timer? _debounce;

  /// false di web/desktop.
  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  // ------------------------------------------------------------ siklus
  /// Dipanggil saat aplikasi (setelah login) dibuka.
  void start() {
    if (!isSupported) return;
    if (!_listening) {
      _listening = true;
      LearningStatsController.changes.addListener(_onStatsChanged);
    }
    reschedule();
  }

  void _onStatsChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), reschedule);
  }

  Future<void> _ensureInit() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  // ------------------------------------------------------------ pengaturan
  Future<({bool enabled, int hour, int minute})> load() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      enabled: prefs.getBool(_kEnabled) ?? false,
      hour: prefs.getInt(_kHour) ?? defaultHour,
      minute: prefs.getInt(_kMinute) ?? defaultMinute,
    );
  }

  /// Minta izin notifikasi. true = diizinkan.
  Future<bool> requestPermission() async {
    if (!isSupported) return false;
    await _ensureInit();

    final android = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return (await android.requestNotificationsPermission()) ?? true;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return (await ios.requestPermissions(alert: true, badge: true, sound: true)) ?? false;
    }
    return true;
  }

  /// Aktifkan pengingat. false = izin ditolak (pengingat tetap mati).
  Future<bool> enable({required int hour, required int minute}) async {
    if (!await requestPermission()) return false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kEnabled, true);
    await prefs.setInt(_kHour, hour);
    await prefs.setInt(_kMinute, minute);
    await reschedule();
    return true;
  }

  Future<void> disable() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kEnabled, false);
    await cancelAll();
  }

  Future<void> setTime(int hour, int minute) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kHour, hour);
    await prefs.setInt(_kMinute, minute);
    await reschedule();
  }

  // ------------------------------------------------------------ penjadwalan
  Future<void> cancelAll() async {
    if (!isSupported) return;
    try {
      await _ensureInit();
      for (var d = 0; d < _daysAhead; d++) {
        await _plugin.cancel(id: _baseId + d);
      }
    } catch (e) {
      debugPrint('Gagal membatalkan pengingat: $e');
    }
  }

  Future<void> reschedule() async {
    if (!isSupported) return;
    try {
      await _ensureInit();
      final prefs = await SharedPreferences.getInstance();

      await cancelAll();
      if (!(prefs.getBool(_kEnabled) ?? false)) return;

      final hour = prefs.getInt(_kHour) ?? defaultHour;
      final minute = prefs.getInt(_kMinute) ?? defaultMinute;
      final now = DateTime.now();
      final studiedToday = prefs.getString(_kLastStudy) == _dateKey(now);
      final streak = LearningStatsController.stats.streak;

      for (var d = 0; d < _daysAhead; d++) {
        if (d == 0 && studiedToday) continue; // sudah belajar: tidak perlu diingatkan
        final at = DateTime(now.year, now.month, now.day + d, hour, minute);
        if (!at.isAfter(now)) continue;

        final message = _message(d, streak);
        // Instan yang sama dinyatakan dalam UTC, sehingga tidak bergantung
        // pada pengaturan zona waktu paket timezone.
        final utc = at.toUtc();
        await _plugin.zonedSchedule(
          id: _baseId + d,
          title: message.$1,
          body: message.$2,
          scheduledDate: tz.TZDateTime.utc(utc.year, utc.month, utc.day, utc.hour, utc.minute),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e) {
      debugPrint('Gagal menjadwalkan pengingat: $e');
    }
  }

  /// Notifikasi contoh (untuk memastikan izin & pengaturan HP sudah benar).
  Future<void> showTest() async {
    if (!isSupported) return;
    await _ensureInit();
    await _plugin.show(
      id: _testId,
      title: 'Tes pengingat BioVerse \u{1F389}',
      body: 'Notifikasi berfungsi. Pengingat belajar akan muncul di jam yang kamu pilih.',
      notificationDetails: _details,
    );
  }

  // ------------------------------------------------------------------ util
  (String, String) _message(int dayOffset, int streak) {
    if (dayOffset == 0 && streak >= 2) {
      return (
        'Jaga streak-mu \u{1F525} $streak hari',
        'Belajar 5 menit hari ini supaya streak tidak putus.',
      );
    }
    const pool = [
      ('Waktunya belajar biologi \u{1F331}', 'Satu quiz singkat hari ini bikin pengetahuanmu makin kuat.'),
      ('Yuk lanjutkan jalur belajarmu \u{1F9EC}', 'Tahap berikutnya menunggumu. Selesaikan quiz dan kumpulkan XP!'),
      ('BioBot siap membantu \u{1F916}', 'Ada materi yang membingungkan? Tanya BioBot sekarang.'),
    ];
    return pool[(dayOffset + DateTime.now().day) % pool.length];
  }

  /// Format yang sama dengan LearningStatsController: YYYY-MM-DD.
  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
