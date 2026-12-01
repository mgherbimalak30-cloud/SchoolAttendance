import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  late Dio _dio;
  String _baseUrl = AppConstants.defaultBaseUrl;

  ApiService._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 45),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    // Initialiser l'intercepteur de jeton et de journalisation
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString(AppConstants.tokenKey);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) {
          if (kDebugMode) {
            print('[API ERROR] ${e.requestOptions.method} ${e.requestOptions.uri}');
            print('[STATUS] ${e.response?.statusCode}');
            print('[BODY] ${e.response?.data}');
          }
          return handler.next(e);
        },
      ),
    );
  }

  Dio get client => _dio;

  Future<void> updateBaseUrl(String newUrl) async {
    _baseUrl = newUrl;
    _dio.options.baseUrl = newUrl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.baseUrlKey, newUrl);
  }

  Future<void> initBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(AppConstants.baseUrlKey);
    if (savedUrl != null && savedUrl.isNotEmpty) {
      _baseUrl = savedUrl;
      _dio.options.baseUrl = savedUrl;
    } else {
      // Détection automatique pour Android Emulator vs Desktop/Web
      if (!kIsWeb && Platform.isAndroid) {
        _baseUrl = AppConstants.androidEmulatorBaseUrl;
        _dio.options.baseUrl = AppConstants.androidEmulatorBaseUrl;
      }
    }
  }

  String extractErrorMessage(dynamic error) {
    if (error is DioException) {
      if (error.response != null && error.response?.data != null) {
        final data = error.response?.data;
        if (data is Map<String, dynamic>) {
          if (data.containsKey('message')) {
            // S'il y a des erreurs de validation détaillées
            if (data.containsKey('errors') && data['errors'] is Map) {
              final errorsMap = data['errors'] as Map;
              final firstKey = errorsMap.keys.first;
              final firstErrorList = errorsMap[firstKey];
              if (firstErrorList is List && firstErrorList.isNotEmpty) {
                return '${data['message']}: ${firstErrorList.first}';
              }
            }
            return data['message'].toString();
          }
        }
      }
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'Délai d\'attente dépassé. Vérifiez votre connexion au serveur.';
        case DioExceptionType.connectionError:
          return 'Impossible de contacter le serveur Laravel ($_baseUrl). Vérifiez qu\'il est bien lancé (php artisan serve).';
        default:
          return 'Erreur de communication (${error.message})';
      }
    }
    return error.toString();
  }
}
