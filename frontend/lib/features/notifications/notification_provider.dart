import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import 'notification_models.dart';
import 'notification_repository.dart';

class NotificationProvider extends ChangeNotifier {
  final _repo = NotificationRepository();

  Timer? _timer;
  bool _disposed = false;

  List<NotificationItem> items = [];
  int unreadCount = 0;
  bool initialized = false;
  String? error;

  /// Memuat notifikasi lalu memeriksa server tiap 30 detik.
  void start() {
    load();
    _timer?.cancel();
    _timer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => load(silent: true),
    );
  }

  Future<void> load({bool silent = false}) async {
    try {
      final result = await _repo.fetch();
      items = result.items;
      unreadCount = result.unread;
      error = null;
    } catch (e) {
      if (!silent) error = apiErrorMessage(e);
    } finally {
      initialized = true;
      notifyListeners();
    }
  }

  Future<void> markRead(NotificationItem item) async {
    if (item.isRead) return;

    items = [for (final i in items) i.id == item.id ? i.asRead() : i];
    unreadCount = unreadCount > 0 ? unreadCount - 1 : 0;
    notifyListeners();

    try {
      await _repo.markRead(item.id);
    } catch (_) {
      await load(silent: true);
    }
  }

  Future<void> markAllRead() async {
    items = [for (final i in items) i.isRead ? i : i.asRead()];
    unreadCount = 0;
    notifyListeners();

    try {
      await _repo.markAllRead();
    } catch (_) {
      await load(silent: true);
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
