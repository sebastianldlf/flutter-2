import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class ApiService {
  late Dio _dio;
  static final ApiService _instance = ApiService._internal();
  
  factory ApiService() => _instance;
  
  ApiService._internal() {
    _dio = Dio(BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      validateStatus: (status) {
        return status != null && status < 500;
      },
    ));
    
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        try {
          options.headers.removeWhere((key, value) => value == null);
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('auth_token');
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
        } catch (e) {
          debugPrint('Error al limpiar headers: $e');
        }
        return handler.next(options);
      },
      onError: (error, handler) {
        try {
          if (error.response?.statusCode == 401) {
            _clearAuth();
          }
        } catch (e) {
          debugPrint('Error al limpiar auth: $e');
        }
        return handler.next(error);
      },
    ));
  }
  
  Future<void> _clearAuth() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_data');
  }
  
  // Función para limpiar valores null de los datos antes de enviarlos
  Map<String, dynamic> _removeNullValues(Map<String, dynamic> data) {
    final cleaned = <String, dynamic>{};
    data.forEach((key, value) {
      // Solo eliminar si es null, no si es string vacío u otros valores
      if (value != null) {
        if (value is Map) {
          cleaned[key] = _removeNullValues(value as Map<String, dynamic>);
        } else if (value is List) {
          // Mantener listas aunque estén vacías
          cleaned[key] = value;
        } else {
          cleaned[key] = value;
        }
      }
    });
    return cleaned;
  }
  
  // Auth
  Future<Response> register(String email, String password) async {
    // Validar que email y password no sean null o vacíos
    if (email.isEmpty || password.isEmpty) {
      throw DioException(
        requestOptions: RequestOptions(path: ApiConfig.authRegister),
        error: 'Email y contraseña son requeridos',
      );
    }
    
    // Crear datos sin usar _removeNullValues para asegurar que se envíen
    final data = {
      'email': email.trim(),
      'password': password,
    };
    
    debugPrint('Register request to: ${ApiConfig.baseUrl}${ApiConfig.authRegister}');
    debugPrint('Register data: $data');
    
    try {
      final response = await _dio.post(
        ApiConfig.authRegister,
        data: data,
        options: Options(
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      
      debugPrint('Register response status: ${response.statusCode}');
      debugPrint('Register response data: ${response.data}');
      
      return response;
    } catch (e) {
      debugPrint('Register error: $e');
      if (e is DioException) {
        debugPrint('DioException type: ${e.type}');
        debugPrint('DioException response: ${e.response?.data}');
        debugPrint('DioException statusCode: ${e.response?.statusCode}');
        
        // Si es error de conexión, agregar más información
        if (e.type == DioExceptionType.connectionError) {
          debugPrint('ERROR DE CONEXIÓN:');
          debugPrint('  - Verifica que el servidor esté corriendo en: ${ApiConfig.baseUrl}');
          debugPrint('  - Para web, el servidor debe tener CORS habilitado');
          debugPrint('  - Prueba abrir en el navegador: ${ApiConfig.baseUrl}/auth/register');
        }
      }
      rethrow;
    }
  }
  
  Future<Response> login(String email, String password) async {
    // Validar que email y password no sean null o vacíos
    if (email.isEmpty || password.isEmpty) {
      throw DioException(
        requestOptions: RequestOptions(path: ApiConfig.authLogin),
        error: 'Email y contraseña son requeridos',
      );
    }
    
    final data = _removeNullValues({
      'email': email.trim(),
      'password': password,
    });
    
    return await _dio.post(
      ApiConfig.authLogin,
      data: data,
      options: Options(
        validateStatus: (status) => status != null && status < 500,
      ),
    );
  }
  
  // User & Wallet
  Future<Response> getMe() async {
    return await _dio.get(ApiConfig.apiMe);
  }
  
  Future<Response> getWallet() async {
    return await _dio.get(ApiConfig.apiWallet);
  }
  
  Future<Response> getBalance() async {
    return await _dio.get(ApiConfig.apiBalance);
  }
  
  // Transactions
  Future<Response> getTransactions({
    String? source,
    int? limit,
    String? status,
    String? direction,
    String? fingerprint,
  }) async {
    final queryParams = <String, dynamic>{};
    if (source != null) queryParams['source'] = source;
    if (limit != null) queryParams['limit'] = limit;
    if (status != null) queryParams['status'] = status;
    if (direction != null) queryParams['direction'] = direction;
    if (fingerprint != null) queryParams['fingerprint'] = fingerprint;
    
    return await _dio.get(ApiConfig.apiTransactions, queryParameters: queryParams);
  }
  
  Future<Response> sendUSDT(String to, String amount) async {
    final data = _removeNullValues({
      'to': to,
      'amount': amount,
    });
    return await _dio.post(ApiConfig.apiSend, data: data);
  }
  
  // Staking
  Future<Response> getStakes() async {
    return await _dio.get(ApiConfig.apiStakes);
  }
  
  Future<Response> createStake(double amountUsdt, int dailyRateBp) async {
    final data = _removeNullValues({
      'amount_usdt': amountUsdt,
      'daily_rate_bp': dailyRateBp,
    });
    return await _dio.post(ApiConfig.apiStakes, data: data);
  }
  
  Future<Response> claimStake(String stakeId) async {
    return await _dio.post('${ApiConfig.apiStakeClaim}/$stakeId/claim');
  }
  
  Future<Response> closeStake(String stakeId) async {
    return await _dio.post('${ApiConfig.apiStakeClose}/$stakeId/close');
  }
  
  // News
  Future<Response> getNews({int? limit, String? category}) async {
    final queryParams = <String, dynamic>{};
    if (limit != null) queryParams['limit'] = limit;
    if (category != null) queryParams['category'] = category;
    
    return await _dio.get(ApiConfig.apiNews, queryParameters: queryParams);
  }
  
  Future<Response> getNewsById(String id) async {
    return await _dio.get('${ApiConfig.apiNews}/$id');
  }
  
  Future<Response> createNews({
    required String title,
    required String category,
    required String link,
    String? image,
    required String economicImpact,
  }) async {
    final data = <String, dynamic>{
      'title': title,
      'category': category,
      'link': link,
      'economicImpact': economicImpact,
    };
    if (image != null && image.isNotEmpty) {
      data['image'] = image;
    }
    
    final cleanedData = _removeNullValues(data);
    return await _dio.post(ApiConfig.apiNews, data: cleanedData);
  }
  
  Future<Response> updateNews(String id, {
    String? title,
    String? category,
    String? link,
    String? image,
    String? economicImpact,
  }) async {
    final data = <String, dynamic>{};
    if (title != null) data['title'] = title;
    if (category != null) data['category'] = category;
    if (link != null) data['link'] = link;
    if (image != null) data['image'] = image;
    if (economicImpact != null) data['economicImpact'] = economicImpact;
    
    final cleanedData = _removeNullValues(data);
    return await _dio.put('${ApiConfig.apiNews}/$id', data: cleanedData);
  }
  
  Future<Response> deleteNews(String id) async {
    return await _dio.delete('${ApiConfig.apiNews}/$id');
  }
  
  Future<Response> getNewsCategories() async {
    return await _dio.get(ApiConfig.apiNewsCategories);
  }
}

