import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart' hide Response;
import '../config/api_config.dart';
import '../routes/app_routes.dart';
import '../utils/error_translator.dart';
import 'cache_manager.dart';
import 'notification_service.dart';
import 'persistent_cache_service.dart';

/// Client Dio centralisé avec intercepteurs JWT.
/// - Injecte automatiquement le token Bearer dans chaque requête
/// - Gère les 401 : déconnexion automatique + redirection login
/// - Gère les timeouts et erreurs réseau
class DioClient {
 static Dio? _instance;
  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static Dio get instance {
    _instance ??= _createDio();
    return _instance!;
  }

  static Dio _createDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout:
            const Duration(milliseconds: ApiConfig.connectTimeoutMs),
        receiveTimeout:
            const Duration(milliseconds: ApiConfig.receiveTimeoutMs),
        sendTimeout: const Duration(milliseconds: ApiConfig.sendTimeoutMs),
        headers: {
          'Content-Type': ApiConfig.contentType,
          'ngrok-skip-browser-warning': 'true',
        },
       responseType: ResponseType.json,
      ),
    );

    dio.interceptors.addAll([
      _PutToPatchInterceptor(),
      _AuthInterceptor(_storage),
      _RetryInterceptor(dio),
      _ErrorInterceptor(),
      if (const bool.fromEnvironment('dart.vm.product') == false)
        LogInterceptor(
          requestHeader: false,
          responseHeader: false,
          requestBody: false,
          responseBody: false,
          error: true,
        ),
    ]);

    return dio;
  }

  /// Réinitialise l'instance (après logout)
  static void reset() {
    _instance = null;
  }
}

/// Intercepteur qui convertit toutes les requêtes PUT en PATCH.
/// Nécessaire pour contourner les proxys/tunnels (Cloudflare) qui bloquent PUT.
class _PutToPatchInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.method.toUpperCase() == 'PUT') {
     options.method = 'PATCH';
   }
    handler.next(options);
  }
}

/// Intercepteur d'authentification JWT.
/// Lit le token depuis flutter_secure_storage et l'ajoute à chaque requête.
class _AuthInterceptor extends Interceptor {
 final FlutterSecureStorage _storage;

  _AuthInterceptor(this._storage);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _storage.read(key: ApiConfig.secureKeyToken);
    if (token != null && token.isNotEmpty) {
      options.headers[ApiConfig.headerAuthorization] =
          '${ApiConfig.tokenPrefix}$token';
   }
    handler.next(options);
  }

  static bool _isHandlingUnauthorized = false;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final isLoginRequest = err.requestOptions.path.contains(ApiConfig.authLogin);
    if (err.response?.statusCode == 401 && !isLoginRequest) {
      // Token expiré ou invalide : déconnexion automatique sécurisée sans boucle
      _handleUnauthorized();
    }
    handler.next(err);
  }

  Future<void> _handleUnauthorized() async {
    // Si déjà sur la page de login ou si une redirection est déjà en cours, ignorer
    if (_isHandlingUnauthorized || Get.currentRoute == AppRoutes.login) {
      return;
    }
    _isHandlingUnauthorized = true;
    try {
      await _storage.delete(key: ApiConfig.secureKeyToken);
      await _storage.delete(key: ApiConfig.secureKeyUser);
      AppCacheManager.clearAll();
      await PersistentCacheService.clearAll();
      await NotificationService.cancelAll();
      DioClient.reset();
      if (Get.currentRoute != AppRoutes.login) {
        Get.offAllNamed(AppRoutes.login);
      }
    } finally {
      Future.delayed(const Duration(seconds: 2), () {
        _isHandlingUnauthorized = false;
      });
    }
  }
}

/// Intercepteur de retry automatique pour les cold starts (Vercel serverless sleep).
/// Si une requête GET échoue avec un code >= 500 ou un timeout, réessaye une fois après 800ms.
class _RetryInterceptor extends Interceptor {
  final Dio _dio;
  _RetryInterceptor(this._dio);

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final isGet = err.requestOptions.method.toUpperCase() == 'GET';
    final isServerOrTimeout = err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        (err.response?.statusCode != null && err.response!.statusCode! >= 500);

    final alreadyRetried = err.requestOptions.extra['retried'] == true;

    if (isGet && isServerOrTimeout && !alreadyRetried) {
      err.requestOptions.extra['retried'] = true;
      try {
        await Future.delayed(const Duration(milliseconds: 1500));
        final response = await _dio.fetch(err.requestOptions);
        return handler.resolve(response);
      } catch (e) {
        if (e is DioException) {
          return handler.next(e);
        }
      }
    }
    handler.next(err);
  }
}

/// Intercepteur d'erreurs pour normalisation des messages d'erreur.
class _ErrorInterceptor extends Interceptor {
 @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // Normalise le message d'erreur
    String message;
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        message = 'Délai d\'attente dépassé. Vérifiez votre connexion.';
       break;
      case DioExceptionType.connectionError:
        message = 'Impossible de se connecter au serveur.';
       break;
      case DioExceptionType.badResponse:
        final status = err.response?.statusCode;
        final rawData = err.response?.data;
        final detail = rawData is Map ? rawData['detail'] : null;
        String? detailText;
        if (detail is String && detail.trim().isNotEmpty) {
          detailText = detail;
        } else if (detail is List) {
          detailText = detail
              .map((e) => e is Map ? (e['msg']?.toString() ?? e.toString()) : e.toString())
              .join(', ');
        } else if (detail != null) {
          detailText = detail.toString();
        }

        if (status == 403) {
          message = detailText ?? 'Accès refusé pour cette action.';
        } else if (status == 404) {
          message = detailText ?? 'Ressource introuvable.';
        } else if (status != null && status >= 500) {
          message = 'Erreur serveur. Veuillez réessayer.';
        } else {
          message = detailText ?? 'Une erreur est survenue.';
        }
        break;
      default:
        message = 'Erreur réseau. Vérifiez votre connexion.';
   }

    // Recrée l'exception avec le message normalisé
    handler.next(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: message,
        message: message,
      ),
    );
  }
}

/// Extension utilitaire pour extraire un message d'erreur d'une DioException
extension DioErrorMessage on DioException {
  String get errorMessage => ErrorTranslator.translate(this);
}
