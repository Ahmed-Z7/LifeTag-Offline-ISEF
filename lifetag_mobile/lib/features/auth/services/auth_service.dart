import 'package:dio/dio.dart';
import '../../../core/network/dio_client.dart';

class AuthService {
  final DioClient _client;

  AuthService(this._client);

  Future<Response> login(String email, String password) async {
    return await _client.dio.post('/guardian/signin', data: {
      'email': email,
      'password': password,
    });
  }

  Future<Response> register(String fullName, String email, String password) async {
    return await _client.dio.post('/guardian/signup', data: {
      'fullName': fullName,
      'email': email,
      'password': password,
    });
  }

  Future<Response> updateFcmToken(int guardianId, String fcmToken) async {
    return await _client.dio.put(
      '/guardian/fcm-token',
      data: {
        'guardianId': guardianId,
        'fcmToken': fcmToken,
      },
    );
  }
}
