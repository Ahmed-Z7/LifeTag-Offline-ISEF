import 'package:dio/dio.dart';
import '../../../core/network/dio_client.dart';
import 'package:flutter/foundation.dart';

class MobileEmergencyService {
  final DioClient _client;

  MobileEmergencyService(this._client);

  Future<Response> acknowledgeSession(int sessionId, int guardianId) async {
    debugPrint('API CALL: Acknowledging session $sessionId for guardian $guardianId');
    return await _client.dio.post(
      '/emergency/acknowledge',
      data: {
        'sessionId': sessionId,
        'guardianId': guardianId,
      },
    );
  }

  Future<Response> closeSession(int sessionId, int guardianId) async {
    debugPrint('API CALL: Closing session $sessionId for guardian $guardianId');
    return await _client.dio.post(
      '/emergency/close',
      data: {
        'sessionId': sessionId,
        'guardianId': guardianId,
      },
    );
  }

  Future<Response> getSessionDetails(int sessionId) async {
    return await _client.dio.get('/emergency/session/$sessionId');
  }

  Future<Response> getActiveSessionByGuardian(int guardianId) async {
    return await _client.dio.get('/emergency/active-session/guardian/$guardianId');
  }

  Future<Response> getMessages(int sessionId) async {
    return await _client.dio.get('/emergency/$sessionId/messages');
  }

  Future<Response> sendMessage(int sessionId, String senderType, String senderName, String content) async {
    return await _client.dio.post(
      '/emergency/message',
      data: {
        'sessionId': sessionId,
        'senderType': senderType,
        'senderName': senderName,
        'content': content,
      },
    );
  }
}
