import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/agenda_session_item.dart';
import '../routes/app_routes.dart';
import 'language_service.dart';

/// Modes de rappel disponibles pour les séances de l'agenda.
class ReminderModes {
  ReminderModes._();
  static const String both = 'both';       // 24h et 1h avant
  static const String before24h = '24h';   // 24h avant uniquement
  static const String before1h = '1h';     // 1h avant uniquement
}

/// Service centralisé de notifications locales pour les rappels de séances (24h / 1h).
class NotificationService {
  NotificationService._();

  static const String _keyEnabled = 'notif_enabled';
  static const String _keyReminderMode = 'notif_reminder_mode';
  static const String _keyOnboardingDone = 'onboarding_preferences_done';

  static const String _channelId = 'psycare_agenda_reminders';
  static const String _channelName = 'Rappels de séances';
  static const String _channelDesc =
      'Notifications de rappel 24h et 1h avant les séances programmées';

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;
  static SharedPreferences? _prefs;
  static List<AgendaSessionItem> _lastSessions = [];

  static final RxBool notificationsEnabled = true.obs;
  static final RxString reminderMode = ReminderModes.both.obs;
  static final RxBool onboardingCompleted = false.obs;

  /// Initialise le plugin de notifications locales et charge les préférences.
  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();

    notificationsEnabled.value = _prefs?.getBool(_keyEnabled) ?? true;
    reminderMode.value =
        _prefs?.getString(_keyReminderMode) ?? ReminderModes.both;
    onboardingCompleted.value = _prefs?.getBool(_keyOnboardingDone) ?? false;

    if (kIsWeb) return;

    try {
      tz.initializeTimeZones();
    } catch (e) {
      debugPrint('[NotificationService] Erreur init timezone: $e');
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/launcher_icon');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    try {
      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (details) {
          if (details.payload != null && details.payload!.startsWith('agenda:')) {
            if (Get.currentRoute != AppRoutes.login &&
                Get.currentRoute != AppRoutes.agenda) {
              Get.toNamed(AppRoutes.agenda);
            }
          }
        },
      );
      _initialized = true;

      if (Platform.isAndroid) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidImpl?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: _channelDesc,
            importance: Importance.high,
          ),
        );
      }
    } catch (e) {
      debugPrint('[NotificationService] Erreur init plugin: $e');
    }
  }

  /// Vérifie si les notifications sont autorisées au niveau système et demande la permission si besoin.
  static Future<void> ensurePermissionsIfNeeded() async {
    if (kIsWeb || !_initialized || !notificationsEnabled.value) return;
    try {
      if (Platform.isAndroid) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final enabled = await androidImpl?.areNotificationsEnabled() ?? true;
        if (!enabled) {
          await androidImpl?.requestNotificationsPermission();
        }
      } else if (Platform.isIOS) {
        await requestPermissions();
      }
    } catch (e) {
      debugPrint('[NotificationService] Erreur ensurePermissionsIfNeeded: $e');
    }
  }

  /// Ouvre les paramètres de notification du système pour l'application.
  static Future<void> openSystemSettings() async {
    if (kIsWeb || !_initialized) return;
    try {
      if (Platform.isAndroid) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidImpl?.openAppNotificationSettings();
      }
    } catch (e) {
      debugPrint('[NotificationService] Erreur openSystemSettings: $e');
    }
  }

  /// Demande la permission système d'afficher des notifications (Android 13+ / iOS).
  static Future<bool> requestPermissions() async {
    if (kIsWeb || !_initialized) return false;
    try {
      if (Platform.isAndroid) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted = await androidImpl?.requestNotificationsPermission();
        return granted ?? true;
      }
      if (Platform.isIOS) {
        final iosImpl = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final granted = await iosImpl?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
    } catch (e) {
      debugPrint('[NotificationService] Erreur permission: $e');
    }
    return true;
  }

  /// Marque la configuration initiale (premier lancement) comme terminée.
  static Future<void> completeOnboarding() async {
    onboardingCompleted.value = true;
    await _prefs?.setBool(_keyOnboardingDone, true);
  }

  /// Active ou désactive les notifications et met à jour les rappels planifiés.
  static Future<bool> setEnabled(bool enabled) async {
    if (enabled) {
      final granted = await requestPermissions();
      if (!granted) {
        notificationsEnabled.value = false;
        await _prefs?.setBool(_keyEnabled, false);
        return false;
      }
      notificationsEnabled.value = true;
      await _prefs?.setBool(_keyEnabled, true);
      if (_lastSessions.isNotEmpty) {
        await syncAgendaReminders(_lastSessions);
      }
      return true;
    } else {
      notificationsEnabled.value = false;
      await _prefs?.setBool(_keyEnabled, false);
      await cancelAll();
      return true;
    }
  }

  /// Change le mode de rappel (`both`, `24h`, `1h`) et replanifie les rappels.
  static Future<void> setReminderMode(String mode) async {
    reminderMode.value = mode;
    await _prefs?.setString(_keyReminderMode, mode);
    if (notificationsEnabled.value && _lastSessions.isNotEmpty) {
      await syncAgendaReminders(_lastSessions);
    }
  }

  /// Libellé lisible du mode de rappel courant.
  static String reminderModeLabel(String mode) {
    switch (mode) {
      case ReminderModes.before24h:
        return '24h avant uniquement'.tr;
      case ReminderModes.before1h:
        return '1h avant uniquement'.tr;
      case ReminderModes.both:
      default:
        return '24h et 1h avant'.tr;
    }
  }

  /// Annule toutes les notifications planifiées.
  static Future<void> cancelAll() async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('[NotificationService] Erreur cancelAll: $e');
    }
  }

  /// Synchronise les rappels locaux pour toutes les séances futures de l'agenda.
  /// [replaceAll] = true quand appelé par AgendaController (liste complète),
  /// false quand appelé par AccueilController (uniquement les séances du jour).
  static Future<void> syncAgendaReminders(
    List<AgendaSessionItem> sessions, {
    bool replaceAll = true,
  }) async {
    if (replaceAll) {
      _lastSessions = List<AgendaSessionItem>.from(sessions);
    } else {
      // Fusionner sans écraser les séances des autres jours déjà connues
      final existingByKey = <String, AgendaSessionItem>{
        for (final s in _lastSessions) '${s.isGroupe ? "g" : "i"}_${s.id}': s,
      };
      for (final s in sessions) {
        existingByKey['${s.isGroupe ? "g" : "i"}_${s.id}'] = s;
      }
      _lastSessions = existingByKey.values.toList();
    }

    if (kIsWeb || !_initialized) return;

    await cancelAll();
    if (!notificationsEnabled.value) return;

    final now = DateTime.now();
    final horizon = now.add(const Duration(days: 14));
    final mode = reminderMode.value;
    final include24h =
        mode == ReminderModes.both || mode == ReminderModes.before24h;
    final include1h =
        mode == ReminderModes.both || mode == ReminderModes.before1h;
    final isArabic = LanguageService.isArabic;

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/launcher_icon',
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );

    for (final session in _lastSessions) {
      final st = session.statut.toLowerCase();
      if (st == 'faite' ||
          st == 'fait' ||
          st == 'terminee' ||
          st == 'annulee' ||
          st == 'absent') {
        continue;
      }

      final startDt = _parseSessionDateTime(session.date, session.heureDebut);
      if (startDt == null || startDt.isBefore(now) || startDt.isAfter(horizon)) {
        continue;
      }

      final baseHash = '${session.isGroupe ? "g" : "i"}_${session.id}'.hashCode &
          0x1FFFFFFF;

      if (include24h) {
        final trigger24h = startDt.subtract(const Duration(hours: 24));
        if (trigger24h.isAfter(now)) {
          final title = isArabic
              ? 'تذكير: جلسة غداً (${session.heureDebut})'
              : 'Rappel : séance demain à ${session.heureDebut}';
          final body = isArabic
              ? '${session.title} • الموعد: ${session.date} على ${session.heureDebut}'
              : '${session.title} • Prévue demain à ${session.heureDebut}';
          await _scheduleOne(
            id: baseHash * 3,
            scheduledDate: trigger24h,
            title: title,
            body: body,
            details: details,
            payload: 'agenda:${session.date}',
          );
        }
      }

      if (include1h) {
        final trigger1h = startDt.subtract(const Duration(hours: 1));
        if (trigger1h.isAfter(now)) {
          final title = isArabic
              ? 'تذكير: جلسة خلال ساعة (${session.heureDebut})'
              : 'Séance dans 1h (${session.heureDebut})';
          final body = isArabic
              ? '${session.title} • تبدأ على الساعة ${session.heureDebut}'
              : '${session.title} • Début à ${session.heureDebut}';
          await _scheduleOne(
            id: baseHash * 3 + 1,
            scheduledDate: trigger1h,
            title: title,
            body: body,
            details: details,
            payload: 'agenda:${session.date}',
          );
        } else {
          // Si créée à moins d'1h du début, planifier un rappel 15 min avant (ou 2 min avant)
          final trigger15m = startDt.subtract(const Duration(minutes: 15));
          final fallbackTrigger = trigger15m.isAfter(now)
              ? trigger15m
              : (startDt.difference(now).inMinutes >= 3
                  ? now.add(const Duration(minutes: 1))
                  : null);
          if (fallbackTrigger != null) {
            final minsLeft = startDt.difference(fallbackTrigger).inMinutes;
            final title = isArabic
                ? 'تذكير: جلسة قريباً (${session.heureDebut})'
                : 'Séance imminente (${session.heureDebut})';
            final body = isArabic
                ? '${session.title} • تبدأ خلال $minsLeft دقيقة'
                : '${session.title} • Début dans $minsLeft min';
            await _scheduleOne(
              id: baseHash * 3 + 2,
              scheduledDate: fallbackTrigger,
              title: title,
              body: body,
              details: details,
              payload: 'agenda:${session.date}',
            );
          }
        }
      }
    }
  }

  /// Envoie une notification de test immédiate et retourne le nombre de rappels planifiés.
  static Future<int> sendTestNotification() async {
    if (kIsWeb || !_initialized) return 0;
    final granted = await requestPermissions();
    if (!granted) return -1;

    final isArabic = LanguageService.isArabic;
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/launcher_icon',
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );

    final pending = await _plugin.pendingNotificationRequests();

    await _plugin.show(
      id: 999999,
      title: isArabic ? 'اختبار الإشعارات ناجح' : 'Test de notification réussi',
      body: isArabic
          ? 'الإشعارات مفعّلة (${pending.length} تذكير مجدول).'
          : 'Les rappels fonctionnent (${pending.length} rappel(s) planifié(s)).',
      notificationDetails: details,
      payload: 'agenda:test',
    );
    return pending.length;
  }

  static Future<void> _scheduleOne({
    required int id,
    required DateTime scheduledDate,
    required String title,
    required String body,
    required NotificationDetails details,
    String? payload,
  }) async {
    try {
      // Utiliser tz.UTC avec le timestamp exact évite tout décalage si tz.local n'est pas configuré
      final tzDate = tz.TZDateTime.fromMillisecondsSinceEpoch(
        tz.UTC,
        scheduledDate.millisecondsSinceEpoch,
      );
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: tzDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
        payload: payload,
      );
    } catch (e) {
      debugPrint('[NotificationService] Erreur planification id=$id: $e');
    }
  }

  static DateTime? _parseSessionDateTime(String dateStr, String timeStr) {
    try {
      final dParts = dateStr.trim().split('-');
      if (dParts.length != 3) return null;
      final year = int.parse(dParts[0]);
      final month = int.parse(dParts[1]);
      final day = int.parse(dParts[2]);

      final tParts = timeStr.trim().split(':');
      final hour = tParts.isNotEmpty ? int.parse(tParts[0]) : 9;
      final minute = tParts.length > 1 ? int.parse(tParts[1]) : 0;

      return DateTime(year, month, day, hour, minute);
    } catch (_) {
      return null;
    }
  }
}
