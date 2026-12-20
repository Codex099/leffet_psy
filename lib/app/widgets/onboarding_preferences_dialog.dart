import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../services/language_service.dart';
import '../services/notification_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Boîte de dialogue affichée au tout premier lancement de l'application
/// pour choisir la langue et le type de rappel des séances de l'agenda.
class OnboardingPreferencesDialog extends StatefulWidget {
  const OnboardingPreferencesDialog({super.key});

  static bool _isShowing = false;

  /// Affiche le dialogue uniquement si l'onboarding initial n'a pas encore été complété.
  static Future<void> showIfNeeded() async {
    if (NotificationService.onboardingCompleted.value) {
      await NotificationService.ensurePermissionsIfNeeded();
      return;
    }
    if (_isShowing) return;
    if (Get.isDialogOpen == true) return;

    _isShowing = true;
    try {
      await Get.dialog(
        const OnboardingPreferencesDialog(),
        barrierDismissible: false,
      );
    } finally {
      _isShowing = false;
    }
  }

  @override
  State<OnboardingPreferencesDialog> createState() =>
      _OnboardingPreferencesDialogState();
}

class _OnboardingPreferencesDialogState
    extends State<OnboardingPreferencesDialog> {
  late String _selectedLang;
  late String _selectedReminderOption; // 'both' | '24h' | '1h' | 'off'
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedLang = LanguageService.isArabic ? 'ar' : 'fr';
    _selectedReminderOption = NotificationService.notificationsEnabled.value
        ? NotificationService.reminderMode.value
        : 'off';
  }

  Future<void> _selectLanguage(String code) async {
    HapticFeedback.selectionClick();
    setState(() => _selectedLang = code);
    final locale =
        code == 'ar' ? const Locale('ar', 'DZ') : const Locale('fr', 'FR');
    await LanguageService.setLocale(locale);
  }

  Future<void> _confirmAndSave() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    HapticFeedback.mediumImpact();

    try {
      if (_selectedReminderOption == 'off') {
        await NotificationService.setEnabled(false);
      } else {
        await NotificationService.setEnabled(true);
        await NotificationService.setReminderMode(_selectedReminderOption);
      }
      await NotificationService.completeOnboarding();
    } finally {
      if (mounted) {
        Get.back();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = _selectedLang == 'ar';

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: AppColors.softShadow,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: AppColors.oceanGradient,
                      shape: BoxShape.circle,
                      boxShadow: AppColors.softShadow,
                    ),
                    child: const Icon(
                      Icons.tune_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Configuration initiale'.tr,
                  style: AppTextStyles.iosTitle2.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'Choisissez votre langue et vos rappels d\'agenda. Vous pourrez modifier ces choix dans Mon Profil.'.tr,
                  style: AppTextStyles.iosFootnote.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),

                // ── 1. Choix de la langue ──
                Text(
                  'Langue de l\'application'.tr,
                  style: AppTextStyles.iosCaption1.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildLangOption(
                        code: 'ar',
                        label: 'العربية',
                        isSelected: _selectedLang == 'ar',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildLangOption(
                        code: 'fr',
                        label: 'Français',
                        isSelected: _selectedLang == 'fr',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // ── 2. Choix du type de rappel ──
                Text(
                  'Rappels de séances (Agenda)'.tr,
                  style: AppTextStyles.iosCaption1.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                _buildReminderTile(
                  value: ReminderModes.both,
                  title: '24h et 1h avant'.tr,
                  subtitle: 'Rappel la veille et 1h avant la séance'.tr,
                  icon: Icons.notifications_active_rounded,
                ),
                const SizedBox(height: 8),
                _buildReminderTile(
                  value: ReminderModes.before24h,
                  title: '24h avant uniquement'.tr,
                  subtitle: 'Un rappel la veille de la séance'.tr,
                  icon: Icons.event_available_rounded,
                ),
                const SizedBox(height: 8),
                _buildReminderTile(
                  value: ReminderModes.before1h,
                  title: '1h avant uniquement'.tr,
                  subtitle: 'Un rappel juste avant la séance'.tr,
                  icon: Icons.schedule_rounded,
                ),
                const SizedBox(height: 8),
                _buildReminderTile(
                  value: 'off',
                  title: 'Désactiver les rappels'.tr,
                  subtitle: 'Aucune notification planifiée'.tr,
                  icon: Icons.notifications_off_outlined,
                ),
                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed: _isSaving ? null : _confirmAndSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Continuer'.tr,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLangOption({
    required String code,
    required String label,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () => _selectLanguage(code),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.1)
              : AppColors.fieldBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.5 : 0.8,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 18,
              color: isSelected ? AppColors.primary : AppColors.textTertiary,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: AppTextStyles.iosSubhead.copyWith(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppColors.primary : AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReminderTile({
    required String value,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final isSelected = _selectedReminderOption == value;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedReminderOption = value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.08)
              : AppColors.fieldBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.borderLight,
            width: isSelected ? 1.4 : 0.8,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.iosSubhead.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: AppTextStyles.iosCaption2.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 20,
              color: isSelected ? AppColors.primary : AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
