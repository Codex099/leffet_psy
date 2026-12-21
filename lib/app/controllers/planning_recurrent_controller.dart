import 'package:dio/dio.dart';
import 'package:get/get.dart';
import '../models/employee_model.dart';
import '../models/seance_model.dart';
import '../services/auth_service.dart';
import '../services/cache_manager.dart';
import '../services/employee_service.dart';
import '../services/seance_service.dart';
import '../utils/conflict_dialog.dart';
import '../utils/json_utils.dart';
import '../utils/time_utils.dart';
import 'accueil_controller.dart';
import 'agenda_controller.dart';

class PlanningRecurrentController extends GetxController {
  final PlanningRecurrentService _planningService = PlanningRecurrentService();
  final EmployeeService _employeeService = EmployeeService();
  final AuthService _authService = AuthService();

  final Rx<PatientPlanningRecurrentModel?> planning =
      Rx<PatientPlanningRecurrentModel?>(null);
  final RxString status = 'loading'.obs;
  final RxString errorMessage = ''.obs;
  final RxBool isAdmin = false.obs;
  final selectedDays = <String>[].obs;
  final RxString modeCreneaux = 'fixe'.obs;
  final heureDebut = '09:00'.obs;
  final heureFin = '09:45'.obs;
  final RxMap<String, Map<String, String>> daySlotsMap =
      <String, Map<String, String>>{}.obs;

  /// Créneaux automatiques (renouvellement auto toutes les 4 semaines)
  final RxBool creneauxAutomatiques = false.obs;

  /// En mode manuel (non auto), génère aussi les 4 prochaines semaines sur l'agenda
  final RxBool generateNowOnManual = true.obs;

  final employees = <EmployeeModel>[].obs;
  final selectedEmployeeIds = <dynamic>[].obs;

  dynamic patientId;

  static const _cacheDuration = Duration(minutes: 5);

  static const Map<String, String> dayToFull = {
    'lun': 'lundi',
    'mar': 'mardi',
    'mer': 'mercredi',
    'jeu': 'jeudi',
    'ven': 'vendredi',
    'sam': 'samedi',
    'dim': 'dimanche',
    'lundi': 'lundi',
    'mardi': 'mardi',
    'mercredi': 'mercredi',
    'jeudi': 'jeudi',
    'vendredi': 'vendredi',
    'samedi': 'samedi',
    'dimanche': 'dimanche',
  };

  static const Map<String, String> fullToShort = {
    'lundi': 'Lun',
    'mardi': 'Mar',
    'mercredi': 'Mer',
    'jeudi': 'Jeu',
    'vendredi': 'Ven',
    'samedi': 'Sam',
    'dimanche': 'Dim',
  };

  @override
  void onInit() {
    super.onInit();
    _checkAdminAndLoad();
  }

  Future<void> _checkAdminAndLoad() async {
    try {
      final me =
          await _authService.getCachedUser() ?? await _authService.getMe();
      isAdmin.value = me.role.toLowerCase() == 'admin';
      if (!isAdmin.value) {
        Get.back();
        Get.snackbar(
          'Accès restreint'.tr,
          'Seul l\'administrateur peut configurer les créneaux récurrents.'.tr,
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }
    } catch (_) {}

    patientId = extractIdParam(Get.arguments, Get.parameters);
    if (patientId == null) {
      status.value = 'error';
      errorMessage.value = 'Identifiant du patient non spécifié.';
    } else {
      _loadFromCache();
      loadPlanning();
      loadEmployees();
    }
  }

  void _applyLoadedPlanning(PatientPlanningRecurrentModel loaded) {
    planning.value = loaded;

    if (loaded.heureDebut.isNotEmpty) {
      heureDebut.value = TimeUtils.formatShortTime(loaded.heureDebut);
    }
    if (loaded.heureFin.isNotEmpty) {
      heureFin.value = TimeUtils.formatShortTime(loaded.heureFin);
    }

    final parsedDays = <String>[];
    final newSlotsMap = <String, Map<String, String>>{};
    bool hasPerDaySlots = false;

    for (final raw in loaded.joursSemaine) {
      final parts = raw.split('|');
      final lowerDay = parts[0].trim().toLowerCase();
      final shortDay = fullToShort[lowerDay] ?? parts[0].trim();
      if (shortDay.isNotEmpty && !parsedDays.contains(shortDay)) {
        parsedDays.add(shortDay);
      }
      if (parts.length >= 3) {
        hasPerDaySlots = true;
        newSlotsMap[shortDay] = {
          'debut': TimeUtils.formatShortTime(parts[1]),
          'fin': TimeUtils.formatShortTime(parts[2]),
        };
      }
    }

    selectedDays.value = parsedDays;
    if (hasPerDaySlots) {
      modeCreneaux.value = 'ponctuel';
      daySlotsMap.assignAll(newSlotsMap);
    } else {
      modeCreneaux.value = 'fixe';
    }

    if (loaded.employeIds != null && loaded.employeIds!.isNotEmpty) {
      selectedEmployeeIds.assignAll(loaded.employeIds!);
    } else if (loaded.employeId != null) {
      selectedEmployeeIds.assignAll([loaded.employeId]);
    } else {
      selectedEmployeeIds.clear();
    }

    creneauxAutomatiques.value = loaded.modeGeneration == 'auto';
  }

  void _loadFromCache() {
    if (patientId == null) return;
    final cached = AppCacheManager.get<PatientPlanningRecurrentModel>(
      CacheKeys.patientPlanning(patientId),
    );
    if (cached != null) {
      _applyLoadedPlanning(cached);
      status.value = 'success';
    }
  }

  Future<void> loadEmployees() async {
    try {
      final list = await _employeeService.getEmployees();
      employees.assignAll(list);
    } catch (_) {}
  }

  void setModeCreneaux(String mode) {
    modeCreneaux.value = mode;
  }

  String getSlotStartForDay(String day) {
    return daySlotsMap[day]?['debut'] ?? heureDebut.value;
  }

  String getSlotEndForDay(String day) {
    return daySlotsMap[day]?['fin'] ?? heureFin.value;
  }

  void updateHeureDebut(String v) {
    heureDebut.value = v;
    heureFin.value = TimeUtils.ajusterHeureFin(v, heureFin.value);
  }

  void updateHeureFin(String v) {
    heureFin.value = v;
    if (v.length >= 4 && !TimeUtils.isHeureApres(heureDebut.value, v)) {
      Get.snackbar(
        'Horaire non valide'.tr,
        'L\'heure de fin doit être strictement après l\'heure de début.'.tr,
        snackPosition: SnackPosition.BOTTOM,
      );
      heureFin.value =
          TimeUtils.ajouterMinutes(heureDebut.value, minutesAAjouter: 45);
    }
  }

  void updateSlotForDay(String day, {String? debut, String? fin}) {
    final cur =
        daySlotsMap[day] ?? {'debut': heureDebut.value, 'fin': heureFin.value};
    final d = debut ?? cur['debut'] ?? heureDebut.value;
    var f = fin ?? cur['fin'] ?? heureFin.value;
    if (debut != null && fin == null) {
      f = TimeUtils.ajusterHeureFin(d, f);
    } else if (fin != null && debut == null && fin.length >= 4) {
      if (!TimeUtils.isHeureApres(d, f)) {
        Get.snackbar(
          'Horaire non valide'.tr,
          '${"L'heure de fin doit être après l'heure de début pour".tr} $day.',
          snackPosition: SnackPosition.BOTTOM,
        );
        f = TimeUtils.ajouterMinutes(d, minutesAAjouter: 45);
      }
    }
    daySlotsMap[day] = {
      'debut': d,
      'fin': f,
    };
    daySlotsMap.refresh();
  }

  Future<void> loadPlanning({bool forceRefresh = false}) async {
    if (patientId == null) return;
    final cacheKey = CacheKeys.patientPlanning(patientId);

    if (AppCacheManager.isFresh(cacheKey) &&
        !forceRefresh &&
        planning.value != null) {
      return;
    }

    if (planning.value == null) {
      status.value = 'loading';
    }

    try {
      final loaded = await _planningService.getPlanningRecurrent(patientId!);
      if (loaded != null) {
        _applyLoadedPlanning(loaded);
        AppCacheManager.set<PatientPlanningRecurrentModel>(
          cacheKey,
          loaded,
          ttl: _cacheDuration,
          tags: {CacheTags.patients, CacheTags.seances},
        );
      } else {
        planning.value = null;
        selectedDays.clear();
        creneauxAutomatiques.value = false;
      }

      status.value = 'success';
    } catch (e) {
      if (planning.value == null) {
        errorMessage.value = e.toString();
        status.value = 'error';
      }
    }
  }

  Future<void> refreshData() => loadPlanning(forceRefresh: true);

  Future<void> savePlanning() async {
    if (patientId == null) return;

    if (selectedDays.isEmpty) {
      Get.snackbar(
        'Sélection requise'.tr,
        'Veuillez sélectionner au moins un jour de la semaine.'.tr,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (modeCreneaux.value == 'fixe') {
      final valErr =
          TimeUtils.validerHoraires(heureDebut.value, heureFin.value);
      if (valErr != null) {
        Get.snackbar(
          'Horaires non valides'.tr,
          valErr.tr,
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }
    } else {
      for (final day in selectedDays) {
        final start = getSlotStartForDay(day);
        final end = getSlotEndForDay(day);
        final valErr = TimeUtils.validerHoraires(start, end);
        if (valErr != null) {
          Get.snackbar(
            '${'Horaires non valides'.tr} ($day)',
            valErr.tr,
            snackPosition: SnackPosition.BOTTOM,
          );
          return;
        }
      }
    }

    try {
      status.value = 'loading';

      final isAuto = creneauxAutomatiques.value;
      final modeGen = isAuto ? 'auto' : 'manuel';
      const horizonDays = 28; // 4 semaines
      final List<dynamic> allConflicts = [];
      int totalCreated = 0;

      final primaryEmpId =
          selectedEmployeeIds.isNotEmpty ? selectedEmployeeIds.first : null;

      final List<String> encodedDays;
      final String baseDebut;
      final String baseFin;

      if (modeCreneaux.value == 'fixe') {
        encodedDays = selectedDays.map((d) {
          final lower = d.toLowerCase();
          return dayToFull[lower] ?? lower;
        }).toList();
        baseDebut = heureDebut.value;
        baseFin = heureFin.value;
      } else {
        encodedDays = selectedDays.map((day) {
          final lower = day.toLowerCase();
          final fullDay = dayToFull[lower] ?? lower;
          final start = getSlotStartForDay(day);
          final end = getSlotEndForDay(day);
          return '$fullDay|$start|$end';
        }).toList();
        baseDebut = getSlotStartForDay(selectedDays.first);
        baseFin = getSlotEndForDay(selectedDays.first);
      }

      final saved = await _planningService.setPlanningRecurrent(patientId!, {
        'jours_semaine': encodedDays,
        'heure_debut': baseDebut,
        'heure_fin': baseFin,
        'employe_id': primaryEmpId,
        'employe_ids': selectedEmployeeIds.toList(),
        'mode_generation': modeGen,
        'horizon_jours': horizonDays,
      });

      if (isAuto) {
        totalCreated = saved.generatedCount;
        allConflicts.addAll(saved.conflicts);
      } else if (generateNowOnManual.value) {
        final now = DateTime.now();
        final todayStr = now.toIso8601String().split('T').first;
        final finStr = now
            .add(const Duration(days: horizonDays))
            .toIso8601String()
            .split('T')
            .first;
        final res = await _planningService.genererSeances(
          patientId!,
          dateDebut: todayStr,
          dateFin: finStr,
        );
        totalCreated = res['created'] as int? ?? 0;
        final conf = res['conflicts'] as List<dynamic>?;
        if (conf != null && conf.isNotEmpty) {
          allConflicts.addAll(conf);
        }
      } else if (saved.conflicts.isNotEmpty) {
        allConflicts.addAll(saved.conflicts);
      }

      AppCacheManager.invalidate(CacheKeys.patientPlanning(patientId));
      AppCacheManager.invalidateTag(CacheTags.seances);
      AppCacheManager.invalidateTag(CacheTags.patients);
      AppCacheManager.invalidateTag(CacheTags.dashboard);

      try {
        if (Get.isRegistered<AgendaController>()) {
          Get.find<AgendaController>().loadAgenda(forceRefresh: true);
        }
      } catch (_) {}
      try {
        if (Get.isRegistered<AccueilController>()) {
          Get.find<AccueilController>().loadDashboard(forceRefresh: true);
        }
      } catch (_) {}

      status.value = 'success';
      Get.back(result: true);

      if (allConflicts.isNotEmpty) {
        ConflictDialog.showBatchConflicts(
          createdCount: totalCreated,
          conflicts: allConflicts,
        );
      } else {
        final msg = isAuto
            ? '$totalCreated ${'séance(s) créée(s) — Créneaux automatiques activés (4 semaines).'.tr}'
            : (generateNowOnManual.value
                ? '$totalCreated ${'séance(s) créée(s) en mode manuel (sans renouvellement auto).'.tr}'
                : 'Planning récurrent enregistré (créneaux automatiques désactivés).'.tr);
        Get.snackbar(
          'Succès'.tr,
          msg,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      String errorMsg = e.toString();
      int? statusCode;
      if (e is DioException) {
        statusCode = e.response?.statusCode;
        final detail =
            e.response?.data is Map ? e.response?.data['detail'] : null;
        if (detail is String && detail.isNotEmpty) {
          errorMsg = detail;
        } else if (e.message != null && e.message!.isNotEmpty) {
          errorMsg = e.message!;
        }
      }
      status.value = 'success';
      if (statusCode == 409 || errorMsg.contains('Conflit')) {
        ConflictDialog.show(
          title: 'Créneau indisponible'.tr,
          message: errorMsg,
        );
      } else {
        errorMessage.value = errorMsg;
        Get.snackbar(
          'Erreur'.tr,
          'Impossible d\'enregistrer le planning : $errorMsg',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    }
  }
}
