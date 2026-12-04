import 'package:caminhandojuntos/services/base_api_service.dart';
import 'package:caminhandojuntos/services/secure_storage_service.dart';

class AuthApiClient extends BaseApiService {
  final SecureStorageService _secureStorage = SecureStorageService();

  Future<Map<String, dynamic>> login(String phone, String pin) async {
    try {
      final response = await post('/auth/login', {
        'phone': phone,
        'pin': pin,
      });
      if (response is Map) {
        final data = Map<String, dynamic>.from(response);
        if (data.containsKey('token')) {
          await _secureStorage.write('auth_token', data['token'].toString());
        }
        return data;
      }
      throw Exception('Resposta inválida do servidor no login.');
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> registerProfile(Map<String, dynamic> profileData) async {
    try {
      final token = await _secureStorage.read('auth_token');
      final headers = {
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final response = await post('/users/register', profileData, headers: headers);
      if (response is Map) {
        return Map<String, dynamic>.from(response);
      }
      return {'success': true};
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> fetchProgress() async {
    try {
      final token = await _secureStorage.read('auth_token');
      final headers = {
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final response = await get('/user/progress', headers: headers);
      if (response is Map) {
        return Map<String, dynamic>.from(response);
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }
}
