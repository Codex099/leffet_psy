import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/dossier_medical_model.dart';
import '../services/cache_manager.dart';
import '../services/patient_service.dart';
import '../utils/error_translator.dart';
import '../utils/json_utils.dart';
import '../widgets/app_date_picker.dart';

class DossierMedicalController extends GetxController {
 final PatientService _patientService = PatientService();

  final Rx<DossierMedicalModel?> dossier = Rx<DossierMedicalModel?>(null);
  final RxString status = 'loading'.obs;
 final RxString errorMessage = ''.obs;
 final RxBool isEditing = false.obs;
  dynamic patientId;

  // Controllers pour les champs éditables
  final antecedentsController = TextEditingController();
  final medicamentsController = TextEditingController();
  final dateCasController = TextEditingController();
  final naissanceController = TextEditingController();
  final dateNaissanceController = TextEditingController();
  final nombreFreresSoeursController = TextEditingController();
  final rangFratrieController = TextEditingController();
  final devPsychomoteurController = TextEditingController();
  final compAuditifController = TextEditingController();
  final devLangagierController = TextEditingController();
  final adaptationSocialeController = TextEditingController();
  final autonomieController = TextEditingController();
  final aspectSanitaireController = TextEditingController();
  final stadeScolarisationController = TextEditingController();

  static const _cacheDuration = Duration(minutes: 5);

  @override
  void onInit() {
    super.onInit();
    patientId = extractIdParam(Get.arguments, Get.parameters);
    if (patientId == null) {
      status.value = 'error';
     errorMessage.value = 'Identifiant du patient non spécifié.';
   } else {
      _loadFromCache();
      loadDossier();
    }
  }

  @override
  void onClose() {
    antecedentsController.dispose();
    medicamentsController.dispose();
    dateCasController.dispose();
    naissanceController.dispose();
    dateNaissanceController.dispose();
    nombreFreresSoeursController.dispose();
    rangFratrieController.dispose();
    devPsychomoteurController.dispose();
    compAuditifController.dispose();
    devLangagierController.dispose();
    adaptationSocialeController.dispose();
    autonomieController.dispose();
    aspectSanitaireController.dispose();
    stadeScolarisationController.dispose();
    super.onClose();
  }

  void _loadFromCache() {
    if (patientId == null) return;
    final cached = AppCacheManager.get<DossierMedicalModel>(CacheKeys.patientDossier(patientId));
    if (cached != null) {
      dossier.value = cached;
      _fillControllers();
      status.value = 'success';
   }
  }

  Future<void> loadDossier({bool forceRefresh = false}) async {
    if (patientId == null) return;
    final cacheKey = CacheKeys.patientDossier(patientId);

    if (AppCacheManager.isFresh(cacheKey) && !forceRefresh && dossier.value != null) {
      return;
    }

    if (dossier.value == null) {
      status.value = 'loading';
   }

    try {
      final results = await Future.wait([
        _patientService.getDossierMedical(patientId!),
        _patientService.getPatient(patientId!).then<dynamic>((p) => p).catchError((_) => null),
      ]);
      final loaded = results[0] as DossierMedicalModel;
      final patient = results[1];

      // Compléter les champs démographiques depuis Patient s'ils sont absents du dossier
      final merged = DossierMedicalModel(
        id: loaded.id,
        patientId: loaded.patientId,
        antecedentsMedicaux: loaded.antecedentsMedicaux,
        medicamentsPris: loaded.medicamentsPris,
        dateCas: loaded.dateCas,
        naissance: loaded.naissance,
        dateNaissance: loaded.dateNaissance ?? patient?.dateNaissance,
        nombreFreresSoeurs: loaded.nombreFreresSoeurs ?? patient?.nombreFreresSoeurs,
        rangFratrie: loaded.rangFratrie ?? patient?.ordreNaissance,
        developpementPsychomoteur: loaded.developpementPsychomoteur,
        comportementAuditif: loaded.comportementAuditif,
        developpementLangagier: loaded.developpementLangagier,
        adaptationSociale: loaded.adaptationSociale,
        autonomie: loaded.autonomie,
        aspectSanitaire: loaded.aspectSanitaire,
        stadeScolarisation: loaded.stadeScolarisation,
        misAJourPar: loaded.misAJourPar,
        dateMaj: loaded.dateMaj,
      );

      dossier.value = merged;
      _fillControllers();

      AppCacheManager.set<DossierMedicalModel>(
        cacheKey,
        merged,
        ttl: _cacheDuration,
        tags: {CacheTags.patients},
      );

      status.value = 'success';
   } on DioException catch (e) {
      // 404 = dossier pas encore créé → formulaire vide, pas d'erreur bloquante
      if (e.response?.statusCode == 404) {
        dossier.value = null;
        _clearControllers();
        status.value = 'success';
     } else {
        if (dossier.value == null) {
          errorMessage.value = e.message ?? e.toString();
          status.value = 'error';
       }
      }
    } catch (e) {
      if (dossier.value == null) {
        errorMessage.value = e.toString();
        status.value = 'error';
     }
    }
  }

  Future<void> refreshData() => loadDossier(forceRefresh: true);

  void _fillControllers() {
    antecedentsController.text = dossier.value?.antecedentsMedicaux ?? '';
   medicamentsController.text = dossier.value?.medicamentsPris ?? '';
   dateCasController.text = dossier.value?.dateCas ?? '';
   naissanceController.text = dossier.value?.naissance ?? '';
   dateNaissanceController.text = dossier.value?.dateNaissance ?? '';
   nombreFreresSoeursController.text = dossier.value?.nombreFreresSoeurs?.toString() ?? '';
   rangFratrieController.text = dossier.value?.rangFratrie?.toString() ?? '';
   devPsychomoteurController.text = dossier.value?.developpementPsychomoteur ?? '';
   compAuditifController.text = dossier.value?.comportementAuditif ?? '';
   devLangagierController.text = dossier.value?.developpementLangagier ?? '';
   adaptationSocialeController.text = dossier.value?.adaptationSociale ?? '';
   autonomieController.text = dossier.value?.autonomie ?? '';
   aspectSanitaireController.text = dossier.value?.aspectSanitaire ?? '';
   stadeScolarisationController.text = dossier.value?.stadeScolarisation ?? '';
 }

  void _clearControllers() {
    antecedentsController.clear();
    medicamentsController.clear();
    dateCasController.clear();
    naissanceController.clear();
    dateNaissanceController.clear();
    nombreFreresSoeursController.clear();
    rangFratrieController.clear();
    devPsychomoteurController.clear();
    compAuditifController.clear();
    devLangagierController.clear();
    adaptationSocialeController.clear();
    autonomieController.clear();
    aspectSanitaireController.clear();
    stadeScolarisationController.clear();
  }

  Future<void> saveDossier() async {
    if (patientId == null) return;
    try {
      status.value = 'loading';
      final cleanDateCas = normalizeArabicDigitsAndSeparators(dateCasController.text);
      final cleanDateNaiss = normalizeArabicDigitsAndSeparators(dateNaissanceController.text);
      final cleanFreres = normalizeArabicDigitsAndSeparators(nombreFreresSoeursController.text);
      final cleanRang = normalizeArabicDigitsAndSeparators(rangFratrieController.text);
      final freresVal = cleanFreres.isNotEmpty ? int.tryParse(cleanFreres) : null;
      final rangVal = cleanRang.isNotEmpty ? int.tryParse(cleanRang) : null;

      await Future.wait([
        _patientService.updateDossierMedical(patientId!, {
          'antecedents_medicaux': antecedentsController.text.isNotEmpty ? antecedentsController.text : null,
          'medicaments_pris': medicamentsController.text.isNotEmpty ? medicamentsController.text : null,
          'date_cas': cleanDateCas.isNotEmpty ? cleanDateCas : null,
          'naissance': naissanceController.text.isNotEmpty ? naissanceController.text : null,
          'date_naissance': cleanDateNaiss.isNotEmpty ? cleanDateNaiss : null,
          'nombre_freres_soeurs': freresVal,
          'rang_fratrie': rangVal,
          'developpement_psychomoteur': devPsychomoteurController.text.isNotEmpty ? devPsychomoteurController.text : null,
          'comportement_auditif': compAuditifController.text.isNotEmpty ? compAuditifController.text : null,
          'developpement_langagier': devLangagierController.text.isNotEmpty ? devLangagierController.text : null,
          'adaptation_sociale': adaptationSocialeController.text.isNotEmpty ? adaptationSocialeController.text : null,
          'autonomie': autonomieController.text.isNotEmpty ? autonomieController.text : null,
          'aspect_sanitaire': aspectSanitaireController.text.isNotEmpty ? aspectSanitaireController.text : null,
          'stade_scolarisation': stadeScolarisationController.text.isNotEmpty ? stadeScolarisationController.text : null,
        }),
        _patientService.updatePatient(patientId!, {
          if (cleanDateNaiss.isNotEmpty) 'date_naissance': cleanDateNaiss,
          'nombre_freres_soeurs': ?freresVal,
          'ordre_naissance': ?rangVal,
        }),
      ]);

      AppCacheManager.invalidate(CacheKeys.patientDossier(patientId));
      AppCacheManager.invalidate(CacheKeys.patientInfo(patientId));
      AppCacheManager.invalidateTag(CacheTags.patients);
      await loadDossier(forceRefresh: true);
      isEditing.value = false;
      Get.snackbar('Succès'.tr, 'Dossier médical mis à jour'.tr, snackPosition: SnackPosition.BOTTOM);
   } catch (e) {
      status.value = 'success';
      Get.snackbar(
        'Erreur'.tr,
        ErrorTranslator.translate(e),
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}