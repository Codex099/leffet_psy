import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/creation_seance_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_button.dart';
import '../../widgets/creative_app_bar.dart';
import '../../widgets/ios_card.dart';
import '../../widgets/ios_segmented_control.dart';
import '../../widgets/searchable_picker.dart';
import '../../utils/time_utils.dart';
import '../../widgets/state_placeholder.dart';
import '../../widgets/app_date_picker.dart';

class CreationSeanceView extends GetView<CreationSeanceController> {
 const CreationSeanceView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      extendBodyBehindAppBar: true,
      appBar: CreativeAppBar(
        title: 'Planifier une séance'.tr,
        subtitle: 'Consultation Clinique'.tr,
        showBackButton: true,
      ),
      body: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 76.0),
        child: Obx(() {
        if (controller.status.value == 'loading' &&
            controller.patients.isEmpty) {
          return StatePlaceholder.loading(
            message: 'Chargement des options de séance...',
          );
        }
        if (controller.status.value == 'error') {
          return StatePlaceholder.error(
            message: controller.errorMessage.value,
            onAction: () => controller.loadOptions(),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.only(top: 12, bottom: 60),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Type de séance (Segmented Control iOS) ──
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Text(
                  'TYPE DE SÉANCE'.tr,
                  style: AppTextStyles.iosCaption2,
                ),
              ),
                Obx(
                  () => IosSegmentedControl<String>(
                    segments: const {
                      'individuelle': 'Individuelle',
                     'groupe': 'Collectif (Groupe)',
                   },
                    selectedValue: controller.typeSeance.value,
                    onValueChanged: (t) => controller.typeSeance.value = t,
                  ),
                ),
                const SizedBox(height: 12),

                // ── Bénéficiaire (Patient ou Groupe) ──
                Obx(() {
                  final isIndiv = controller.typeSeance.value == 'individuelle';
                 return IosCard(
                    title: isIndiv ? 'Patient' : 'Groupe Clinique',
                   subtitle: isIndiv
                        ? 'Recherchez et sélectionnez le patient suivi'
                       : 'Recherchez et sélectionnez le groupe concerné',
                   children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: isIndiv
                            ? _buildPatientPicker()
                            : _buildGroupePicker(),
                      ),
                    ],
                  );
                }),

                // ── Date et Horaires ──
                Obx(
                  () => IosCard(
                    title: 'Date & Horaires'.tr,
                    children: [
                      IosCardTile(
                        leading: const Icon(
                          Icons.calendar_today_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        title: 'Date de la séance'.tr,
                        subtitle: controller.date.value.isEmpty
                            ? 'Sélectionner'
                            : controller.date.value,
                        showChevron: true,
                        onTap: () => _pickDate(context),
                      ),
                      IosCardTile(
                        leading: const Icon(
                          Icons.access_time_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        title: 'Horaire de début'.tr,
                        subtitle: controller.heureDebut.value,
                        showChevron: true,
                        onTap: () => _pickTime(context, isStart: true),
                      ),
                      IosCardTile(
                        leading: const Icon(
                          Icons.timer_outlined,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        title: 'Horaire de fin'.tr,
                        subtitle: controller.heureFin.value,
                        showChevron: true,
                        onTap: () => _pickTime(context, isStart: false),
                      ),
                    ],
                  ),
                ),

                // ── Psychologues / Praticiens assignés ──
                IosCard(
                  title: 'Praticiens Responsables'.tr,
                 subtitle:
                      'Sélectionnez un ou plusieurs professionnels avec recherche instantanée'.tr,
                 children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Obx(() {
                        if (controller.employees.isEmpty) {
                          return Text(
                            'Aucun praticien disponible.'.tr,
                           style: AppTextStyles.iosFootnote,
                          );
                        }
                        return SearchablePickerField<dynamic>(
                          label: 'Praticiens Assignés'.tr,
                         hintText:
                              'Rechercher et sélectionner les praticiens...'.tr,
                         title: 'Sélectionner les Praticiens'.tr,
                         isMultiSelect: true,
                          leadingIcon: Icons.badge_outlined,
                          selectedValues: controller.selectedEmployeeIds
                              .toList(),
                          items: controller.employees.map((emp) {
                            return SearchableItem<dynamic>(
                              value: emp.id,
                              label: emp.fullName,
                              subtitle: emp.roleLabel,
                              initials: emp.initials,
                            );
                          }).toList(),
                          onMultiChanged: (vals) {
                            controller.selectedEmployeeIds.assignAll(vals);
                          },
                        );
                      }),
                    ),
                  ],
                ),

                // ── Bouton de confirmation ──
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  child: AppButton(
                    label: 'Planifier la séance'.tr,
                   icon: Icons.event_available_rounded,
                    onPressed: () => controller.createSeance(),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildPatientPicker() {
    if (controller.patients.isEmpty) {
      return Text(
        'Aucun patient actif disponible.'.tr,
       style: AppTextStyles.iosFootnote,
      );
    }
    return SearchablePickerField<dynamic>(
      label: 'Patient concerné *'.tr,
     hintText: 'Rechercher un patient par nom ou prénom...'.tr,
     title: 'Sélectionner un patient'.tr,
     leadingIcon: Icons.person_search_rounded,
      selectedValue: controller.selectedPatientId.value,
      items: controller.patients.map((p) {
        return SearchableItem<dynamic>(
          value: p.id,
          label: p.fullName,
          subtitle:
              '${p.ageFormatted != null ? "${p.ageFormatted} \u200E•\u200E " : (p.age != null ? "${p.age} ${'ans'.tr} \u200E•\u200E " : "")}${p.sexeLabel.isNotEmpty ? p.sexeLabel : (p.isFille ? "Fille".tr : "Garçon".tr)}',
         initials: p.initials,
        );
      }).toList(),
      onSingleChanged: (val) {
        if (val != null) controller.selectedPatientId.value = val;
      },
    );
  }

  Widget _buildGroupePicker() {
    if (controller.groupes.isEmpty) {
      return Text('Aucun groupe disponible.'.tr, style: AppTextStyles.iosFootnote);
   }
    return SearchablePickerField<dynamic>(
      label: 'Groupe concerné *'.tr,
     hintText: 'Rechercher un groupe thérapeutique...'.tr,
     title: 'Sélectionner un groupe'.tr,
     leadingIcon: Icons.groups_rounded,
      selectedValue: controller.selectedGroupeId.value,
      items: controller.groupes.map((g) {
        return SearchableItem<dynamic>(
          value: g.id,
          label: g.nom,
          subtitle: '${g.typeLabel.tr} • ${g.membresCount} ${'membre(s)'.tr}',
         initials: g.initials,
        );
      }).toList(),
      onSingleChanged: (val) {
        if (val != null) controller.selectedGroupeId.value = val;
      },
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final initial = DateTime.tryParse(controller.date.value) ?? DateTime.now();
    final picked = await AppDatePicker.showWheelPicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      title: 'Date de la séance'.tr,
    );
    if (picked != null) {
      controller.date.value =
          "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
    }
  }

  Future<void> _pickTime(BuildContext context, {required bool isStart}) async {
    final currentStr = isStart
        ? controller.heureDebut.value
        : controller.heureFin.value;
    final initialTime = TimeUtils.parseTimeOfDay(currentStr);

    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (picked != null) {
      final formatted = TimeUtils.formatTimeOfDay(picked);
      if (isStart) {
        controller.heureDebut.value = formatted;
        // Ajuster automatiquement l'heure de fin si nécessaire
        controller.heureFin.value = TimeUtils.ajusterHeureFin(
          formatted,
          controller.heureFin.value,
        );
      } else {
        if (!TimeUtils.isHeureApres(controller.heureDebut.value, formatted)) {
          Get.snackbar(
            'Horaires non valides'.tr,
            '${"L'heure de fin doit être postérieure à l'heure de début".tr} (${controller.heureDebut.value}).',
            snackPosition: SnackPosition.BOTTOM,
          );
          controller.heureFin.value =
              TimeUtils.ajouterMinutes(controller.heureDebut.value);
        } else {
          controller.heureFin.value = formatted;
        }
      }
    }
  }
}
