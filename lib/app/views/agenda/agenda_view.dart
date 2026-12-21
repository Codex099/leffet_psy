import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../controllers/agenda_controller.dart';
import '../../models/agenda_session_item.dart';
import '../../routes/app_routes.dart';
import '../../utils/time_utils.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/clinical_decorations.dart';
import '../../widgets/creative_app_bar.dart';
import '../../widgets/ios_card.dart';
import '../../widgets/ios_segmented_control.dart';
import '../../widgets/patient_avatar.dart';
import '../../widgets/state_placeholder.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/app_date_picker.dart';

class AgendaView extends GetView<AgendaController> {
 const AgendaView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: CreativeAppBar(
        title: 'Planning & Agenda'.tr,
       subtitle: 'Consultations Cliniques'.tr,
       actions: [
          BouncyTap(
            onTap: () async {
              final res = await Get.toNamed(AppRoutes.creationSeance);
              if (res == true) controller.loadAgenda(forceRefresh: true);
            },
            child: Container(
              padding: const EdgeInsets.all(9),
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                gradient: AppColors.oceanGradient,
                shape: BoxShape.circle,
                boxShadow: AppColors.softShadow,
              ),
              child: const Icon(
                Icons.add_alarm_rounded,
                size: 19,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 2),
      body: RefreshIndicator(
        onRefresh: () => controller.loadAgenda(forceRefresh: true),
        edgeOffset: MediaQuery.paddingOf(context).top + 76,
        color: AppColors.primary,
        child: ListView(
          padding: EdgeInsets.only(
            top: MediaQuery.paddingOf(context).top + 76,
            bottom: 120,
          ),
          children: [
            // ── En-tête Mois & Navigation Semaine ──
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Titre Mois Année
                    Flexible(
                      child: InkWell(
                        onTap: () async {
                          final picked = await AppDatePicker.show(
                            context: context,
                            initialDate: controller.selectedDate.value,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) {
                            controller.selectDate(picked);
                          }
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 4,
                            horizontal: 2,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Obx(
                                  () => Text(
                                    controller.monthYearTitle,
                                    style: AppTextStyles.iosTitle3.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.arrow_drop_down_rounded,
                                color: AppColors.primary,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Bouton Aujourd'hui & Flèches navigation
                    Row(
                      children: [
                        Obx(() {
                          if (!controller.isSelectedDateToday) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: BouncyTap(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  controller.goToToday();
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: AppColors.oceanGradient,
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: AppColors.softShadow,
                                  ),
                                  child: Text(
                                    'Aujourd\'hui'.tr,
                                   style: AppTextStyles.iosCaption1.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        }),
                        BouncyTap(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            controller.previousWeek();
                          },
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.border,
                                width: 1,
                              ),
                            ),
                            child: const Icon(
                              Icons.chevron_left_rounded,
                              size: 20,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        BouncyTap(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            controller.nextWeek();
                          },
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.border,
                                width: 1,
                              ),
                            ),
                            child: const Icon(
                              Icons.chevron_right_rounded,
                              size: 20,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Bandeau des dates (Semaine) ──
              Obx(() {
                final currentWeek = controller.currentWeekDays;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: currentWeek.map((day) {
                      final selected = controller.selectedDate.value;
                      final now = DateTime.now();
                      final isSelected =
                          selected.year == day.year &&
                          selected.month == day.month &&
                          selected.day == day.day;
                      final isToday =
                          now.year == day.year &&
                          now.month == day.month &&
                          now.day == day.day;
                      final dayName = controller.formatShortWeekday(day);
                      final hasSessions = controller.hasSessionsOn(day);

                      return Expanded(
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            controller.selectDate(day);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              gradient: isSelected
                                  ? AppColors.oceanGradient
                                  : null,
                              color: isSelected
                                  ? null
                                  : isToday
                                  ? AppColors.primaryLight.withValues(
                                      alpha: 0.15,
                                    )
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                              border: isToday && !isSelected
                                  ? Border.all(
                                      color: AppColors.primary,
                                      width: 1.2,
                                    )
                                  : null,
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.25,
                                        ),
                                        blurRadius: 6,
                                        offset: const Offset(0, 3),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  dayName,
                                  style: AppTextStyles.iosCaption2.copyWith(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected
                                        ? Colors.white.withValues(alpha: 0.90)
                                        : AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${day.day}',
                                 style: AppTextStyles.iosHeadline.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: isSelected
                                        ? Colors.white
                                        : isToday
                                        ? AppColors.primary
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                // Indicateur de séance
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: hasSessions
                                        ? (isSelected
                                              ? AppColors.accentCoral
                                              : AppColors.primary)
                                        : Colors.transparent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                );
              }),

              // ── Mode Switcher (Jour / Semaine complète) ──
              Obx(
                () => IosSegmentedControl<String>(
                  segments: {
                    'Jour': 'Vue Journée'.tr,
                    'Semaine': 'Semaine Complète'.tr,
                  },
                  selectedValue: controller.activeMode.value,
                  onValueChanged: (mode) => controller.setMode(mode),
                  margin: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                ),
              ),

              // ── Contenu Séances ──
              Obx(() {
                if (controller.status.value == 'loading') {
                 return StatePlaceholder.loading(
                    message: 'Chargement des consultations...'.tr,
                 );
                }
                if (controller.status.value == 'error') {
                 return StatePlaceholder.error(
                    message: controller.errorMessage.value,
                    onAction: () => controller.loadAgenda(forceRefresh: true),
                  );
                }

                if (controller.activeMode.value == 'Jour') {
                 return _buildDayView(context);
                } else {
                  return _buildWeekView(context);
                }
              }),
            ],
          ),
        ),
    );
  }

  /// Vue Journée simple et claire
  Widget _buildDayView(BuildContext context) {
    final daySessions = controller.sessionsForSelectedDate;

    if (daySessions.isEmpty) {
      return StatePlaceholder.empty(
        title: 'Aucune consultation'.tr,
       message: 'Aucun rendez-vous prévu pour cette date.'.tr,
       actionLabel: 'Planifier un rendez-vous'.tr,
       onAction: () async {
          final res = await Get.toNamed(AppRoutes.creationSeance);
          if (res == true) controller.loadAgenda(forceRefresh: true);
        },
      );
    }

    return Column(
      children: [
        const SizedBox(height: 12),
        // En-tête du jour sélectionné
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  controller.formattedSelectedDate,
                  style: AppTextStyles.iosSubhead.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  gradient: AppColors.oceanGradient,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: AppColors.softShadow,
                ),
                child: Text(
                  '${daySessions.length} ${daySessions.length > 1 ? "séances".tr : "séance".tr}',
                 style: AppTextStyles.iosCaption1.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Liste des cartes de séance
        ...daySessions.map((session) => _buildSessionCard(context, session)),
      ],
    );
  }

  /// Vue Semaine Complète regroupée par jour
  Widget _buildWeekView(BuildContext context) {
    final weekDays = controller.currentWeekDays;
    final weekSessions = controller.sessionsForCurrentWeek;

    if (weekSessions.isEmpty) {
      return StatePlaceholder.empty(
        title: 'Semaine libre'.tr,
       message: 'Aucune consultation programmée pour cette semaine.'.tr,
       actionLabel: 'Planifier un rendez-vous'.tr,
       onAction: () async {
          final res = await Get.toNamed(AppRoutes.creationSeance);
          if (res == true) controller.loadAgenda(forceRefresh: true);
        },
      );
    }

    return Column(
      children: weekDays.map((day) {
        final sessions = controller.sessionsForDate(day);
        if (sessions.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      controller.formatDayDate(day),
                      style: AppTextStyles.iosSubhead.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '(${sessions.length})',
                   style: AppTextStyles.iosCaption1.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            ...sessions.map((session) => _buildSessionCard(context, session)),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildSessionCard(BuildContext context, AgendaSessionItem session) {
    final isAdmin = controller.isAdmin.value;
    return IosCard(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      children: [
        IosCardTile(
          leading: session.isGroupe
              ? Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.groups_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                )
              : PatientAvatar(
                  photoUrl: session.photoUrl,
                  initials: session.initials,
                  radius: 21,
                ),
          title: session.title,
          subtitle:
              '${TimeUtils.formatShortTime(session.heureDebut)} - ${TimeUtils.formatShortTime(session.heureFin)} • ${session.assignedEmployee.isNotEmpty ? "${'Assigné à'.tr} : ${session.assignedEmployee}" : "Non assigné".tr}${session.isGroupe && session.participants != null ? " • ${session.participants!.length} ${'participant(s)'.tr}" : ""}',
          showChevron: true,
          trailing: _buildStatusBadge(session),
          onTap: () async {
            final res = await Get.toNamed(
              AppRoutes.compteRenduSpecialiste,
              arguments: {
                'seance_id': session.id,
                'is_groupe': session.isGroupe,
              },
            );
            if (res == true) controller.loadAgenda(forceRefresh: true);
          },
          onLongPress: isAdmin
              ? () {
                  HapticFeedback.mediumImpact();
                  _showAdminSessionActions(context, session);
                }
              : null,
        ),
      ],
    );
  }

  void _showAdminSessionActions(
    BuildContext context,
    AgendaSessionItem session,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: AppColors.softShadow,
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                session.title,
                style: AppTextStyles.iosTitle3.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                '${session.date} • ${TimeUtils.formatShortTime(session.heureDebut)} - ${TimeUtils.formatShortTime(session.heureFin)}',
                style: AppTextStyles.iosFootnote.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                tileColor: AppColors.primary.withValues(alpha: 0.08),
                leading: const Icon(
                  Icons.edit_calendar_rounded,
                  color: AppColors.primary,
                ),
                title: Text(
                  'Modifier la séance'.tr,
                  style: AppTextStyles.iosHeadline.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  'Changer date, horaire, statut ou praticien'.tr,
                  style: AppTextStyles.iosCaption2.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _showEditSessionSheet(context, session);
                },
              ),
              const SizedBox(height: 10),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                tileColor: AppColors.error.withValues(alpha: 0.08),
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.error,
                ),
                title: Text(
                  'Supprimer la séance'.tr,
                  style: AppTextStyles.iosHeadline.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  'Retirer définitivement cette séance de l\'agenda'.tr,
                  style: AppTextStyles.iosCaption2.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmDeleteSession(context, session);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditSessionSheet(
    BuildContext context,
    AgendaSessionItem session,
  ) {
    controller.loadEmployeesForEdit();
    final editDate = session.date.obs;
    final editDebut = TimeUtils.formatShortTime(session.heureDebut).obs;
    final editFin = TimeUtils.formatShortTime(session.heureFin).obs;
    final editStatut = session.statut.isNotEmpty ? session.statut.obs : 'prevue'.obs;
    final Rx<dynamic> editEmployeId = Rx<dynamic>(session.employeId);

    TimeOfDay parseTime(String hhmm) {
      final parts = hhmm.split(':');
      final h = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 9 : 9;
      final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
      return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
    }

    String formatTime(TimeOfDay t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: AppColors.softShadow,
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Obx(() {
                final emps = controller.availableEmployees;
                final hasEmpInList = editEmployeId.value != null &&
                    emps.any((e) => e.id.toString() == editEmployeId.value.toString());
                final validStatuts = ['prevue', 'faite', 'annulee', 'retardee'];
                final currentStatut = validStatuts.contains(editStatut.value)
                    ? editStatut.value
                    : 'prevue';

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Modifier la séance'.tr,
                      style: AppTextStyles.iosTitle3.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      session.title,
                      style: AppTextStyles.iosFootnote.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 18),

                    // Date
                    Text('Date'.tr, style: AppTextStyles.fieldLabel),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () async {
                        final initial = DateTime.tryParse(editDate.value) ?? DateTime.now();
                        final picked = await AppDatePicker.show(
                          context: ctx,
                          initialDate: initial,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          editDate.value =
                              '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                        }
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.fieldBackground,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                editDate.value,
                                style: AppTextStyles.bodyMedium,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.primary),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Heures début / fin
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Heure de début'.tr, style: AppTextStyles.fieldLabel),
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: () async {
                                  final picked = await showTimePicker(
                                    context: ctx,
                                    initialTime: parseTime(editDebut.value),
                                  );
                                  if (picked != null) {
                                    editDebut.value = formatTime(picked);
                                  }
                                },
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: AppColors.fieldBackground,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          editDebut.value,
                                          style: AppTextStyles.bodyMedium,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.access_time_rounded, size: 18, color: AppColors.primary),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Heure de fin'.tr, style: AppTextStyles.fieldLabel),
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: () async {
                                  final picked = await showTimePicker(
                                    context: ctx,
                                    initialTime: parseTime(editFin.value),
                                  );
                                  if (picked != null) {
                                    editFin.value = formatTime(picked);
                                  }
                                },
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: AppColors.fieldBackground,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          editFin.value,
                                          style: AppTextStyles.bodyMedium,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.access_time_rounded, size: 18, color: AppColors.primary),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Statut
                    Text('Statut'.tr, style: AppTextStyles.fieldLabel),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: currentStatut,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.fieldBackground,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                      items: [
                        DropdownMenuItem(value: 'prevue', child: Text('Prévue'.tr)),
                        DropdownMenuItem(value: 'faite', child: Text('Faite'.tr)),
                        DropdownMenuItem(value: 'annulee', child: Text('Annulée'.tr)),
                        DropdownMenuItem(value: 'retardee', child: Text('Retardée'.tr)),
                      ],
                      onChanged: (val) {
                        if (val != null) editStatut.value = val;
                      },
                    ),
                    const SizedBox(height: 14),

                    // Praticien assigné
                    if (emps.isNotEmpty) ...[
                      Text('Praticien assigné'.tr, style: AppTextStyles.fieldLabel),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String?>(
                        isExpanded: true,
                        initialValue: hasEmpInList ? editEmployeId.value.toString() : null,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.fieldBackground,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Non assigné'.tr),
                          ),
                          ...emps.map(
                            (e) => DropdownMenuItem<String?>(
                              value: e.id.toString(),
                              child: Text(
                                '${e.fullName} (${e.role.tr})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (val) => editEmployeId.value = val,
                      ),
                      const SizedBox(height: 18),
                    ],

                    ElevatedButton(
                      onPressed: controller.isMutatingSession.value
                          ? null
                          : () async {
                              final ok = await controller.updateSession(
                                session,
                                date: editDate.value,
                                heureDebut: editDebut.value,
                                heureFin: editFin.value,
                                statut: editStatut.value,
                                employeId: editEmployeId.value,
                              );
                              if (ok && ctx.mounted) {
                                Navigator.pop(ctx);
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: controller.isMutatingSession.value
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Enregistrer les modifications'.tr,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDeleteSession(
    BuildContext context,
    AgendaSessionItem session,
  ) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Supprimer la séance ?'.tr),
        content: Text(
          '${'Voulez-vous vraiment supprimer cette séance'.tr} (${session.date} • ${TimeUtils.formatShortTime(session.heureDebut)} - ${TimeUtils.formatShortTime(session.heureFin)}) ? ${'Cette action est irréversible.'.tr}',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('Annuler'.tr),
          ),
          ElevatedButton(
            onPressed: () async {
              Get.back();
              await controller.deleteSession(session);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text('Supprimer'.tr),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(AgendaSessionItem session) {
    final s = session.statut.toLowerCase();
    if (s == 'faite' || s == 'fait' || s == 'terminee') {
      return StatusBadge.present(label: session.statutLabel.tr);
    }
    if (s == 'annulee' || s == 'absent') {
      return StatusBadge.absent(label: session.statutLabel.tr);
    }
    return StatusBadge.custom(
      label: session.statutLabel.tr,
      color: AppColors.primary,
    );
  }
}
