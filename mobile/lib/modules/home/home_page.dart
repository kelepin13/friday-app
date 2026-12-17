import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes.dart';
import '../../services/push_service.dart';
import '../ai/analyze_view.dart';
import '../applications/applications_view.dart';
import '../dashboard/dashboard_view.dart';
import '../friday/chat_view.dart';
import '../friday/today_view.dart';
import '../profile/profile_view.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.put(HomeController());
    Get.put(TodayController());
    Get.put(ChatController());
    Get.put(DashboardController());
    Get.put(ApplicationsController());
    Get.put(AnalyzeController());
    Get.put(ProfileController());
  }
}

class HomeController extends GetxController {
  final tab = 0.obs;

  @override
  void onReady() {
    super.onReady();
    if (!Get.isRegistered<PushService>()) return;
    final push = Get.find<PushService>();
    push.register();
    // Opened from a notification: show the inbox (the app may have been closed).
    if (push.opened.value != null) _openFromPush();
    ever(push.opened, (m) {
      if (m != null) _openFromPush();
    });
  }

  void _openFromPush() {
    Get.find<PushService>().opened.value = null;
    Get.toNamed(AppRoutes.notifications);
  }
}

class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  static const _titles = ['Today', 'Friday', 'Applications', 'Dashboard', 'AI job analyzer'];

  @override
  Widget build(BuildContext context) {
    final push = Get.isRegistered<PushService>() ? Get.find<PushService>() : null;
    return Obx(() {
      final tab = controller.tab.value;
      final unread = push?.unread.value ?? 0;
      return Scaffold(
        appBar: AppBar(
          title: Text(_titles[tab]),
          actions: [
            if (tab == 1)
              IconButton(
                tooltip: 'New conversation',
                icon: const Icon(Icons.refresh),
                onPressed: () => Get.find<ChatController>().reset(),
              ),
            IconButton(
              tooltip: 'Notifications',
              onPressed: () => Get.toNamed(AppRoutes.notifications),
              icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications_none)),
            ),
            IconButton(tooltip: 'Profile', onPressed: () => Get.to(() => const _ProfilePage()), icon: const Icon(Icons.person_outline)),
          ],
        ),
        body: IndexedStack(
          index: tab,
          children: const [TodayView(), ChatView(), ApplicationsView(), DashboardView(), AnalyzeView()],
        ),
        floatingActionButton: tab == 2 || tab == 3
            ? FloatingActionButton.extended(
                onPressed: () => Get.toNamed(AppRoutes.form),
                icon: const Icon(Icons.add),
                label: const Text('Add job'),
              )
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => controller.tab.value = i,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.wb_sunny_outlined), selectedIcon: Icon(Icons.wb_sunny), label: 'Today'),
            NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'Friday'),
            NavigationDestination(icon: Icon(Icons.list_alt_outlined), selectedIcon: Icon(Icons.list_alt), label: 'Jobs'),
            NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Stats'),
            NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: 'AI'),
          ],
        ),
      );
    });
  }
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage();
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Profile')), body: const ProfileView());
}
