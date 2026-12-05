import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../notifications/notification_provider.dart';
import '../notifications/notifications_screen.dart';
import 'donor_history_screen.dart';
import 'donor_home_screen.dart';
import 'donor_profile_screen.dart';
import 'donor_provider.dart';

class DonorShell extends StatefulWidget {
  const DonorShell({super.key});

  @override
  State<DonorShell> createState() => _DonorShellState();
}

class _DonorShellState extends State<DonorShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DonorProvider()..load()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()..start()),
      ],
      child: Scaffold(
        body: SafeArea(
          child: IndexedStack(
            index: _index,
            children: [
              DonorHomeScreen(onOpenProfile: () => setState(() => _index = 3)),
              const DonorHistoryScreen(),
              const NotificationsScreen(),
              const DonorProfileScreen(),
            ],
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Consumer<NotificationProvider>(
            builder: (context, notifications, _) => NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Beranda',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.history),
                  selectedIcon: Icon(Icons.history_toggle_off),
                  label: 'Riwayat',
                ),
                NavigationDestination(
                  icon: NotificationBell(
                    count: notifications.unreadCount,
                    selected: false,
                  ),
                  selectedIcon: NotificationBell(
                    count: notifications.unreadCount,
                    selected: true,
                  ),
                  label: 'Notifikasi',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Profil',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
