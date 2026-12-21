import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../controllers/accueil_controller.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_animations.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/clinical_decorations.dart';
import '../../widgets/ios_card.dart';
import '../../widgets/patient_avatar.dart';
import '../../widgets/state_placeholder.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/creative_app_bar.dart';
import '../../widgets/onboarding_preferences_dialog.dart';
import '../../services/language_service.dart';
import '../../services/notification_service.dart';

class AccueilView extends GetView<AccueilController> {
 const AccueilView({super.key});

  @override
  Widget build(BuildContext context) {
    if (!NotificationService.onboardingCompleted.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        OnboardingPreferencesDialog.showIfNeeded();
      });
    }
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(76.0),
        child: Obx(() {
          LanguageService.currentLocale.value;
          final isRefreshing = controller.isRefreshing.value;
          return CreativeAppBar(
            title: 'Cabinet Leffet Psy'.tr,
            subtitle: 'Tableau de bord clinique'.tr,
            showBackButton: false,
            actions: [
              BouncyTap(
                onTap: isRefreshing ? null : () => controller.refreshData(),
                child: Container(
                  padding: const EdgeInsets.all(9),
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    gradient: AppColors.oceanGradient,
                    shape: BoxShape.circle,
                    boxShadow: AppColors.softShadow,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: anim,
                      child: child,
                    ),
                    child: isRefreshing
                        ? const SizedBox(
                            key: ValueKey('refreshing'),
                            width: 19,
                            height: 19,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Icon(
                            Icons.refresh_rounded,
                            key: ValueKey('idle'),
                            size: 19,
                            color: Colors.white,
                          ),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 0),
      body: Obx(() {
        final topInset = MediaQuery.paddingOf(context).top + 76.0;
        if (controller.status.value == 'loading') {
          return Padding(
            padding: EdgeInsets.only(top: topInset),
            child: Column(
              children: [
                _buildHeader(context),
                const SizedBox(height: 16),
                Expanded(child: ShimmerListLoader(count: 4)),
              ],
            ),
          );
        }
        if (controller.status.value == 'error') {
          return Padding(
            padding: EdgeInsets.only(top: topInset),
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: StatePlaceholder.error(
                    message: controller.errorMessage.value,
                    onAction: () =>
                        controller.loadDashboard(forceRefresh: true),
                  ),
                ),
              ],
            ),
          );
        }

        return PremiumRefreshIndicator(
          onRefresh: () => controller.refreshData(),
          child: ListView(
            padding: EdgeInsets.only(top: topInset, bottom: 120),
            children: [
                // ── Header Hero ──────────────────────────────────────────────
                _buildHeader(context),
                const SizedBox(height: 16),

                // ── Quick Actions ────────────────────────────────────────────
                _buildQuickActions()
                    .animate(delay: 100.ms)
                    .fadeIn(duration: 500.ms)
                    .slideY(begin: 0.15),
                const SizedBox(height: 18),

                // ── Métriques ────────────────────────────────────────────────
                _buildMetrics()
                    .animate(delay: 200.ms)
                    .fadeIn(duration: 500.ms)
                    .slideY(begin: 0.15),
                const SizedBox(height: 14),

                // ── Lien Comptes-Rendus ──────────────────────────────────────
                _buildCompteRenduBanner()
                    .animate(delay: 280.ms)
                    .fadeIn(duration: 500.ms)
                    .slideY(begin: 0.15),
                const SizedBox(height: 18),

                // ── Séances du Jour ──────────────────────────────────────────
                _buildSeancesCard()
                    .animate(delay: 350.ms)
                    .fadeIn(duration: 500.ms)
                    .slideY(begin: 0.15),

                // ── Espaces de Travail ───────────────────────────────────────
                _buildWorkspaces()
                    .animate(delay: 450.ms)
                    .fadeIn(duration: 500.ms)
                    .slideY(begin: 0.15),
                const SizedBox(height: 14),

                // ── Assistant IA ─────────────────────────────────────────────
                _buildAssistantIaBanner()
                    .animate(delay: 530.ms)
                    .fadeIn(duration: 500.ms)
                    .slideY(begin: 0.15),
              ],
            ),
          );
      }),
    );
  }

  // ─── Header Hero ────────────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    final today = DateTime.now();
    final String langCode = Get.locale?.languageCode ?? 'fr';
    final formattedDate = DateFormat('EEEE d MMMM', langCode).format(today);

    // Obx pour réagir dynamiquement au chargement de l'utilisateur
    return Obx(() {
      final user = controller.currentUser.value;

      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Container(
        decoration: BoxDecoration(
          gradient: AppColors.headerGradient,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 40,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Stack(
            children: [
              // Vagues décoratives
              Positioned.fill(
                child: CustomPaint(
                  painter: ZenWavePainter(
                    waveColor: AppColors.secondary.withValues(alpha: 0.20),
                    accentColor: AppColors.secondaryLight.withValues(
                      alpha: 0.12,
                    ),
                  ),
                ),
              ),
              // ── Bannière Panoramique Clinique Largeur Pleine Carte ──
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: 0.25,
                    child: Image.asset(
                      'assets/images/hero_banner.png',
                     fit: BoxFit.cover,
                      alignment: Alignment.center,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (ctx, e, st) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top row : Date badge à gauche, Rôle + Profil à droite
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Date badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const PulseDot(color: Colors.white, size: 6),
                              const SizedBox(width: 7),
                              Text(
                                _capitalize(formattedDate),
                                style: AppTextStyles.iosCaption2.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Avatar profil
                        BouncyTap(
                          onTap: () => Get.toNamed(AppRoutes.profil),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.20),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: PatientAvatar(
                              initials: user?.initialLetter ?? 'U',
                              radius: 19,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Greeting Clinique
                    Text(
                      'clinique l\'Effet De Papillon🦋',
                      style: AppTextStyles.iosLargeTitle.copyWith(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Subtitle dynamique : Bonjour Prénom · Rôle
                    Text(
                      user != null
                          ? '${'Bonjour'.tr}, ${user.fullName} · ${user.roleLabel}'
                          : 'Espace clinique de suivi & prise en charge thérapeutique.'.tr,
                      style: AppTextStyles.iosSubhead.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                      ),
                    ),

                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 700.ms).slideY(begin: -0.08, curve: Curves.easeOut);
    });
  }

  // ─── Quick Actions ───────────────────────────────────────────────────────────
  Widget _buildQuickActions() {
    return Obx(() {
      final isAdmin = controller.currentUser.value?.isAdmin ?? false;

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 10),
              child: Text(
                'ACTIONS RAPIDES'.tr,
                style: AppTextStyles.iosCaption2.copyWith(
                  color: AppColors.textTertiary,
                  letterSpacing: 1.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (isAdmin) ...[
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _quickAction(
                        label: 'Nouveau Patient'.tr,
                        subtitle: 'Créer un dossier'.tr,
                        icon: Icons.person_add_rounded,
                        accentColor: AppColors.primary,
                        onTap: () async {
                          final res = await Get.toNamed(AppRoutes.editPatient);
                          if (res == true) controller.loadDashboard();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _quickAction(
                        label: 'Planifier Séance'.tr,
                        subtitle: 'Ajouter à l\'agenda'.tr,
                        icon: Icons.calendar_month_rounded,
                        accentColor: AppColors.primaryXLight,
                        onTap: () async {
                          final res =
                              await Get.toNamed(AppRoutes.creationSeance);
                          if (res == true) controller.loadDashboard();
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _quickAction(
                        label: 'Nouvelle Tâche'.tr,
                        subtitle: 'Action Clinique'.tr,
                        icon: Icons.task_alt_rounded,
                        accentColor: AppColors.accentCoral,
                        onTap: () async {
                          final res = await Get.toNamed(AppRoutes.detailTache);
                          if (res == true) controller.loadDashboard();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _quickAction(
                        label: 'Nouveau Groupe'.tr,
                        subtitle: 'Atelier Collectif'.tr,
                        icon: Icons.groups_rounded,
                        accentColor: AppColors.success,
                        onTap: () async {
                          final res = await Get.toNamed(AppRoutes.editGroupe);
                          if (res == true) controller.loadDashboard();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _quickAction(
                        label: 'Planifier Séance'.tr,
                        subtitle: 'Ajouter à l\'agenda'.tr,
                        icon: Icons.calendar_month_rounded,
                        accentColor: AppColors.primaryXLight,
                        onTap: () async {
                          final res =
                              await Get.toNamed(AppRoutes.creationSeance);
                          if (res == true) controller.loadDashboard();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _quickAction(
                        label: 'Comptes-Rendus'.tr,
                        subtitle: 'Bilans et suivis'.tr,
                        icon: Icons.description_rounded,
                        accentColor: AppColors.primary,
                        onTap: () async {
                          final res =
                              await Get.toNamed(AppRoutes.compteRenduHub);
                          if (res == true) controller.loadDashboard();
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _quickAction(
                        label: 'Nouvelle Tâche'.tr,
                        subtitle: 'Action Clinique'.tr,
                        icon: Icons.task_alt_rounded,
                        accentColor: AppColors.accentCoral,
                        onTap: () async {
                          final res = await Get.toNamed(AppRoutes.detailTache);
                          if (res == true) controller.loadDashboard();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _quickAction(
                        label: 'Mes Patients'.tr,
                        subtitle: 'Dossiers suivis'.tr,
                        icon: Icons.people_alt_rounded,
                        accentColor: AppColors.success,
                        onTap: () => Get.toNamed(AppRoutes.patientsListe),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _buildAssistantIaBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: BouncyTap(
        onTap: () => Get.toNamed(AppRoutes.assistantIa),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF032B45),
                Color(0xFF064973),
                Color(0xFF0A5C8F),
                Color(0xFF1A7CB0),
              ],
              stops: [0.0, 0.35, 0.7, 1.0],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF064973).withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                child: const Icon(
                  Icons.psychology_rounded,
                  color: Colors.white,
                  size: 26,
                )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .scaleXY(
                      begin: 0.96,
                      end: 1.08,
                      duration: 1800.ms,
                      curve: Curves.easeInOut,
                    ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Assistant IA Clinique'.tr,
                      style: AppTextStyles.iosHeadline.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Analyse • Suggestions • Comptes-rendus'.tr,
                      style: AppTextStyles.iosCaption1.copyWith(
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickAction({
    required String label,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return BouncyTap(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              Color.lerp(Colors.white, accentColor, 0.055)!,
            ],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.16),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.025),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              // Halo décoratif discret
              Positioned(
                top: -22,
                right: -22,
                child: Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accentColor.withValues(alpha: 0.06),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.11),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: accentColor.withValues(alpha: 0.18),
                              width: 0.8,
                            ),
                          ),
                          child: Icon(icon, color: accentColor, size: 20)
                              .animate(delay: 180.ms)
                              .scale(
                                begin: const Offset(0.7, 0.7),
                                duration: 420.ms,
                                curve: Curves.easeOutBack,
                              ),
                        ),
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.north_east_rounded,
                            size: 13,
                            color: accentColor.withValues(alpha: 0.78),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: AppTextStyles.iosSubhead.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            letterSpacing: -0.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: AppTextStyles.iosCaption2.copyWith(
                            color: AppColors.textTertiary,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.0,
                            fontSize: 11.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
    );
  }

  // ─── Métriques Animées ───────────────────────────────────────────────────────
  Widget _buildMetrics() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Obx(
        () => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _metricCard(
                  title: 'Séances aujourd\'hui'.tr,
                  value: controller.seancesPrevuesCount.value,
                  icon: Icons.calendar_today_rounded,
                  accentColor: AppColors.primary,
                  onTap: () => Get.toNamed(AppRoutes.agenda),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _metricCard(
                  title: 'Patients suivis'.tr,
                  value: controller.totalPatients.value,
                  icon: Icons.people_alt_rounded,
                  accentColor: AppColors.primaryXLight,
                  onTap: () => Get.toNamed(AppRoutes.patientsListe),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metricCard({
    required String title,
    required int value,
    required IconData icon,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return BouncyTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.14),
            width: 1.0,
          ),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: accentColor, size: 19)
                      .animate(delay: 240.ms)
                      .scale(
                        begin: const Offset(0.7, 0.7),
                        duration: 420.ms,
                        curve: Curves.easeOutBack,
                      ),
                ),
                Container(
                  width: 26,
                  height: 26,
                  decoration: const BoxDecoration(
                    color: AppColors.fieldBackground,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedCounter(
                  value: value,
                  style: AppTextStyles.iosTitle1.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 30,
                    letterSpacing: -0.8,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: AppTextStyles.iosFootnote.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                    height: 1.25,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Bannière Comptes-Rendus ─────────────────────────────────────────────────
  Widget _buildCompteRenduBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: BouncyTap(
        onTap: () => Get.toNamed(AppRoutes.compteRenduHub),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.14),
              width: 1.0,
            ),
            boxShadow: AppColors.cardShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.16),
                    width: 0.8,
                  ),
                ),
                child: const Icon(
                  Icons.assignment_turned_in_rounded,
                  color: AppColors.primary,
                  size: 22,
                )
                    .animate(delay: 300.ms)
                    .scale(
                      begin: const Offset(0.72, 0.72),
                      duration: 450.ms,
                      curve: Curves.easeOutBack,
                    ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Espace Comptes-Rendus'.tr,
                      style: AppTextStyles.iosHeadline.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Bilans cliniques & rappels de suivi'.tr,
                      style: AppTextStyles.iosFootnote.copyWith(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: AppColors.fieldBackground,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.primary,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Séances du Jour ─────────────────────────────────────────────────────────
  Widget _buildSeancesCard() {
    return IosCard(
      title: 'Séances du jour'.tr,
      subtitle: controller.prochainesSeances.isNotEmpty
          ? '${controller.prochainesSeances.length} ${'rendez-vous programmé(s)'.tr}'
          : 'Planning libre aujourd\'hui'.tr,
      children: [
        if (controller.prochainesSeances.isEmpty)
          SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.statusPresentLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.event_available_rounded,
                      color: AppColors.secondary,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Planning libre pour le moment'.tr,
                    style: AppTextStyles.iosHeadline.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Ajoutez une nouvelle séance en un clic.'.tr,
                    style: AppTextStyles.iosFootnote.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  BouncyTap(
                    onTap: () => Get.toNamed(AppRoutes.creationSeance),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryLogoGradient,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.25),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Text(
                        '+ Planifier une séance'.tr,
                        style: AppTextStyles.iosCaption1.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...controller.prochainesSeances.map((s) {
            return IosCardTile(
              leading: s.isGroupe
                  ? Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: AppColors.coralSoftLogoGradient,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accentCoral.withValues(alpha: 0.22),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.groups_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    )
                  : PatientAvatar(
                      photoUrl: s.photoUrl,
                      initials: s.initials,
                      radius: 22,
                    ),
              title: s.title,
              subtitle: s.subtitle,
              trailing: StatusBadge.active(label: s.statutLabel),
              showChevron: true,
              onTap: () async {
                if (s.isGroupe) {
                  await Get.toNamed(
                    AppRoutes.compteRenduGroupe,
                    arguments: s.id,
                  );
                } else {
                  await Get.toNamed(
                    AppRoutes.compteRenduSeance,
                    arguments: s.id,
                  );
                }
                controller.loadDashboard(forceRefresh: true);
              },
            );
          }),
      ],
    );
  }

  // ─── Espaces de Travail ──────────────────────────────────────────────────────
  Widget _buildWorkspaces() {
    final user = controller.currentUser.value;
    return IosCard(
      title: 'Espaces de travail'.tr,
     children: [
        IosCardTile(
          leading: _iconBox(
            Icons.folder_shared_rounded,
            AppColors.secondaryLogoGradient,
          ),
          title: 'Dossiers Patients'.tr,
         subtitle: 'Consulter et rechercher vos dossiers'.tr,
         showChevron: true,
          onTap: () => Get.toNamed(AppRoutes.patientsListe),
        ),
        IosCardTile(
          leading: _iconBox(
            Icons.calendar_month_rounded,
            AppColors.primaryLogoGradient,
          ),
          title: 'Planning & Agenda'.tr,
         subtitle: 'Vue globale jour et semaine'.tr,
         showChevron: true,
          onTap: () => Get.toNamed(AppRoutes.agenda),
        ),
        IosCardTile(
          leading: _iconBox(
            Icons.person_outline_rounded,
            AppColors.secondaryLogoGradient,
          ),
          title: 'Séances Individuelles'.tr,
         subtitle: 'Consultations & créneaux'.tr,
         showChevron: true,
          onTap: () => Get.toNamed(AppRoutes.seancesIndividuelles),
        ),
        IosCardTile(
          leading: _iconBox(Icons.groups_rounded, AppColors.coralSoftLogoGradient),
          title: 'Groupes & Ateliers'.tr,
         subtitle: 'Séances collectives et participants'.tr,
         showChevron: true,
          onTap: () => Get.toNamed(AppRoutes.groupesListe),
        ),
        IosCardTile(
          leading: _iconBox(
            Icons.task_alt_rounded,
            AppColors.coralLogoGradient,
          ),
          title: 'Tâches & Actions'.tr,
         subtitle: 'Suivi de vos actions cliniques'.tr,
         showChevron: true,
          onTap: () => Get.toNamed(AppRoutes.taches),
        ),
        if (user?.role == 'admin')
         IosCardTile(
            leading: _iconBox(Icons.badge_rounded, AppColors.coralLogoGradient),
            title: 'Gestion de l\'Équipe'.tr,
           subtitle: 'Comptes praticiens et permissions'.tr,
            showChevron: true,
            onTap: () => Get.toNamed(AppRoutes.employesListe),
          ),
      ],
    );
  }

  Widget _iconBox(IconData icon, Gradient gradient) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppColors.softShadow,
      ),
      child: Icon(icon, color: Colors.white, size: 20),
    );
  }

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }
}
