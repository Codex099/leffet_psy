import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../models/agenda_session_item.dart';
import '../models/employee_model.dart';
import '../models/seance_model.dart';
import '../models/seance_groupe_model.dart';
import '../services/auth_service.dart';
import '../services/cache_manager.dart';
import '../services/employee_service.dart';
import '../services/notification_service.dart';
import '../services/seance_service.dart';
import '../services/seance_groupe_service.dart';
import '../utils/conflict_dialog.dart';
import 'accueil_controller.dart';

class AgendaController extends GetxController {
  final SeanceService _seanceService = SeanceService();
  final SeanceGroupeService _seanceGroupeService = SeanceGroupeService();
  final EmployeeService _employeeService = EmployeeService();
  final AuthService _authService = AuthService();

  /// Toutes les séances chargées
  final RxList<AgendaSessionItem> allSessions = <AgendaSessionItem>[].obs;
  final RxList<EmployeeModel> availableEmployees = <EmployeeModel>[].obs;
  final RxBool isMutatingSession = false.obs;
  // Compatibilité ascendante
  List<AgendaSessionItem> get items => allSessions;
  List<AgendaSessionItem> get seances => allSessions;

  final RxString status = 'loading'.obs;
  final RxString errorMessage = ''.obs;
  final RxString activeMode = 'Jour'.obs; // 'Jour' | 'Semaine'
  final Rx<DateTime> selectedDate = DateTime.now().obs;

  final RxBool isAdmin = false.obs;
  final RxString currentUserId = ''.obs;

  static const _cacheDuration = Duration(minutes: 2);

  String get _userCacheKey =>
      isAdmin.value ? CacheKeys.agendaAll : '${CacheKeys.agendaAll}_${currentUserId.value}';

  @override
  void onInit() {
    super.onInit();
    _initUserAndLoad();
  }

  Future<void> _initUserAndLoad() async {
    try {
      final me = await _authService.getCachedUser() ?? await _authService.getMe();
      isAdmin.value = me.role.toLowerCase() == 'admin';
      currentUserId.value = me.id.toString();
    } catch (_) {}
    _loadFromCache();
    loadAgenda();
  }

  @override
  void onReady() {
    super.onReady();
    if (!AppCacheManager.isFresh(_userCacheKey)) {
      loadAgenda();
    }
  }

  void _loadFromCache() {
    final cached = AppCacheManager.get<List<AgendaSessionItem>>(_userCacheKey);
    if (cached != null && cached.isNotEmpty) {
      allSessions.value = cached;
      status.value = 'success';
    }
  }

  Future<void> loadAgenda({bool forceRefresh = false}) async {
    if (AppCacheManager.isFresh(_userCacheKey) && !forceRefresh && allSessions.isNotEmpty) {
      return;
    }

    if (allSessions.isEmpty) {
      status.value = 'loading';
    }

    try {
      if (currentUserId.value.isEmpty) {
        final me = await _authService.getCachedUser() ?? await _authService.getMe();
        isAdmin.value = me.role.toLowerCase() == 'admin';
        currentUserId.value = me.id.toString();
      }

      final empFilter = !isAdmin.value && currentUserId.value.isNotEmpty
          ? currentUserId.value
          : null;

      final results = await Future.wait([
        _seanceService.getSeances(employeId: empFilter),
        _seanceGroupeService.getSeancesGroupe(employeId: empFilter),
      ]);

      final indList = results[0] as List<SeanceModel>;
      final grpList = results[1] as List<SeanceGroupeModel>;

      final unified = <AgendaSessionItem>[
        ...indList.map(AgendaSessionItem.fromIndividuelle),
        ...grpList.map(AgendaSessionItem.fromGroupe),
      ];

      // Tri chronologique par date puis par heure de début
      unified.sort((a, b) {
        final dateComp = a.date.compareTo(b.date);
        if (dateComp != 0) return dateComp;
        return a.heureDebut.compareTo(b.heureDebut);
      });

      allSessions.value = unified;
      NotificationService.syncAgendaReminders(unified);
      AppCacheManager.set<List<AgendaSessionItem>>(
        _userCacheKey,
        unified,
        ttl: _cacheDuration,
        tags: {CacheTags.seances, CacheTags.dashboard},
      );

      status.value = 'success';
   } catch (e) {
      if (allSessions.isEmpty) {
        errorMessage.value = e.toString();
        status.value = 'error';
     }
    }
  }

  Future<void> refreshData() => loadAgenda(forceRefresh: true);

  /// Charge la liste des employés (pour réassigner lors de la modification admin)
  Future<List<EmployeeModel>> loadEmployeesForEdit() async {
    if (availableEmployees.isNotEmpty) return availableEmployees;
    final cached = AppCacheManager.get<List<EmployeeModel>>(CacheKeys.employesList);
    if (cached != null && cached.isNotEmpty) {
      availableEmployees.value = cached;
      return cached;
    }
    try {
      final list = await _employeeService.getEmployees();
      availableEmployees.value = list;
      AppCacheManager.set<List<EmployeeModel>>(
        CacheKeys.employesList,
        list,
        tags: {CacheTags.employes},
      );
      return list;
    } catch (_) {
      return [];
    }
  }

  /// Modifie une séance (individuelle ou de groupe) — réservé à l'administrateur
  Future<bool> updateSession(
    AgendaSessionItem session, {
    required String date,
    required String heureDebut,
    required String heureFin,
    required String statut,
    dynamic employeId,
  }) async {
    if (!isAdmin.value) return false;
    isMutatingSession.value = true;
    try {
      if (session.isGroupe) {
        final payload = <String, dynamic>{
          'date': date,
          'heure_debut': heureDebut,
          'heure_fin': heureFin,
          'statut': statut,
          if (employeId != null && employeId.toString().isNotEmpty)
            'employe_id': employeId.toString(),
        };
        await _seanceGroupeService.updateSeanceGroupe(session.id, payload);
      } else {
        final payload = <String, dynamic>{
          'date': date,
          'heure_debut': heureDebut,
          'heure_fin': heureFin,
          'statut': statut,
          if (employeId != null && employeId.toString().isNotEmpty)
            'employe_ids': [employeId.toString()],
        };
        await _seanceService.updateSeance(session.id, payload);
      }

      AppCacheManager.invalidateTag(CacheTags.seances);
      AppCacheManager.invalidateTag(CacheTags.dashboard);
      await loadAgenda(forceRefresh: true);
      _refreshDashboardIfRegistered();

      Get.snackbar(
        'Succès'.tr,
        'Séance modifiée avec succès'.tr,
        snackPosition: SnackPosition.BOTTOM,
      );
      return true;
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        final detail = e.response?.data is Map
            ? (e.response?.data['detail']?.toString() ?? e.message ?? '')
            : (e.message ?? '');
        ConflictDialog.show(
          title: 'Créneau indisponible'.tr,
          message: detail.isNotEmpty ? detail : 'Conflit d\'horaires détecté.'.tr,
          dateStr: date,
          timeStr: '$heureDebut - $heureFin',
        );
      } else {
        Get.snackbar(
          'Erreur'.tr,
          e.message ?? e.toString(),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.white,
        );
      }
      return false;
    } catch (e) {
      Get.snackbar(
        'Erreur'.tr,
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.white,
      );
      return false;
    } finally {
      isMutatingSession.value = false;
    }
  }

  /// Supprime une séance (individuelle ou de groupe) — réservé à l'administrateur
  Future<bool> deleteSession(AgendaSessionItem session) async {
    if (!isAdmin.value) return false;
    isMutatingSession.value = true;
    try {
      if (session.isGroupe) {
        await _seanceGroupeService.deleteSeanceGroupe(session.id);
      } else {
        await _seanceService.deleteSeance(session.id);
      }

      allSessions.removeWhere(
        (s) => s.id == session.id && s.isGroupe == session.isGroupe,
      );
      NotificationService.syncAgendaReminders(allSessions);
      AppCacheManager.invalidateTag(CacheTags.seances);
      AppCacheManager.invalidateTag(CacheTags.dashboard);
      await loadAgenda(forceRefresh: true);
      _refreshDashboardIfRegistered();

      Get.snackbar(
        'Succès'.tr,
        'Séance supprimée avec succès'.tr,
        snackPosition: SnackPosition.BOTTOM,
      );
      return true;
    } catch (e) {
      Get.snackbar(
        'Erreur'.tr,
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.white,
      );
      return false;
    } finally {
      isMutatingSession.value = false;
    }
  }

  void _refreshDashboardIfRegistered() {
    try {
      if (Get.isRegistered<AccueilController>()) {
        Get.find<AccueilController>().loadDashboard(forceRefresh: true);
      }
    } catch (_) {}
  }

  /// 7 jours de la semaine courante (du Dimanche au Samedi)
  List<DateTime> get currentWeekDays {
    final current = selectedDate.value;
    final daysToSubtract = current.weekday % 7;
    final sunday = DateTime(current.year, current.month, current.day)
        .subtract(Duration(days: daysToSubtract));
    return List.generate(7, (i) => sunday.add(Duration(days: i)));
  }

  static String _toIsoDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Séances du jour sélectionné
  List<AgendaSessionItem> get sessionsForSelectedDate {
    final dateStr = _toIsoDate(selectedDate.value);
    return allSessions.where((s) => s.date == dateStr).toList();
  }

  /// Séances pour un jour précis
  List<AgendaSessionItem> sessionsForDate(DateTime d) {
    final dateStr = _toIsoDate(d);
    return allSessions.where((s) => s.date == dateStr).toList();
  }

  /// Indique si un jour contient au moins une séance
  bool hasSessionsOn(DateTime d) {
    final dateStr = _toIsoDate(d);
    return allSessions.any((s) => s.date == dateStr);
  }

  /// Nombre de séances sur un jour
  int countSessionsOn(DateTime d) {
    final dateStr = _toIsoDate(d);
    return allSessions.where((s) => s.date == dateStr).length;
  }

  /// Séances de toute la semaine courante
  List<AgendaSessionItem> get sessionsForCurrentWeek {
    final weekStrs = currentWeekDays.map(_toIsoDate).toSet();
    return allSessions.where((s) => weekStrs.contains(s.date)).toList();
  }

  void selectDate(DateTime date) {
    selectedDate.value = date;
  }

  void goToToday() {
    selectedDate.value = DateTime.now();
  }

  void setMode(String mode) {
    activeMode.value = mode;
  }

  void previousWeek() {
    selectedDate.value = selectedDate.value.subtract(const Duration(days: 7));
  }

  void nextWeek() {
    selectedDate.value = selectedDate.value.add(const Duration(days: 7));
  }

  void previousDay() {
    selectedDate.value = selectedDate.value.subtract(const Duration(days: 1));
  }

  void nextDay() {
    selectedDate.value = selectedDate.value.add(const Duration(days: 1));
  }

  bool get isSelectedDateToday {
    final now = DateTime.now();
    final s = selectedDate.value;
    return s.year == now.year && s.month == now.month && s.day == now.day;
  }

  String get _localeCode {
    final code = Get.locale?.languageCode ?? 'fr';
    return code == 'ar' ? 'ar' : 'fr_FR';
  }

  String get monthYearTitle {
    final formatted = DateFormat('MMMM yyyy', _localeCode).format(selectedDate.value);
    if (_localeCode == 'ar') return formatted;
    return formatted.isNotEmpty
        ? '${formatted[0].toUpperCase()}${formatted.substring(1)}'
        : formatted;
  }

  String get formattedSelectedDate {
    final formatted = DateFormat('EEEE d MMMM', _localeCode).format(selectedDate.value);
    if (_localeCode == 'ar') return formatted;
    return formatted.isNotEmpty
        ? '${formatted[0].toUpperCase()}${formatted.substring(1)}'
        : formatted;
  }

  String formatDayDate(DateTime d) {
    final formatted = DateFormat('EEEE d MMM', _localeCode).format(d);
    if (_localeCode == 'ar') return formatted;
    return formatted.isNotEmpty
        ? '${formatted[0].toUpperCase()}${formatted.substring(1)}'
        : formatted;
  }

  String formatShortWeekday(DateTime d) {
    if (_localeCode == 'ar') {
      const arDays = ['إثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت', 'أحد'];
      return arDays[d.weekday - 1];
    }
    const frDays = ['LUN', 'MAR', 'MER', 'JEU', 'VEN', 'SAM', 'DIM'];
    return frDays[d.weekday - 1];
  }

  String get formattedDate => formattedSelectedDate;
}