import 'package:dio/dio.dart';

import '../../core/api_client.dart';
import 'notification_models.dart';

class NotificationRepository {
  final Dio _dio = ApiClient.instance.dio;

  Future<NotificationResult> fetch() async {
    final res = await _dio.get('/notifications');
    final body = Map<String, dynamic>.from(res.data as Map);
    final items = (body['data'] as List)
        .map(
          (e) => NotificationItem.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
    final unread = (body['unread_count'] as num?)?.toInt() ?? 0;
    return NotificationResult(items, unread);
  }

  Future<void> markRead(String id) async {
    await _dio.post('/notifications/$id/read');
  }

  Future<void> markAllRead() async {
    await _dio.post('/notifications/read-all');
  }
}
