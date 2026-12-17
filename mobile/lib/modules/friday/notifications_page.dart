import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../data/models/friday_models.dart';
import '../../services/auth_service.dart';
import '../../services/push_service.dart';
import '../../widgets/common.dart';
import 'today_view.dart';

const _icons = {
  'briefing': Icons.wb_twilight,
  'reminder': Icons.alarm,
  'weekly': Icons.insights_outlined,
  'job_email': Icons.work_outline,
  'system': Icons.info_outline,
};

class NotificationsController extends GetxController {
  final _friday = Get.find<AuthService>().friday;
  final items = <AppNotificationItem>[].obs;
  final loading = true.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    try {
      final (list, unread) = await _friday.notifications(limit: 100);
      items.assignAll(list);
      if (unread > 0) await _friday.markRead();
      if (Get.isRegistered<PushService>()) Get.find<PushService>().unread.value = 0;
    } catch (e) {
      showError(e);
    } finally {
      loading.value = false;
    }
  }

  void open(AppNotificationItem n) {
    final appId = n.data['application_id'];
    final status = n.data['suggested_status'];
    if (n.kind == 'job_email' && appId != null && appId.isNotEmpty && status != null && status.isNotEmpty) {
      offerStatusChange(appId, statusFromFriday(status), n.title.split(':').first);
      return;
    }
    Get.bottomSheet(
      SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(n.title, style: Get.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            SelectableText(n.body, style: const TextStyle(height: 1.4)),
          ]),
        ),
      ),
      backgroundColor: Get.theme.colorScheme.surface,
      isScrollControlled: true,
    );
  }
}

class NotificationsPage extends GetView<NotificationsController> {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: Obx(() {
        if (controller.loading.value) return const Center(child: CircularProgressIndicator());
        if (controller.items.isEmpty) {
          return const EmptyState(
            icon: Icons.notifications_none,
            title: 'Nothing yet',
            message: 'Your morning briefing, reminders, job emails and weekly report will show up here.',
          );
        }
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView.separated(
            itemCount: controller.items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final n = controller.items[i];
              return ListTile(
                leading: Icon(_icons[n.kind] ?? Icons.notifications_none),
                title: Text(n.title, style: TextStyle(fontWeight: n.read ? FontWeight.normal : FontWeight.w700)),
                subtitle: Text(n.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                trailing: Text(_ago(n.at), style: Theme.of(context).textTheme.bodySmall),
                onTap: () => controller.open(n),
              );
            },
          ),
        );
      }),
    );
  }

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'now';
    if (d.inHours < 1) return '${d.inMinutes}m';
    if (d.inDays < 1) return '${d.inHours}h';
    if (d.inDays < 7) return '${d.inDays}d';
    return '${t.day}/${t.month}';
  }
}
