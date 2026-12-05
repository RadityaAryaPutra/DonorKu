class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    this.readAt,
    this.requestId,
  });

  final String id;
  final String kind;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;
  final int? requestId;

  bool get isRead => readAt != null;

  NotificationItem asRead() => NotificationItem(
    id: id,
    kind: kind,
    title: title,
    body: body,
    createdAt: createdAt,
    requestId: requestId,
    readAt: DateTime.now(),
  );

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    final created = DateTime.tryParse('${json['created_at']}');
    final read = json['read_at'];

    return NotificationItem(
      id: json['id'].toString(),
      kind: (json['kind'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      requestId: json['blood_request_id'] as int?,
      createdAt: created?.toLocal() ?? DateTime.now(),
      readAt: read == null
          ? null
          : (DateTime.tryParse(read.toString())?.toLocal() ?? DateTime.now()),
    );
  }
}

class NotificationResult {
  const NotificationResult(this.items, this.unread);

  final List<NotificationItem> items;
  final int unread;
}
