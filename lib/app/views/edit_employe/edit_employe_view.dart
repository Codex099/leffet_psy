import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../controllers/edit_employe_controller.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/clinical_decorations.dart';
import '../../widgets/creative_app_bar.dart';
import '../../widgets/ios_card.dart';
import '../../widgets/ios_segmented_control.dart';
import '../../widgets/state_placeholder.dart';

class EditEmployeView extends StatefulWidget {
 const EditEmployeView({super.key});

  @override
  State<EditEmployeView> createState() => _EditEmployeViewState();
}

class _EditEmployeViewState extends State<EditEmployeView> {
  final controller = Get.find<EditEmployeController>();

  late final TextEditingController _prenomCtrl;
  late final TextEditingController _nomCtrl;
  late final TextEditingController _telCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _passwordCtrl;

  @override
  void initState() {
    super.initState();
    _prenomCtrl = TextEditingController(text: controller.prenom.value);
    _nomCtrl = TextEditingController(text: controller.nom.value);
    _telCtrl = TextEditingController(text: controller.telephone.value);
    _usernameCtrl = TextEditingController(text: controller.username.value);
    _passwordCtrl = TextEditingController(text: controller.password.value);

    // Écouter les mises à jour asynchrones du contrôleur
    ever(controller.prenom, (v) {
      if (_prenomCtrl.text != v) _prenomCtrl.text = v;
    });
    ever(controller.nom, (v) {
      if (_nomCtrl.text != v) _nomCtrl.text = v;
    });
    ever(controller.telephone, (v) {
      if (_telCtrl.text != v) _telCtrl.text = v;
    });
    ever(controller.username, (v) {
      if (_usernameCtrl.text != v) _usernameCtrl.text = v;
    });
  }

  @override
  void dispose() {
    _prenomCtrl.dispose();
    _nomCtrl.dispose();
    _telCtrl.dispose();
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isEditMode = controller.employeId != null;

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      extendBodyBehindAppBar: true,
      appBar: CreativeAppBar(
        title: isEditMode ? 'Modifier l\'employé'.tr : 'Nouvel employé'.tr,
       subtitle: 'Équipe Clinique'.tr,
       showBackButton: true,
      ),
      body: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 76.0),
        child: Obx(() {
          if (controller.status.value == 'loading' &&
             isEditMode &&
              controller.nom.value.isEmpty) {
            return StatePlaceholder.loading(
              message: 'Chargement des données de l\'employé...'.tr,
           );
          }
          if (controller.status.value == 'error') {
           return StatePlaceholder.error(
              message: controller.errorMessage.value,
              onAction: () => controller.onInit(),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Rôle Segmented Control iOS ──
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Text(
                    'RÔLE DE L\'EMPLOYÉ'.tr,
                   style: AppTextStyles.iosCaption2,
                  ),
                ),
                Obx(
                  () => IosSegmentedControl<String>(
                    segments: const {
                      'psychologue': 'Psychologue',
                     'educatrice': 'Éducatrice',
                     'admin': 'Admin',
                   },
                    selectedValue: controller.role.value,
                    onValueChanged: (r) => controller.role.value = r,
                  ),
                ),
                Obx(() => _buildRoleRestrictionsBox(controller.role.value)),
                const SizedBox(height: 12),

                // ── Informations personnelles ──
                IosCard(
                  title: 'Identité & Contact'.tr,
                 children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          AppTextField(
                            label: 'Prénom *'.tr,
                           hintText: 'Ex. Camille'.tr,
                           controller: _prenomCtrl,
                            onChanged: (v) => controller.prenom.value = v,
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            label: 'Nom *'.tr,
                           hintText: 'Ex. Moreau'.tr,
                           controller: _nomCtrl,
                            onChanged: (v) => controller.nom.value = v,
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            label: 'Téléphone *'.tr,
                            hintText: '0612345678 ou 0550123456',
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
                            ],
                            controller: _telCtrl,
                            onChanged: (v) => controller.telephone.value = v,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // ── Identifiants de connexion ──
                IosCard(
                  title: 'Identifiants de connexion'.tr,
                 subtitle: isEditMode
                      ? 'Laissez le mot de passe vide pour ne pas le changer.'.tr
                     : 'Mot de passe initial requis'.tr,
                 children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          AppTextField(
                            label: 'Nom d\'utilisateur (login) *'.tr,
                           hintText: 'c.moreau'.tr,
                           controller: _usernameCtrl,
                            onChanged: (v) => controller.username.value = v,
                          ),
                          const SizedBox(height: 14),
                          AppTextField(
                            label: isEditMode
                                ? 'Nouveau mot de passe (optionnel)'.tr
                               : 'Mot de passe initial *'.tr,
                           hintText: '••••••••',
                           obscureText: true,
                            controller: _passwordCtrl,
                            onChanged: (v) => controller.password.value = v,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // ── Permissions & Droits ──
                IosCard(
                  title: 'Permissions'.tr,
                  subtitle: 'Gestion des droits accordés à cet employé'.tr,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.assignment_turned_in_outlined,
                                color: AppColors.primary, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Créer et assigner des tâches'.tr,
                                  style: AppTextStyles.bodyMedium
                                      .copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Permet de créer des tâches pour d\'autres employés'.tr,
                                  style: AppTextStyles.bodySmall
                                      .copyWith(color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          Obx(
                            () => CupertinoSwitch(
                              activeTrackColor: AppColors.primary,
                              value: controller.role.value == 'admin'
                                  ? true
                                  : controller.peutCreerTaches.value,
                              onChanged: controller.role.value == 'admin'
                                  ? null
                                  : (val) => controller.peutCreerTaches.value = val,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // ── Patients Assignés ──
                IosCard(
                  title: 'Patients Assignés'.tr,
                 subtitle:
                      'Sélectionnez les patients que cet employé peut suivre'.tr,
                 children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isEditMode) ...[
                            BouncyTap(
                              onTap: () => Get.toNamed(
                                AppRoutes.employeVisibilitePatients,
                                arguments: controller.employeId,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppColors.primary.withValues(alpha: 0.25),
                                    width: 0.8,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.visibility_rounded,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Gérer la visibilité détaillée (Visibles / Masqués)'.tr,
                                        style: AppTextStyles.iosCaption1.copyWith(
                                          color: AppColors.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 16,
                                      color: AppColors.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          if (controller.allPatients.isEmpty)
                            Text(
                              'Aucun patient disponible.'.tr,
                             style: AppTextStyles.iosFootnote,
                            )
                          else
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: controller.allPatients.map((p) {
                                final isSelected = controller.selectedPatientIds
                                    .contains(p.id);
                                return FilterChip(
                                  selected: isSelected,
                                  label: Text('${p.prenom} ${p.nom}'),
                                 selectedColor: AppColors.primary.withValues(
                                    alpha: 0.15,
                                  ),
                                  checkmarkColor: AppColors.primary,
                                  labelStyle: TextStyle(
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.textPrimary,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                  onSelected: (_) =>
                                      controller.togglePatient(p.id),
                                );
                              }).toList(),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),

                // ── Bouton Enregistrer ──
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  child: AppButton(
                    label: isEditMode
                        ? 'Enregistrer les modifications'.tr
                       : 'Créer l\'employé'.tr,
                    icon: Icons.check_circle_outline_rounded,
                    onPressed: () => controller.saveEmployee(),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildRoleRestrictionsBox(String role) {
    final normalized = role.toLowerCase();
    final isAdminRole = normalized == 'admin';

    final List<String> restrictions;
    if (isAdminRole) {
      restrictions = [
        'Accès complet à tous les dossiers, employés et paramètres du cabinet.'.tr,
        'Suppression directe via l\'Assistant IA bloquée par sécurité.'.tr,
      ];
    } else if (normalized == 'psychologue') {
      restrictions = [
        'Créer ou supprimer des dossiers patients'.tr,
        'Gérer les comptes employés ou les droits d\'accès'.tr,
        'Consulter les dossiers patients non assignés'.tr,
        'Voir les séances des autres praticiens'.tr,
      ];
    } else {
      restrictions = [
        'Créer ou supprimer des dossiers patients'.tr,
        'Gérer les comptes employés ou les droits d\'accès'.tr,
        'Créer ou modifier des plans thérapeutiques'.tr,
        'Changer le statut actif/inactif d\'un patient'.tr,
        'Consulter les dossiers patients non assignés'.tr,
        'Voir les séances des autres praticiens'.tr,
      ];
    }

    final accentColor = isAdminRole ? AppColors.success : AppColors.error;
    final bgColor = isAdminRole
        ? AppColors.success.withValues(alpha: 0.08)
        : AppColors.error.withValues(alpha: 0.06);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.25),
          width: 0.9,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isAdminRole
                    ? Icons.verified_user_rounded
                    : Icons.block_rounded,
                size: 16,
                color: accentColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAdminRole
                      ? 'Droits administrateur'.tr
                      : 'Actions non autorisées pour ce rôle'.tr,
                  style: AppTextStyles.iosCaption1.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...restrictions.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Icon(
                      isAdminRole
                          ? Icons.check_rounded
                          : Icons.close_rounded,
                      size: 13,
                      color: accentColor,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item,
                      style: AppTextStyles.iosFootnote.copyWith(
                        color: AppColors.textPrimary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

