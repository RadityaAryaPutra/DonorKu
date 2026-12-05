import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'notification_models.dart';
import 'notification_provider.dart';

/// Ikon lonceng dengan lencana jumlah belum dibaca (untuk navigasi bawah).
class NotificationBell extends StatelessWidget {
  const NotificationBell({
    super.key,
    required this.count,
    required this.selected,
  });

  final int count;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: count > 0,
      label: Text(count > 9 ? '9+' : '$count'),
      child: Icon(
        selected ? Icons.notifications : Icons.notifications_outlined,
      ),
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<NotificationProvider>();

    return RefreshIndicator(
      onRefresh: () => context.read<NotificationProvider>().load(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Notifikasi',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              if (data.unreadCount > 0)
                TextButton(
                  onPressed: () =>
                      context.read<NotificationProvider>().markAllRead(),
                  child: const Text('Tandai semua dibaca'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (!data.initialized)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (data.error != null)
            ErrorBanner(data.error!)
          else if (data.items.isEmpty)
            const EmptyState(
              icon: Icons.notifications_none,
              title: 'Belum ada notifikasi',
              message: 'Kabar terbaru tentang permintaan dan tanggapanmu akan muncul di sini.',
            )
          else
            for (final (i, item) in data.items.indexed)
              FadeIn(
                index: i,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _NotificationCard(item: item),
                ),
              ),
        ],
      ),
    );
  }
}

(IconData, Color, Color) _kindStyle(String kind) => switch (kind) {
  'request_verified' => (
    Icons.verified_outlined,
    AppColors.tealSoft,
    AppColors.teal,
  ),
  'request_rejected' => (
    Icons.cancel_outlined,
    AppColors.primarySoft,
    AppColors.primary,
  ),
  'request_expired' => (Icons.schedule, AppColors.amberSoft, AppColors.amber),
  'new_request' => (
    Icons.bloodtype_outlined,
    AppColors.primarySoft,
    AppColors.primary,
  ),
  'donor_willing' => (
    Icons.volunteer_activism_outlined,
    AppColors.tealSoft,
    AppColors.teal,
  ),
  'donor_cancelled' => (
    Icons.person_off_outlined,
    AppColors.amberSoft,
    AppColors.amber,
  ),
  'response_approved' => (
    Icons.thumb_up_alt_outlined,
    AppColors.tealSoft,
    AppColors.teal,
  ),
  'response_rejected' => (
    Icons.info_outline,
    Color(0xFFF0E6E3),
    AppColors.muted,
  ),
  'donation_completed' => (
    Icons.favorite_border,
    AppColors.primarySoft,
    AppColors.primary,
  ),
  _ => (Icons.notifications_none, Color(0xFFF0E6E3), AppColors.muted),
};

String _ago(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays < 7) return '${diff.inDays} hari lalu';
  return formatDate(time);
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item});

  final NotificationItem item;

  @override
  Widget build(BuildContext context) {
    final (icon, background, foreground) = _kindStyle(item.kind);
    final unread = !item.isRead;

    return Material(
      color: unread ? const Color(0xFFFFF7F5) : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => context.read<NotificationProvider>().markRead(item),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: unread ? const Color(0xFFF3C6C1) : AppColors.border,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: foreground),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: unread
                                  ? FontWeight.w800
                                  : FontWeight.w700,
                            ),
                          ),
                        ),
                        if (unread)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(left: 8),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.body,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _ago(item.createdAt),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
