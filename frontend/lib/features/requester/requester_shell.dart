import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../notifications/notification_provider.dart';
import '../notifications/notifications_screen.dart';
import 'requester_account_screen.dart';
import 'requester_home_screen.dart';
import 'requester_provider.dart';

class RequesterShell extends StatefulWidget {
  const RequesterShell({super.key});

  @override
  State<RequesterShell> createState() => _RequesterShellState();
}

class _RequesterShellState extends State<RequesterShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => RequesterProvider()..load()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()..start()),
      ],
      child: Scaffold(
        body: SafeArea(
          child: IndexedStack(
            index: _index,
            children: const [
              RequesterHomeScreen(),
              NotificationsScreen(),
              RequesterAccountScreen(),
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
                  icon: Icon(Icons.water_drop_outlined),
                  selectedIcon: Icon(Icons.water_drop),
                  label: 'Permintaan',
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
                  label: 'Akun',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
