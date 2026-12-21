import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/historique_seances_patient_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/creative_app_bar.dart';
import '../../widgets/state_placeholder.dart';
import '../../models/seance_model.dart';
import '../../routes/app_routes.dart';
import '../../utils/time_utils.dart';

class HistoriqueSeancesPatientView
   extends GetView<HistoriqueSeancesPatientController> {
  const HistoriqueSeancesPatientView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      extendBodyBehindAppBar: true,
      appBar: CreativeAppBar(
        title: 'Historique des Séances'.tr,
       subtitle: 'Consultations & Bilans'.tr,
       showBackButton: true,
      ),
      body: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 76.0),
        child: Column(
        children: [
          // Filter tabs
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _buildFilterChip('Tous', 'tous'),
               const SizedBox(width: 8),
                _buildFilterChip('Individuelles', 'individuel'),
               const SizedBox(width: 8),
                _buildFilterChip('Groupe'.tr, 'groupe'),
             ],
            ),
          ),

          // Content
          Expanded(
            child: Obx(() {
              if (controller.status.value == 'loading') {
               return const StatePlaceholder(
                  type: StatePlaceholderType.loading,
                );
              }
              if (controller.status.value == 'error') {
               return StatePlaceholder.error(
                  message: controller.errorMessage.value,
                  onAction: () => controller.loadHistorique(),
                );
              }

              final showIndividuel =
                  controller.activeFilter.value != 'groupe';
              final showGroupe =
                  controller.activeFilter.value != 'individuel';

              final hasContent =
                  (showIndividuel &&
                      controller.seancesIndividuelles.isNotEmpty) ||
                  (showGroupe && controller.seancesGroupe.isNotEmpty);

              if (!hasContent) {
                return const StatePlaceholder(
                  type: StatePlaceholderType.empty,
                  message: 'Aucune séance dans l\'historique.',
                );
              }

              return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Individual sessions
                    if (showIndividuel &&
                        controller.seancesIndividuelles.isNotEmpty) ...[
                      _buildSectionHeader(
                        'Séances individuelles'.tr,
                       Icons.calendar_month_rounded,
                      ),
                      const SizedBox(height: 8),
                      ...controller.seancesIndividuelles.map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _buildIndividuelCard(s),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Group sessions
                    if (showGroupe && controller.seancesGroupe.isNotEmpty) ...[
                      _buildSectionHeader(
                        'Séances de groupe',
                       Icons.groups_rounded,
                      ),
                      const SizedBox(height: 8),
                      ...controller.seancesGroupe.map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _buildGroupeCard(s),
                        ),
                      ),
                    ],
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String type) {
    return Obx(() {
      final isSelected = controller.activeFilter.value == type;
      return GestureDetector(
        onTap: () => controller.setFilter(type),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : AppColors.fieldBackground,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: isSelected ? Colors.white : AppColors.textPrimary,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
      );
    });
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(title, style: AppTextStyles.sectionTitle)),
      ],
    );
  }

  Widget _buildIndividuelCard(SeanceModel s) {
    final date = s.date;
    final heureDebut = TimeUtils.formatShortTime(s.heureDebut);
    final heureFin = TimeUtils.formatShortTime(s.heureFin);
    final statut = s.statut;

    Color statutColor;
    IconData statutIcon;
    String statutLabel;
    switch (statut) {
      case 'faite':
       statutColor = AppColors.statusPresent;
        statutIcon = Icons.check_circle_rounded;
        statutLabel = 'Réalisée';
       break;
      case 'annulee':
       statutColor = AppColors.error;
        statutIcon = Icons.cancel_rounded;
        statutLabel = 'Annulée';
       break;
      default:
        statutColor = AppColors.primary;
        statutIcon = Icons.schedule_rounded;
        statutLabel = 'Planifiée';
   }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final res = await Get.toNamed(
            AppRoutes.compteRenduSpecialiste,
            arguments: {
              'seance_id': s.id,
              'is_groupe': false,
            },
          );
          if (res == true) controller.loadHistorique();
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: AppColors.cardShadow,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: statutColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(statutIcon, color: statutColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Séance individuelle'.tr,
                     style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$date  ·  $heureDebut - $heureFin',
                      style: AppTextStyles.bodySmall,
                    ),
                    if (s.statutPresence != null)
                      Text(
                        s.statutPresence == 'present'
                            ? 'Présent'.tr
                            : 'Absent'.tr,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: s.statutPresence == 'present'
                              ? AppColors.statusPresent
                              : AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statutColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statutLabel,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: statutColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGroupeCard(Map<String, dynamic> s) {
    final date = s['date'] as String? ?? '';
   final heureDebut = TimeUtils.formatShortTime(s['heure_debut'] as String? ?? '');
   final heureFin = TimeUtils.formatShortTime(s['heure_fin'] as String? ?? '');
   final statut = s['statut'] as String? ?? 'planifiee';
   final groupeNom =
        (s['groupe'] as Map<String, dynamic>?)?['nom'] as String? ?? 'Groupe'.tr;

   Color statutColor;
    String statutLabel;
    switch (statut) {
      case 'faite':
       statutColor = AppColors.statusPresent;
        statutLabel = 'Réalisée';
       break;
      case 'annulee':
       statutColor = AppColors.error;
        statutLabel = 'Annulée';
       break;
      default:
        statutColor = AppColors.primary;
        statutLabel = 'Planifiée';
   }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final res = await Get.toNamed(
            AppRoutes.compteRenduSpecialiste,
            arguments: {
              'seance_id': s['id'],
              'is_groupe': true,
            },
          );
          if (res == true) controller.loadHistorique();
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: AppColors.cardShadow,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.groups_rounded,
                  color: AppColors.secondary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      groupeNom,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$date  ·  $heureDebut — $heureFin',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statutColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statutLabel,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: statutColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
