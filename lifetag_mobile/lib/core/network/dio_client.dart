import 'package:dio/dio.dart';
import '../persistence/persistence_service.dart';

class DioClient {
  final Dio dio;
  final PersistenceService persistenceService;

  DioClient({
    required String baseUrl,
    required this.persistenceService,
  }) : dio = Dio(
          BaseOptions(
            baseUrl: baseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 15),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = persistenceService.getToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) {
          // Basic error logging
          print('Dio Error: ${e.message}');
          return handler.next(e);
        },
      ),
    );
  }
}
