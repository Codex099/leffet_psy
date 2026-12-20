import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'app.dart';
import 'app/services/language_service.dart';
import 'app/services/notification_service.dart';
import 'app/services/persistent_cache_service.dart';
import 'app/services/app_update_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Charger automatiquement les variables d'environnement depuis .env
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("Info: .env non chargé ($e)");
  }

  // Optimisation de la mémoire cache d'images (Pro Dev Best Practice)
  // Évite les fuites de mémoire et les micro-saccades lors du défilement des listes avec photos
  PaintingBinding.instance.imageCache.maximumSizeBytes = 64 * 1024 * 1024; // 64 MB
  PaintingBinding.instance.imageCache.maximumSize = 150; // max 150 images décodées en RAM

  await initializeDateFormatting('fr_FR', null);
  await initializeDateFormatting('ar_DZ', null);
  await initializeDateFormatting('ar', null);

  // Initialiser le cache persistant (SharedPreferences) avant tout
  await PersistentCacheService.init();

  // Initialiser les notifications locales et charger les préférences de rappel
  await NotificationService.init();

  // Initialiser la version de l'application depuis pubspec.yaml
  await AppUpdateService.initVersion();

  // Charger la langue stockée en mémoire persistante
  final initialLocale = await LanguageService.getSavedLocale();

  runApp(PsyCareApp(initialLocale: initialLocale));
}


