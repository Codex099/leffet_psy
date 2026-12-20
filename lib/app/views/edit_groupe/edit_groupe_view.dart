import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/edit_groupe_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/json_utils.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/creative_app_bar.dart';
import '../../widgets/searchable_picker.dart';
import '../../widgets/app_section_header.dart';

class EditGroupeView extends StatefulWidget {
 const EditGroupeView({super.key});

  @override
  State<EditGroupeView> createState() => _EditGroupeViewState();
}

class _EditGroupeViewState extends State<EditGroupeView> {
  final controller = Get.find<EditGroupeController>();
  late final TextEditingController _nomCtrl;
  late final TextEditingController _descCtrl;

  @override
  void initState() {
    super.initState();
    _nomCtrl = TextEditingController(text: controller.nom.value);
    _descCtrl = TextEditingController(text: controller.description.value);

    ever(controller.nom, (v) {
      if (_nomCtrl.text != v) _nomCtrl.text = v;
    });
    ever(controller.description, (v) {
      if (_descCtrl.text != v) _descCtrl.text = v;
    });
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isEditMode = controller.groupeId != null;

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      extendBodyBehindAppBar: true,
      appBar: CreativeAppBar(
        title: isEditMode ? 'Modifier le Groupe'.tr : 'Nouveau Groupe'.tr,
       subtitle: 'Atelier Thérapeutique'.tr,
       showBackButton: true,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16.0,
          MediaQuery.paddingOf(context).top + 84.0,
          16.0,
          12.0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
              // ── Infos générales ──
              _card(
                children: [
                  SectionHeader(
                    title: 'Informations générales'.tr,
                   padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                  ),

                  Text(
                    'Nom et description du groupe'.tr,
                   style: AppTextStyles.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Nom du groupe *'.tr,
                   hintText: 'Ex: Groupe Compétences sociales'.tr,
                   controller: _nomCtrl,
                    onChanged: (v) => controller.nom.value = v,
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Description'.tr,
                   hintText: 'Description du groupe...'.tr,
                   maxLines: 3,
                    controller: _descCtrl,
                    onChanged: (v) => controller.description.value = v,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── Planning récurrent multi-créneaux ──
              _card(
                children: [
                  SectionHeader(
                    title: 'Planning récurrent'.tr,
                   icon: Icons.calendar_month_outlined,
                    padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Sélectionnez le type d\'horaires et les jours de tenue du groupe.'.tr,
                   style: AppTextStyles.bodySmall,
                  ),
                  const SizedBox(height: 14),

                  // Sélecteur Mode Fixe vs Ponctuel (par jour)
                  Obx(
                    () => Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.fieldBackground,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => controller.setModeCreneaux('fixe'),
                             child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: controller.modeCreneaux.value == 'fixe'
                                     ? AppColors.primary
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Center(
                                  child: Text(
                                    'Horaires Fixes'.tr,
                                   style: AppTextStyles.iosCaption1.copyWith(
                                      color:
                                          controller.modeCreneaux.value ==
                                              'fixe'
                                         ? Colors.white
                                          : AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: GestureDetector(
                              onTap: () =>
                                  controller.setModeCreneaux('ponctuel'),
                             child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      controller.modeCreneaux.value ==
                                          'ponctuel'
                                     ? AppColors.primary
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Center(
                                  child: Text(
                                    'Ponctuel / Par Jour'.tr,
                                   style: AppTextStyles.iosCaption1.copyWith(
                                      color:
                                          controller.modeCreneaux.value ==
                                              'ponctuel'
                                         ? Colors.white
                                          : AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Chips jours de la semaine
                  Text(
                    'Jours de la semaine'.tr,
                   style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Obx(
                    () => Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(
                        EditGroupeController.allDays.length,
                        (i) => _buildDayChip(
                          EditGroupeController.allDays[i],
                          EditGroupeController.allDayLabels[i],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Affichage selon le mode (Fixe vs Ponctuel)
                  Obx(() {
                    if (controller.daySlots.isEmpty) {
                      return const SizedBox.shrink();
                    }

                    if (controller.modeCreneaux.value == 'fixe') {
                     // Mode Fixe : Heure début et fin uniques pour tous les jours
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.fieldBackground,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Horaires communs pour tous les jours sélectionnés'.tr,
                             style: AppTextStyles.bodySmall.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _timePicker(
                                    context,
                                    label: 'Début'.tr,
                                   value: controller.globalHeureDebut.value,
                                    onPicked: (v) =>
                                        controller.updateGlobalStart(v),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _timePicker(
                                    context,
                                    label: 'Fin'.tr,
                                   value: controller.globalHeureFin.value,
                                    onPicked: (v) =>
                                        controller.updateGlobalEnd(v),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }

                    // Mode Ponctuel / Par Jour : Créneaux indépendants par jour
                    final activeDays = EditGroupeController.allDays
                        .where((d) => controller.isDayActive(d))
                        .toList();
                    return Column(
                      children: activeDays.map((day) {
                        final label =
                            EditGroupeController
                                .allDayLabels[EditGroupeController.allDays
                                .indexOf(day)];
                        final slots = controller.slotsForDay(day);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.fieldBackground,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    label,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () =>
                                        controller.addSlotForDay(day),
                                    icon: const Icon(Icons.add, size: 16),
                                    label: Text('Créneau'.tr),
                                   style: TextButton.styleFrom(
                                      foregroundColor: AppColors.primary,
                                      padding: EdgeInsets.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ...slots.map(
                                (slot) => _buildSlotRow(context, slot),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 16),

              // ── Employés assignés (SearchablePickerField multi-sélection) ──
              _card(
                children: [
                  SectionHeader(
                    title: 'Professionnels assignés'.tr,
                   icon: Icons.badge_outlined,
                    padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Sélectionnez les intervenants avec recherche instantanée'.tr,
                   style: AppTextStyles.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Obx(() {
                    if (controller.employeesStatus.value == 'loading') {
                     return const SizedBox(
                        height: 60,
                        child: Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    }
                    if (controller.availableEmployees.isEmpty) {
                      return Text(
                        'Aucun professionnel disponible'.tr,
                       style: AppTextStyles.bodySmall,
                      );
                    }
                    return SearchablePickerField<dynamic>(
                      label: 'Intervenants'.tr,
                     hintText: 'Rechercher et assigner des professionnels...'.tr,
                     title: 'Intervenants du Groupe'.tr,
                     isMultiSelect: true,
                      leadingIcon: Icons.badge_outlined,
                      selectedValues: controller.selectedEmployeeIds.toList(),
                      items: controller.availableEmployees.map((emp) {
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
                ],
              ),
              const SizedBox(height: 16),

              // ── Patients inscrits (US-M22) ──
              _card(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: SectionHeader(
                          title: 'Patients inscrits'.tr,
                         icon: Icons.people_outline,
                          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _showPatientPickerSheet(context),
                        icon: const Icon(
                          Icons.person_add_alt_outlined,
                          size: 16,
                        ),
                        label: Text('Ajouter'.tr),
                     ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Obx(() {
                    if (controller.groupePatients.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            'Aucun patient dans ce groupe.'.tr,
                           style: AppTextStyles.bodySmall,
                          ),
                        ),
                      );
                    }
                    return Column(
                      children: controller.groupePatients.map((p) {
                        final name = '${p['prenom'] ?? ''} ${p['nom'] ?? ''}'
                           .trim();
                        final id = parseId(p['id'] ?? p['patient_id']);
                       return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.fieldBackground,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const CircleAvatar(
                                  radius: 16,
                                  backgroundColor: AppColors.secondaryLight,
                                  child: Icon(Icons.person, size: 16),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    name.isEmpty ? 'Patient #$id' : name,
                                   style: AppTextStyles.bodyMedium.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (controller.groupeId != null)
                                  IconButton(
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      color: AppColors.error,
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        controller.removePatientFromGroupe(id),
                                    tooltip: 'Retirer du groupe'.tr,
                                 ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 24),

              // ── Bouton Save ──
              Obx(
                () => AppButton(
                  label: controller.status.value == 'loading'
                     ? 'Enregistrement...'.tr
                     : isEditMode
                      ? 'Mettre à jour le groupe'.tr
                     : 'Créer le groupe'.tr,
                 isLoading: controller.status.value == 'loading',
                 onPressed: controller.status.value == 'loading'
                     ? null
                      : () => controller.saveGroupe(),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
    );
  }

  // ── Widgets helpers ──

  Widget _card({required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildDayChip(String value, String label) {
    final isSelected = controller.isDayActive(value);
    return InkWell(
      onTap: () => controller.toggleDay(value),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.fieldBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.badge.copyWith(
            color: isSelected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  /// Ligne d'un créneau avec heure début, fin, et bouton supprimer
  Widget _buildSlotRow(BuildContext context, DaySlot slot) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: _timePicker(
              context,
              label: 'Début'.tr,
             value: slot.heureDebut,
              onPicked: (v) => controller.updateSlotStart(slot, v),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _timePicker(
              context,
              label: 'Fin'.tr,
             value: slot.heureFin,
              onPicked: (v) => controller.updateSlotEnd(slot, v),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            icon: const Icon(
              Icons.delete_outline,
              color: AppColors.error,
              size: 20,
            ),
            onPressed: () => controller.removeSlot(slot),
            tooltip: 'Supprimer ce créneau'.tr,
         ),
        ],
      ),
    );
  }

  Widget _timePicker(
    BuildContext context, {
    required String label,
    required String value,
    required ValueChanged<String> onPicked,
  }) {
    final parts = value.split(':');
   final initial = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 9,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
   );
    return InkWell(
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: initial,
          builder: (ctx, child) => MediaQuery(
            data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          ),
        );
        if (picked != null) {
          onPicked(
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}',
         );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.fieldLabel.copyWith(fontSize: 10),
                ),
                const SizedBox(height: 2),
                Text(value, style: AppTextStyles.bodyMedium),
              ],
            ),
            const Icon(
              Icons.access_time_rounded,
              size: 18,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }

  void _showPatientPickerSheet(BuildContext context) {
    final unassigned = controller.allPatients
        .where((p) => !controller.isPatientInGroupe(p.id))
        .toList();
    if (unassigned.isEmpty) {
      Get.snackbar(
        'Info',
       'Tous les patients actifs sont déjà  dans ce groupe.',
       snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    SearchablePicker.showMulti<dynamic>(
      context: context,
      title: 'Ajouter des patients au groupe'.tr,
     items: unassigned
          .map(
            (p) => SearchableItem<dynamic>(
              value: p.id,
              label: p.fullName,
              subtitle:
                  '${p.ageFormatted != null ? "${p.ageFormatted} \u200E•\u200E " : (p.age != null ? "${p.age} ${'ans'.tr} \u200E•\u200E " : "")}${p.sexeLabel.isNotEmpty ? p.sexeLabel : (p.isFille ? "Fille".tr : "Garçon".tr)}',
              initials: p.initials,
            ),
          )
          .toList(),
      initialSelected: [],
      onConfirm: (selectedPatientIds) {
        if (selectedPatientIds.isNotEmpty) {
          controller.addPatientsToGroupe(selectedPatientIds);
        }
      },
    );
  }
}
