import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/patient_info_controller.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/clinical_decorations.dart';
import '../../widgets/patient_avatar.dart';
import '../../widgets/searchable_picker.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/state_placeholder.dart';
import '../../widgets/app_media_viewer.dart';
import '../../widgets/creative_app_bar.dart';
import '../../services/language_service.dart';
import '../../models/plan_therapeutique_model.dart';
import '../../utils/phone_utils.dart';

class PatientInfoView extends GetView<PatientInfoController> {
 const PatientInfoView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(76.0),
        child: Obx(
          () {
            LanguageService.currentLocale.value;
            final p = controller.patient.value;
            return CreativeAppBar(
              title: p != null ? '${p.prenom} ${p.nom}' : 'Dossier Patient'.tr,
              subtitle: 'Dossier Clinique'.tr,
              showBackButton: true,
              actions: [
                if (controller.isAdmin.value)
                  BouncyTap(
                    onTap: () async {
                      final res = await Get.toNamed(
                        AppRoutes.editPatient,
                        arguments: controller.patientId,
                      );
                      if (res == true) {
                        controller.loadPatientInfo();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(9),
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        gradient: AppColors.oceanGradient,
                        shape: BoxShape.circle,
                        boxShadow: AppColors.softShadow,
                      ),
                      child: const Icon(
                        Icons.edit_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                BouncyTap(
                  onTap: () async {
                    await Get.toNamed(
                      AppRoutes.dossierMedical,
                      arguments: controller.patientId,
                    );
                    controller.loadPatientInfo();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      gradient: AppColors.accentGradient,
                      shape: BoxShape.circle,
                      boxShadow: AppColors.accentShadow,
                    ),
                    child: const Icon(
                      Icons.medical_services_outlined,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
      body: Obx(() {
        if (controller.status.value == 'loading') {
          return const SafeArea(
            child: StatePlaceholder(type: StatePlaceholderType.loading),
          );
        }
        if (controller.status.value == 'error') {
          return SafeArea(
            child: StatePlaceholder.error(
              message: controller.errorMessage.value,
              onAction: () => controller.loadPatientInfo(),
            ),
          );
        }

        final p = controller.patient.value;

        return RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surface,
          edgeOffset: MediaQuery.paddingOf(context).top + 76,
          onRefresh: () => controller.loadPatientInfo(forceRefresh: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top + 76,
              bottom: 120,
            ),
            child: Column(
              children: [
              // Hero Zen Wave Header (#064973 -> #75AABF)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                decoration: BoxDecoration(
                  gradient: AppColors.oceanGradient,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: AppColors.heroShadow,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: ZenWavePainter(
                            waveColor: AppColors.secondary.withValues(
                              alpha: 0.25,
                            ),
                            accentColor: AppColors.secondaryLight.withValues(
                              alpha: 0.15,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.18,
                                        ),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      GestureDetector(
                                        onTap: () => _showPhotoOptions(context, controller),
                                        child: PatientAvatar(
                                          initials: p?.initials ?? 'P',
                                          photoUrl: p?.photo,
                                          radius: 34,
                                        ),
                                      ),
                                      Positioned(
                                        bottom: -2,
                                        right: -2,
                                        child: GestureDetector(
                                          onTap: () => _showPhotoOptions(context, controller),
                                          child: Container(
                                            padding: const EdgeInsets.all(5),
                                            decoration: BoxDecoration(
                                              color: AppColors.primary,
                                              shape: BoxShape.circle,
                                              border: Border.all(color: Colors.white, width: 2),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black.withValues(alpha: 0.25),
                                                  blurRadius: 4,
                                                ),
                                              ],
                                            ),
                                            child: const Icon(
                                              Icons.camera_alt_rounded,
                                              size: 13,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Obx(
                                        () => controller.photoUploading.value
                                            ? Positioned.fill(
                                                child: Container(
                                                  decoration: const BoxDecoration(
                                                    color: Colors.black45,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Center(
                                                    child: SizedBox(
                                                      width: 22,
                                                      height: 22,
                                                      child: CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              )
                                            : const SizedBox.shrink(),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p?.fullName ?? 'Patient',
                                       style: AppTextStyles.iosTitle1.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      () {
                                        final parts = <String>[];
                                        if (p?.ageFormatted != null) parts.add(p!.ageFormatted!);
                                        if (p != null && p.sexeLabel.isNotEmpty) parts.add(p.sexeLabel);
                                        if (p?.dateNaissance != null && p!.dateNaissance!.isNotEmpty) {
                                          parts.add('${'Né(e) le'.tr} ${p.dateNaissance}');
                                        }
                                        return Text(
                                          parts.join(' \u200E•\u200E '),
                                          style: AppTextStyles.iosFootnote.copyWith(
                                            color: Colors.white.withValues(
                                              alpha: 0.85,
                                            ),
                                          ),
                                        );
                                      }(),
                                      const SizedBox(height: 8),
                                      InkWell(
                                        onTap: () => _showStatusDialog(
                                          context,
                                          p?.estActif ?? true,
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.20,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            border: Border.all(
                                              color: Colors.white.withValues(
                                                alpha: 0.35,
                                              ),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              PulseDot(
                                                color: p?.estActif == true
                                                    ? Colors.white
                                                    : AppColors.accentCoral,
                                                size: 7,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                p?.estActif == true
                                                    ? 'Suivi Actif'.tr
                                                   : 'Inactif'.tr,
                                               style: AppTextStyles.iosCaption2
                                                    .copyWith(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                              const SizedBox(width: 4),
                                              const Icon(
                                                Icons.expand_more_rounded,
                                                size: 14,
                                                color: Colors.white70,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Content Sections
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Parent lié card
                    Obx(() {
                      final parentsList = controller.parents;
                      final showAll = controller.showAllParents.value;
                      final hasMore = parentsList.length > 2;
                      final displayParents = showAll || !hasMore
                          ? parentsList
                          : parentsList.take(2).toList();

                      return _buildSectionCard(
                        title: 'Parent lié'.tr,
                        subtitle: parentsList.length > 1
                            ? '${parentsList.length} ${'parents'.tr}'
                            : null,
                        icon: Icons.phone_outlined,
                        actionLabel: hasMore
                            ? (showAll
                                ? 'Réduire'.tr
                                : '${'Voir tout'.tr} (${parentsList.length})')
                            : 'Créer nouveau'.tr,
                        onActionTap: hasMore
                            ? () => controller.showAllParents.toggle()
                            : () => Get.toNamed(AppRoutes.editParent),
                        onHeaderTap: hasMore
                            ? () => controller.showAllParents.toggle()
                            : null,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (parentsList.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8.0,
                                ),
                                child: Text(
                                  'Aucun parent associé à ce patient.'.tr,
                                  style: AppTextStyles.bodySmall,
                                ),
                              )
                            else ...[
                              ...displayParents.map((pParent) {
                                final parent = pParent.parent;
                                final name = parent != null
                                    ? parent.fullName
                                    : 'Parent inconnu'.tr;
                                final phone = parent != null
                                    ? (parent.telephone ?? 'Pas de numéro'.tr)
                                    : 'Pas de numéro'.tr;
                                final hasPhone = parent?.telephone != null &&
                                    parent!.telephone!.trim().isNotEmpty;
                                final initials = parent != null
                                    ? parent.initials
                                    : 'P';
                                final role = pParent.roleLabel;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.fieldBackground,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      InkWell(
                                        onTap: () => Get.toNamed(
                                          AppRoutes.editParent,
                                          arguments: pParent.parentId,
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                        child: PatientAvatar(
                                          initials: initials,
                                          radius: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: InkWell(
                                          onTap: () => Get.toNamed(
                                            AppRoutes.editParent,
                                            arguments: pParent.parentId,
                                          ),
                                          borderRadius: BorderRadius.circular(8),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '$name (${role.tr})',
                                                style: AppTextStyles.bodyMedium
                                                    .copyWith(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                              ),
                                              const SizedBox(height: 2),
                                              if (hasPhone)
                                                InkWell(
                                                  onTap: () => PhoneUtils.call(parent.telephone!),
                                                  borderRadius: BorderRadius.circular(4),
                                                  child: Padding(
                                                    padding: const EdgeInsets.symmetric(vertical: 2),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        const Icon(
                                                          Icons.phone_rounded,
                                                          size: 13,
                                                          color: AppColors.primary,
                                                        ),
                                                        const SizedBox(width: 4),
                                                        Text(
                                                          phone,
                                                          style: AppTextStyles.bodySmall.copyWith(
                                                            color: AppColors.primary,
                                                            fontWeight: FontWeight.w600,
                                                            decoration: TextDecoration.underline,
                                                            decorationColor: AppColors.primary.withValues(alpha: 0.5),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                )
                                              else
                                                Text(
                                                  phone,
                                                  style: AppTextStyles.bodySmall,
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (hasPhone) ...[
                                        Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            onTap: () => PhoneUtils.call(parent.telephone!),
                                            borderRadius: BorderRadius.circular(20),
                                            child: Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: AppColors.iosGreen.withValues(alpha: 0.12),
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.phone_rounded,
                                                color: AppColors.iosGreen,
                                                size: 18,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                      ],
                                      Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          onTap: () => Get.toNamed(
                                            AppRoutes.editParent,
                                            arguments: pParent.parentId,
                                          ),
                                          borderRadius: BorderRadius.circular(16),
                                          child: const Padding(
                                            padding: EdgeInsets.all(6),
                                            child: Icon(
                                              Icons.edit_rounded,
                                              color: AppColors.primary,
                                              size: 16,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              if (hasMore) ...[
                                _buildExpandCollapseFooter(
                                  isExpanded: showAll,
                                  totalCount: parentsList.length,
                                  itemLabelPlural: 'parents'.tr,
                                  onTap: () => controller.showAllParents.toggle(),
                                ),
                                const SizedBox(height: 8),
                              ],
                            ],
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () =>
                                        _showAssociateParentDialog(context),
                                    icon: const Icon(
                                      Icons.link_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      'Associer un parent'.tr,
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(double.infinity, 38),
                                      side: const BorderSide(
                                        color: AppColors.primary,
                                      ),
                                      foregroundColor: AppColors.primary,
                                    ),
                                  ),
                                ),
                                if (hasMore) ...[
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () =>
                                          Get.toNamed(AppRoutes.editParent),
                                      icon: const Icon(Icons.add, size: 16),
                                      label: Text('Créer'.tr),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize:
                                            const Size(double.infinity, 38),
                                        side: const BorderSide(
                                          color: AppColors.secondary,
                                        ),
                                        foregroundColor: AppColors.secondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 16),

                    // Plan Thérapeutique preview card
                    Obx(() {
                      final plansList = controller.plans;
                      final latestPlan = plansList.isNotEmpty ? plansList.first : null;
                      final hasMore = plansList.length > 1;
                      final showAll = controller.showAllPlans.value;

                      return _buildSectionCard(
                        title: 'Plan thérapeutique'.tr,
                        subtitle: plansList.isNotEmpty
                            ? '${plansList.length} ${'plans'.tr}'
                            : null,
                        icon: Icons.assignment_rounded,
                        actionLabel: plansList.isNotEmpty ? 'Gérer les plans →'.tr : null,
                        onActionTap: () async {
                          await Get.toNamed(
                            AppRoutes.planTherapeutique,
                            arguments: controller.patientId,
                          );
                          controller.loadPatientInfo(forceRefresh: true);
                        },
                        onHeaderTap: () async {
                          await Get.toNamed(
                            AppRoutes.planTherapeutique,
                            arguments: controller.patientId,
                          );
                          controller.loadPatientInfo(forceRefresh: true);
                        },
                        child: latestPlan == null
                            ? Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8.0,
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      'Aucun plan thérapeutique.'.tr,
                                      style: AppTextStyles.bodySmall,
                                    ),
                                    const SizedBox(height: 8),
                                    OutlinedButton.icon(
                                      onPressed: () async {
                                        await Get.toNamed(
                                          AppRoutes.planTherapeutique,
                                          arguments: controller.patientId,
                                        );
                                        controller.loadPatientInfo(forceRefresh: true);
                                      },
                                      icon: const Icon(Icons.add, size: 14),
                                      label: Text('Créer un plan'.tr),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(
                                          double.infinity,
                                          36,
                                        ),
                                        foregroundColor: AppColors.primary,
                                        side: const BorderSide(
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Carte cliquable du dernier plan thérapeutique
                                  InkWell(
                                    onTap: () async {
                                      await Get.toNamed(
                                        AppRoutes.planTherapeutique,
                                        arguments: controller.patientId,
                                      );
                                      controller.loadPatientInfo(forceRefresh: true);
                                    },
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: AppColors.fieldBackground,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: latestPlan.isActif
                                              ? AppColors.primary.withValues(alpha: 0.35)
                                              : AppColors.border,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          // En-tête : Titre & Statut
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons.auto_stories_rounded,
                                                      size: 18,
                                                      color: AppColors.primary,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: Text(
                                                        latestPlan.titre,
                                                        style: AppTextStyles.bodyMedium.copyWith(
                                                          fontWeight: FontWeight.bold,
                                                          color: AppColors.textPrimary,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              StatusBadge.custom(
                                                label: latestPlan.isActif
                                                    ? 'Actif'.tr
                                                    : (latestPlan.isTermine ? 'Terminé'.tr : 'Archivé'.tr),
                                                color: latestPlan.isActif
                                                    ? AppColors.statusPresent
                                                    : (latestPlan.isTermine
                                                        ? AppColors.primary
                                                        : AppColors.textSecondary),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),

                                          // Progression et compteurs
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  '${(latestPlan.progression * 100).toInt()}% ${'accompli'.tr}',
                                                  style: AppTextStyles.bodySmall.copyWith(
                                                    fontWeight: FontWeight.bold,
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Flexible(
                                                child: Text(
                                                  '${latestPlan.etapesTerminees} / ${latestPlan.totalEtapes} ${'étapes'.tr} • ${latestPlan.sousEtapesTerminees} / ${latestPlan.totalSousEtapes} ${'séances'.tr}',
                                                  style: AppTextStyles.bodySmall.copyWith(
                                                    color: AppColors.textSecondary,
                                                  ),
                                                  textAlign: TextAlign.end,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(4),
                                            child: LinearProgressIndicator(
                                              value: latestPlan.progression,
                                              minHeight: 6,
                                              backgroundColor: AppColors.border.withValues(alpha: 0.5),
                                              color: latestPlan.progression >= 1.0
                                                  ? AppColors.statusPresent
                                                  : AppColors.primary,
                                            ),
                                          ),
                                          const SizedBox(height: 10),

                                          // Référent du plan
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.person_pin_rounded,
                                                size: 15,
                                                color: AppColors.textSecondary,
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                'Référent :'.tr,
                                                style: AppTextStyles.bodySmall.copyWith(
                                                  color: AppColors.textSecondary,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  latestPlan.assigneNom ?? 'Non assigné'.tr,
                                                  style: AppTextStyles.bodySmall.copyWith(
                                                    fontWeight: FontWeight.w600,
                                                    color: latestPlan.assigneNom != null
                                                        ? AppColors.primary
                                                        : AppColors.textHint,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const Icon(
                                                Icons.arrow_forward_ios_rounded,
                                                size: 12,
                                                color: AppColors.textSecondary,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  // Autres plans si existants
                                  if (hasMore) ...[
                                    const SizedBox(height: 10),
                                    if (showAll) ...[
                                      ...plansList.skip(1).map((plan) {
                                        return Padding(
                                          padding: const EdgeInsets.only(bottom: 8.0),
                                          child: InkWell(
                                            onTap: () async {
                                              await Get.toNamed(
                                                AppRoutes.planTherapeutique,
                                                arguments: controller.patientId,
                                              );
                                              controller.loadPatientInfo(forceRefresh: true);
                                            },
                                            borderRadius: BorderRadius.circular(12),
                                            child: Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: AppColors.fieldBackground,
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Row(
                                                children: [
                                                  const Icon(Icons.description_outlined, size: 16, color: AppColors.textSecondary),
                                                  const SizedBox(width: 8),
                                                  Expanded(
                                                    child: Text(
                                                      plan.titre,
                                                      style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
                                                    ),
                                                  ),
                                                  Text(
                                                    '${(plan.progression * 100).toInt()}%',
                                                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      }),
                                    ],
                                    _buildExpandCollapseFooter(
                                      isExpanded: showAll,
                                      totalCount: plansList.length,
                                      itemLabelPlural: 'plans'.tr,
                                      onTap: () => controller.showAllPlans.toggle(),
                                    ),
                                  ],
                                ],
                              ),
                      );
                    }),
                    const SizedBox(height: 16),

                    // Comptes-rendus cliniques card
                    _buildComptesRendusCard(context, controller),
                    const SizedBox(height: 16),

                    // Historique des séances card
                    _buildSectionCard(
                      title: 'Historique des séances'.tr,
                     icon: Icons.access_time_rounded,
                      actionLabel: 'Tout voir',
                     onActionTap: () async {
                        await Get.toNamed(
                          AppRoutes.historiqueSeancesPatient,
                          arguments: controller.patientId,
                        );
                        controller.loadPatientInfo();
                      },
                      child: Column(
                        children: [
                          _buildSeanceTypeItem(
                            icon: Icons.calendar_month_rounded,
                            label: 'Séances individuelles'.tr,
                           onTap: () async {
                              await Get.toNamed(
                                AppRoutes.historiqueSeancesPatient,
                                arguments: {
                                  'id': controller.patientId,
                                 'type': 'individuel',
                               },
                              );
                              controller.loadPatientInfo();
                            },
                          ),
                          const SizedBox(height: 8),
                          _buildSeanceTypeItem(
                            icon: Icons.groups_rounded,
                            label: 'Séances groupe'.tr,
                           onTap: () async {
                              await Get.toNamed(
                                AppRoutes.historiqueSeancesPatient,
                                arguments: {
                                  'id': controller.patientId,
                                 'type': 'groupe',
                               },
                              );
                              controller.loadPatientInfo();
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ── Historique des Statuts & Réactivations ──
                    Obx(() {
                      final statusList = controller.statutHistorique;
                      final showAll = controller.showAllStatuts.value;
                      final hasMore = statusList.length > 2;
                      final displayStatus = showAll || !hasMore
                          ? statusList
                          : statusList.take(2).toList();

                      return _buildSectionCard(
                        title: 'Historique des Statuts'.tr,
                        subtitle: 'Suivi des activations et notes'.tr,
                        icon: Icons.history_rounded,
                        actionLabel: hasMore
                            ? (showAll
                                ? 'Réduire'.tr
                                : '${'Voir tout'.tr} (${statusList.length})')
                            : 'Gérer'.tr,
                        onActionTap: hasMore
                            ? () => controller.showAllStatuts.toggle()
                            : () async {
                                await Get.toNamed(
                                  AppRoutes.statutHistorique,
                                  arguments: controller.patientId,
                                );
                                controller.loadPatientInfo();
                              },
                        onHeaderTap: hasMore
                            ? () => controller.showAllStatuts.toggle()
                            : null,
                        child: statusList.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8.0,
                                ),
                                child: Text(
                                  'Aucun changement de statut enregistré.'.tr,
                                  style: AppTextStyles.bodySmall,
                                ),
                              )
                            : Column(
                                children: [
                                  ...displayStatus.map((hist) {
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AppColors.fieldBackground,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: AppColors.border,
                                          width: 0.8,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Flexible(
                                                child: StatusBadge.active(
                                                  label: hist.isActif
                                                      ? 'Actif (Réactivé)'.tr
                                                      : 'Inactif (Désactivé)'.tr,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                hist.dateChangement.length >= 10
                                                    ? hist.dateChangement
                                                        .substring(0, 10)
                                                    : hist.dateChangement,
                                                style: AppTextStyles.iosCaption2
                                                    .copyWith(
                                                      color:
                                                          AppColors.textSecondary,
                                                    ),
                                              ),
                                            ],
                                          ),
                                          if (hist.noteDegradation != null &&
                                              hist.noteDegradation!.isNotEmpty) ...[
                                            const SizedBox(height: 8),
                                            Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: AppColors.surface,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                border: Border.all(
                                                  color: AppColors.borderLight,
                                                ),
                                              ),
                                              child: Row(
                                                children: [
                                                  const Icon(
                                                    Icons.sticky_note_2_outlined,
                                                    size: 16,
                                                    color: AppColors.secondary,
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Expanded(
                                                    child: Text(
                                                      hist.noteDegradation!,
                                                      style: AppTextStyles
                                                          .bodySmall
                                                          .copyWith(
                                                        fontStyle:
                                                            FontStyle.italic,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    );
                                  }),
                                  if (hasMore) ...[
                                    _buildExpandCollapseFooter(
                                      isExpanded: showAll,
                                      totalCount: statusList.length,
                                      itemLabelPlural: 'statuts'.tr,
                                      onTap: () =>
                                          controller.showAllStatuts.toggle(),
                                    ),
                                    const SizedBox(height: 4),
                                  ],
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      onPressed: () async {
                                        await Get.toNamed(
                                          AppRoutes.statutHistorique,
                                          arguments: controller.patientId,
                                        );
                                        controller.loadPatientInfo();
                                      },
                                      icon: const Icon(
                                        Icons.open_in_new_rounded,
                                        size: 14,
                                      ),
                                      label: Text('Gérer l\'historique'.tr),
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.secondary,
                                        textStyle: AppTextStyles.bodySmall,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      );
                    }),
                    const SizedBox(height: 16),

                    // Notes section
                    Obx(() {
                      final notesList = controller.notes;
                      final showAll = controller.showAllNotes.value;
                      final hasMore = notesList.length > 2;
                      final displayNotes = showAll || !hasMore
                          ? notesList
                          : notesList.take(2).toList();

                      return _buildSectionCard(
                        title: 'Notes & Observations'.tr,
                        subtitle: notesList.isNotEmpty
                            ? '${notesList.length} ${'notes'.tr}'
                            : null,
                        icon: Icons.note_alt_outlined,
                        actionLabel: hasMore
                            ? (showAll
                                ? 'Réduire'.tr
                                : '${'Voir tout'.tr} (${notesList.length})')
                            : null,
                        onActionTap: hasMore
                            ? () => controller.showAllNotes.toggle()
                            : null,
                        onHeaderTap: hasMore
                            ? () => controller.showAllNotes.toggle()
                            : null,
                        headerWidget: ElevatedButton.icon(
                          onPressed: () async {
                            await Get.toNamed(
                              AppRoutes.notesPatient,
                              arguments: controller.patientId,
                            );
                            controller.loadPatientInfo();
                          },
                          icon: const Icon(Icons.add, size: 16),
                          label: Text('Note'.tr),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            minimumSize: const Size(80, 32),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                        ),
                        child: notesList.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8.0,
                                ),
                                child: Text(
                                  'Aucune note pour ce patient.'.tr,
                                  style: AppTextStyles.bodySmall,
                                ),
                              )
                            : Column(
                                children: [
                                  ...displayNotes.map((note) {
                                    return Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 8.0),
                                      child: _buildNoteCard(note),
                                    );
                                  }),
                                  if (hasMore) ...[
                                    _buildExpandCollapseFooter(
                                      isExpanded: showAll,
                                      totalCount: notesList.length,
                                      itemLabelPlural: 'notes'.tr,
                                      onTap: () =>
                                          controller.showAllNotes.toggle(),
                                    ),
                                  ],
                                ],
                              ),
                      );
                    }),
                    const SizedBox(height: 16),

                    if (controller.isAdmin.value) ...[
                      const SizedBox(height: 16),
                      // Planning récurrent toggle section
                      _buildSectionCard(
                        title: 'Planning récurrent'.tr,
                        icon: Icons.sync_rounded,
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Obx(() {
                                    final planCfg =
                                        controller.patientPlanning.value;
                                    final isAuto =
                                        planCfg?.modeGeneration == 'auto';
                                    final subtitleText = planCfg == null
                                        ? 'Aucun créneau récurrent configuré'.tr
                                        : (isAuto
                                            ? 'Mode automatique actif (4 semaines)'
                                                .tr
                                            : 'Mode manuel (renouvellement désactivé)'
                                                .tr);
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Créneaux automatiques'.tr,
                                          style: AppTextStyles.bodyMedium,
                                        ),
                                        Text(
                                          subtitleText,
                                          style: AppTextStyles.bodySmall,
                                        ),
                                      ],
                                    );
                                  }),
                                ),
                                const SizedBox(width: 8),
                                Obx(() {
                                  final planCfg =
                                      controller.patientPlanning.value;
                                  final isAuto =
                                      planCfg?.modeGeneration == 'auto';
                                  return Switch(
                                    value: isAuto,
                                    onChanged: (v) async {
                                      if (planCfg == null ||
                                          planCfg.joursSemaine.isEmpty) {
                                        await Get.toNamed(
                                          AppRoutes.planningRecurrent,
                                          arguments: controller.patientId,
                                        );
                                        controller.loadPatientInfo(
                                            forceRefresh: true);
                                      } else {
                                        await controller
                                            .toggleCreneauxAutomatiques(v);
                                      }
                                    },
                                  );
                                }),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: () async {
                                await Get.toNamed(
                                  AppRoutes.planningRecurrent,
                                  arguments: controller.patientId,
                                );
                                controller.loadPatientInfo();
                              },
                              icon: const Icon(Icons.tune_rounded),
                              label: Text('Définir les créneaux'.tr),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.secondary,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(double.infinity, 44),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Supprimer le patient Action Button
                      TextButton.icon(
                        onPressed: () => _confirmDeletePatient(context),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.error,
                        ),
                        label: Text(
                          'Supprimer le patient'.tr,
                          style: AppTextStyles.buttonDestructive,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }),
  );
}

  Widget _buildSectionCard({
    required String title,
    String? subtitle,
    IconData? icon,
    String? actionLabel,
    VoidCallback? onActionTap,
    VoidCallback? onHeaderTap,
    Widget? headerWidget,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onHeaderTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: AppColors.primary, size: 20),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: AppTextStyles.sectionTitle),
                              if (subtitle != null)
                                Text(subtitle, style: AppTextStyles.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (actionLabel != null && onActionTap != null)
                    TextButton(
                      onPressed: onActionTap,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        actionLabel,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ?headerWidget,
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildExpandCollapseFooter({
    required bool isExpanded,
    required int totalCount,
    required String itemLabelPlural,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        margin: const EdgeInsets.only(top: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isExpanded
              ? AppColors.fieldBackground
              : AppColors.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isExpanded
                ? AppColors.border
                : AppColors.primary.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              isExpanded
                  ? 'Réduire'.tr
                  : '${'Voir tout'.tr} ($totalCount ${itemLabelPlural.tr})',
              style: AppTextStyles.bodySmall.copyWith(
                color: isExpanded ? AppColors.textSecondary : AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              isExpanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: isExpanded ? AppColors.textSecondary : AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComptesRendusCard(
    BuildContext context,
    PatientInfoController controller,
  ) {
    return Obx(() {
      final list = controller.comptesRendus;
      final isLoading = controller.loadingComptesRendus.value;
      final showAll = controller.showAllComptesRendus.value;
      final hasMore = list.length > 2;
      final displayList = showAll || !hasMore ? list : list.take(2).toList();

      return _buildSectionCard(
        title: 'Comptes-rendus rédigés'.tr,
        subtitle: list.isEmpty
            ? null
            : '${list.length} ${'comptes-rendus'.tr}',
        icon: Icons.assignment_turned_in_rounded,
        actionLabel: hasMore
            ? (showAll ? 'Réduire'.tr : '${'Voir tout'.tr} (${list.length})')
            : null,
        onActionTap: hasMore
            ? () => controller.showAllComptesRendus.toggle()
            : null,
        onHeaderTap: hasMore
            ? () => controller.showAllComptesRendus.toggle()
            : null,
        child: isLoading
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              )
            : list.isEmpty
                ? Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.fieldBackground,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.description_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Aucun compte-rendu rédigé pour le moment.'.tr,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      ...displayList.map((cr) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: AppColors.fieldBackground,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.border.withValues(alpha: 0.6),
                              width: 1,
                            ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () async {
                                await Get.toNamed(
                                  AppRoutes.compteRenduConsultation,
                                  arguments: {
                                    'seance_id': cr.seanceId,
                                    'is_groupe': cr.isGroupe,
                                  },
                                );
                                controller.loadPatientInfo(forceRefresh: true);
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: cr.isGroupe
                                                ? AppColors.secondary
                                                    .withValues(alpha: 0.12)
                                                : AppColors.primary
                                                    .withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                cr.isGroupe
                                                    ? Icons.groups_rounded
                                                    : Icons
                                                        .person_outline_rounded,
                                                size: 13,
                                                color: cr.isGroupe
                                                    ? AppColors.secondary
                                                    : AppColors.primary,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                cr.isGroupe
                                                    ? (cr.groupeNom ??
                                                        'Atelier Groupe'.tr)
                                                    : 'Individuelle'.tr,
                                                style: AppTextStyles.iosCaption2
                                                    .copyWith(
                                                  fontWeight: FontWeight.w700,
                                                  color: cr.isGroupe
                                                      ? AppColors.secondary
                                                      : AppColors.primary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        if (cr.presence != null) ...[
                                          StatusBadge.custom(
                                            label: cr.presence == 'present'
                                                ? 'Présent'.tr
                                                : cr.presence == 'absent'
                                                    ? 'Absent'.tr
                                                    : 'Excusé'.tr,
                                            color: cr.presence == 'present'
                                                ? AppColors.statusPresent
                                                : cr.presence == 'absent'
                                                    ? AppColors.statusAbsent
                                                    : AppColors.secondary,
                                          ),
                                        ],
                                        const Spacer(),
                                        Text(
                                          '${cr.date} • ${cr.heureDebut.length >= 5 ? cr.heureDebut.substring(0, 5) : cr.heureDebut}',
                                          style:
                                              AppTextStyles.iosCaption2.copyWith(
                                            color: AppColors.textSecondary,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    if (cr.praticienNom != null) ...[
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.badge_outlined,
                                            size: 13,
                                            color: AppColors.textSecondary,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              '${'Rédigé par'.tr} : ${cr.praticienNom}',
                                              style: AppTextStyles.iosCaption2
                                                  .copyWith(
                                                color: AppColors.textSecondary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                    ],
                                    if (cr.observations != null &&
                                        cr.observations!.trim().isNotEmpty) ...[
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.surface,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: AppColors.borderLight,
                                          ),
                                        ),
                                        child: Text(
                                          cr.observations!.trim(),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style:
                                              AppTextStyles.bodySmall.copyWith(
                                            height: 1.3,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ] else ...[
                                      Text(
                                        'Séance effectuée (Compte-rendu disponible)'
                                            .tr,
                                        style: AppTextStyles.bodySmall.copyWith(
                                          fontStyle: FontStyle.italic,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        Text(
                                          'Consulter'.tr,
                                          style: AppTextStyles.iosCaption2
                                              .copyWith(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(width: 2),
                                        const Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 10,
                                          color: AppColors.primary,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      if (hasMore) ...[
                        _buildExpandCollapseFooter(
                          isExpanded: showAll,
                          totalCount: list.length,
                          itemLabelPlural: 'comptes-rendus'.tr,
                          onTap: () => controller.showAllComptesRendus.toggle(),
                        ),
                      ],
                    ],
                  ),
      );
    });
  }

  Widget _buildSeanceTypeItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.fieldBackground,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: AppTextStyles.bodyMedium)),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteCard(NotePatientModel note) {
    final noteMedias = note.medias ?? const [];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.fieldBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(note.contenu, style: AppTextStyles.body),
                const SizedBox(height: 4),
                Text(
                  '${note.auteurNom} | ${note.dateCreation ?? ""}',
                  style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                ),
                if (noteMedias.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 60,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: noteMedias.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (_, i) => AppMediaThumbnail(
                        url: noteMedias[i],
                        width: 60,
                        height: 60,
                        borderRadius: 8,
                        allUrls: noteMedias,
                        index: i,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.error,
              size: 20,
            ),
            onPressed: () => controller.deleteNote(note.id),
          ),
        ],
      ),
    );
  }

  void _showAssociateParentDialog(BuildContext context) async {
    if (controller.availableParents.isEmpty) {
      await controller.loadAvailableParents();
    }
    if (!context.mounted) return;
    if (controller.availableParents.isEmpty) {
      Get.snackbar(
        'Info'.tr,
       'Aucun parent enregistré sur le système.'.tr,
       snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    String selectedRole = 'tuteur';

   SearchablePicker.showSingle<dynamic>(
      context: context,
      title: 'Associer un parent / tuteur'.tr,
     items: controller.availableParents
          .map(
            (p) => SearchableItem<dynamic>(
              value: p.id,
              label: '${p.prenom} ${p.nom}',
             subtitle: p.telephone != null && p.telephone!.isNotEmpty
                  ? p.telephone
                  : 'Parent / Tuteur',
             initials:
                  '${p.prenom.isNotEmpty ? p.prenom[0] : ""}${p.nom.isNotEmpty ? p.nom[0] : ""}'
                     .toUpperCase(),
            ),
          )
          .toList(),
      onSelected: (parentId) {
        if (parentId == null) return;
        // Prompt for family role
        Get.dialog(
          AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text('Rôle familial'.tr, style: AppTextStyles.iosTitle2),
           content: StatefulBuilder(
              builder: (ctx, setDialogState) => DropdownButtonFormField<String>(
                isExpanded: true,
                decoration: InputDecoration(labelText: 'Lien de parenté'.tr),
               initialValue: selectedRole,
                items: [
                  DropdownMenuItem(value: 'pere', child: Text('Père'.tr)),
                 DropdownMenuItem(value: 'mere', child: Text('Mère'.tr)),
                 DropdownMenuItem(
                    value: 'tuteur',
                   child: Text('Tuteur légal'.tr),
                 ),
                  DropdownMenuItem(
                    value: 'grand_pere',
                   child: Text('Grand-père'.tr),
                 ),
                  DropdownMenuItem(
                    value: 'grand_mere',
                   child: Text('Grand-mère'.tr),
                 ),
                  DropdownMenuItem(value: 'oncle', child: Text('Oncle'.tr)),
                 DropdownMenuItem(value: 'tante', child: Text('Tante'.tr)),
                 DropdownMenuItem(value: 'autre', child: Text('Autre'.tr)),
               ],
                onChanged: (val) {
                  if (val != null) setDialogState(() => selectedRole = val);
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(),
                child: Text('Annuler'.tr),
             ),
              ElevatedButton(
                onPressed: () {
                  Get.back();
                  controller.associateParent(parentId, selectedRole);
                },
                child: Text('Confirmer l\'association'.tr),
             ),
            ],
          ),
        );
      },
    );
  }

  void _showStatusDialog(BuildContext context, bool isCurrentlyActive) {
    final noteCtrl = TextEditingController();
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isCurrentlyActive
              ? 'Désactiver le patient ?'.tr
             : 'Réactiver le patient ?'.tr,
         style: AppTextStyles.iosTitle2,
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isCurrentlyActive
                    ? 'Le statut du patient passera à Inactif. Une entrée sera ajoutée dans l\'historique des statuts.'.tr
                   : 'Le statut du patient repassera à Actif. Vous pouvez consigner une observation ou note clinique pour cette réactivation.'.tr,
               style: AppTextStyles.bodySmall,
              ),
              if (!isCurrentlyActive) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: noteCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Note clinique / Dégradation'.tr,
                   hintText: 'Préciser les motifs ou observations cliniques...'.tr,
                 ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: Text('Annuler'.tr)),
         ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isCurrentlyActive
                  ? AppColors.error
                  : AppColors.primary,
            ),
            onPressed: () {
              final note = noteCtrl.text.trim();
              Get.back();
              controller.toggleStatut(
                noteDegradation: note.isNotEmpty ? note : null,
              );
            },
            child: Text(isCurrentlyActive ? 'Désactiver'.tr : 'Réactiver'.tr),
         ),
        ],
      ),
    );
  }

  void _confirmDeletePatient(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Supprimer le patient'.tr,
           style: AppTextStyles.iosHeadline
                .copyWith(fontWeight: FontWeight.w800)),
        content: Text(
          'Voulez-vous vraiment supprimer ce patient ? Cette action est irréversible et supprimera toutes ses données.'.tr,
         style: AppTextStyles.iosSubhead,
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('Annuler'.tr,
               style:
                    AppTextStyles.iosBody.copyWith(color: AppColors.primary)),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              controller.deletePatient();
            },
            child: Text(
              'Supprimer'.tr,
              style: AppTextStyles.iosBody.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showPhotoOptions(BuildContext context, PatientInfoController controller) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                'Photo du patient'.tr,
                style: AppTextStyles.iosTitle3.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
                ),
                title: Text('Prendre une photo'.tr, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
                onTap: () {
                  Get.back();
                  controller.pickAndUploadPhoto(fromCamera: true);
                },
              ),
              const SizedBox(height: 6),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.photo_library_rounded, color: AppColors.secondary),
                ),
                title: Text('Choisir depuis la galerie'.tr, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
                onTap: () {
                  Get.back();
                  controller.pickAndUploadPhoto(fromCamera: false);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

