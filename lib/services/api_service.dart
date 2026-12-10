import 'package:dio/dio.dart';

import 'session_service.dart';

class ApiService {
  // Configure o servidor sem editar o código:
  // flutter run --dart-define=API_BASE_URL=http://192.168.0.10:8000/api/v1/
  // Emulador Android usa 10.0.2.2; celular físico precisa do IP/host acessível.
  // Em produção, utilize HTTPS.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1/',
  );

  final SessionService session;
  late final Dio dio;

  ApiService({SessionService? session})
    : session = session ?? SessionService() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    // Anexa o token salvo nas rotas que exigem autenticação.
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await this.session.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await dio.post(
      'auth/login',
      data: {
        'email': email.trim(),
        'password': password,
        'dispositivo': 'SOS Trabalho Android',
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> adminLogin({
    required String email,
    required String password,
    required String code,
  }) async {
    final response = await dio.post(
      'auth/admin-login',
      data: {
        'email': email.trim(),
        'password': password,
        'code': code.trim(),
        'dispositivo': 'SOS Trabalho Admin Flutter',
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> register({
    required String tipo,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    String? cpf,
    String? cnpj,
    String? telefone,
  }) async {
    final payload = <String, dynamic>{
      'tipo': tipo,
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
      'password_confirmation': passwordConfirmation,
      'dispositivo': 'SOS Trabalho Android',
    };
    if (cpf != null && cpf.isNotEmpty) payload['cpf'] = cpf;
    if (cnpj != null && cnpj.isNotEmpty) payload['cnpj'] = cnpj;
    if (telefone != null && telefone.isNotEmpty) payload['telefone'] = telefone;

    final response = await dio.post('auth/register', data: payload);
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> sendChatbotMessage({
    required String message,
    required String sessionId,
  }) async {
    final response = await dio.post(
      'chatbot/message',
      data: {'message': message, 'session_id': sessionId},
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> firebaseExchange({
    required String idToken,
    required String provider,
    Map<String, String>? profile,
  }) async {
    final payload = <String, dynamic>{
      'id_token': idToken,
      'provider': provider,
      'dispositivo': 'SOS Trabalho Android',
    };
    if (profile != null) payload['profile'] = profile;
    final response = await dio.post('auth/firebase/exchange', data: payload);
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String token,
    required String password,
    required String passwordConfirmation,
  }) => post(
    'auth/reset-password',
    data: {
      'email': email.trim(),
      'token': token.trim(),
      'password': password,
      'password_confirmation': passwordConfirmation,
    },
  );

  Future<Map<String, dynamic>> me() async {
    final response = await dio.get('me');
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<void> logout() async {
    await dio.post('auth/logout');
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final response = await dio.get(path, queryParameters: queryParameters);
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> post(String path, {Object? data}) async {
    final response = await dio.post(path, data: data);
    return response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> put(String path, {Object? data}) async {
    final response = await dio.put(path, data: data);
    return response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> patch(String path, {Object? data}) async {
    final response = await dio.patch(path, data: data);
    return response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> delete(String path) async {
    final response = await dio.delete(path);
    return response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
  }

  Future<List<Map<String, dynamic>>> getList(
    String path, {
    Map<String, dynamic>? queryParameters,
    String key = 'data',
  }) async {
    final response = await dio.get(path, queryParameters: queryParameters);
    final body = response.data;
    if (body is! Map || body[key] is! List) return <Map<String, dynamic>>[];
    return (body[key] as List)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }
}
