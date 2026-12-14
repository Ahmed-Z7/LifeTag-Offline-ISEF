import 'package:dio/dio.dart';
import '../../../core/network/dio_client.dart';

class TagService {
  final DioClient _client;

  TagService(this._client);

  Future<Response> linkTag(int guardianId, String tagCode) async {
    return await _client.dio.post(
      '/guardian/link-tag',
      queryParameters: {
        'guardianId': guardianId,
        'tagCode': tagCode,
      },
    );
  }

  Future<Response> delinkTag(int guardianId) async {
    return await _client.dio.post(
      '/guardian/delink-tag',
      queryParameters: {
        'guardianId': guardianId,
      },
    );
  }

  Future<Response> getStatus(int guardianId) async {
    return await _client.dio.get(
      '/guardian/status',
      queryParameters: {
        'guardianId': guardianId,
      },
    );
  }
}
