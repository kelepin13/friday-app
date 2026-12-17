import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes.dart';
import '../../data/models/app_status.dart';
import '../../data/models/models.dart';
import '../../services/app_events.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import '../applications/applications_view.dart';
import '../home/home_page.dart';

class DashboardController extends GetxController {
  final _repo = Get.find<AuthService>().repo;
  final stats = Rxn<ApplicationStats>();
  final loading = true.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
    ever(Get.find<AppEvents>().changed, (_) => load());
  }

  Future<void> load() async {
    error.value = null;
    try {
      stats.value = await _repo.stats();
    } catch (e) {
      error.value = e.toString();
    } finally {
      loading.value = false;
    }
  }
}

class DashboardView extends GetView<DashboardController> {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.loading.value) return const Center(child: CircularProgressIndicator());
      final s = controller.stats.value;
      if (s == null) {
        return EmptyState(
          icon: Icons.cloud_off,
          title: 'Could not load your dashboard',
          message: controller.error.value,
          action: FilledButton(onPressed: controller.load, child: const Text('Retry')),
        );
      }
      if (s.total == 0) {
        return EmptyState(
          icon: Icons.rocket_launch_outlined,
          title: 'Start your job hunt',
          message: 'Add your first application, or paste a job post in the AI tab.',
          action: FilledButton.icon(onPressed: () => Get.toNamed(AppRoutes.form), icon: const Icon(Icons.add), label: const Text('Add job')),
        );
      }
      final name = Get.find<AuthService>().user.value?.name.split(' ').first ?? '';
      return RefreshIndicator(
        onRefresh: controller.load,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), children: [
          Text('Hi $name 👋', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(children: [
            _Kpi(label: 'Applications', value: '${s.total}'),
            _Kpi(label: 'Active', value: '${s.active}'),
            _Kpi(label: 'Response rate', value: '${s.responseRate}%'),
            _Kpi(label: 'Interview rate', value: '${s.interviewRate}%'),
          ]),
          const SizedBox(height: 12),
          if (s.followUpsDue.isNotEmpty)
            _DueCard(title: 'Follow-ups due', icon: Icons.notifications_active_outlined, color: Colors.orange, items: s.followUpsDue),
          if (s.stale.isNotEmpty)
            _DueCard(title: 'No news for a while', icon: Icons.hourglass_bottom, color: Colors.grey, items: s.stale),
          SectionCard(title: 'Pipeline', child: _Pipeline(s.byStatus)),
          if (s.appliedPerWeek.isNotEmpty) SectionCard(title: 'Applications sent per week', child: _WeekBars(s.appliedPerWeek)),
          if (s.byCountry.isNotEmpty)
            SectionCard(
              title: 'By country',
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in s.byCountry) Chip(label: Text('${c.key} · ${c.value}'), visualDensity: VisualDensity.compact),
              ]),
            ),
        ]),
      );
    });
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(color: scheme.primaryContainer.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
        ]),
      ),
    );
  }
}

class _DueCard extends StatelessWidget {
  const _DueCard({required this.title, required this.icon, required this.color, required this.items});
  final String title;
  final IconData icon;
  final Color color;
  final List<DueItem> items;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: title,
      trailing: Icon(icon, color: color, size: 20),
      child: Column(children: [
        for (final i in items.take(5))
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text('${i.company} · ${i.role}', maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(i.detail),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Get.toNamed(AppRoutes.detail, arguments: i.id),
          ),
      ]),
    );
  }
}

class _Pipeline extends StatelessWidget {
  const _Pipeline(this.byStatus);
  final Map<AppStatus, int> byStatus;

  @override
  Widget build(BuildContext context) {
    final max = byStatus.values.fold<int>(1, (m, v) => v > m ? v : m);
    return Column(children: [
      for (final s in AppStatus.values)
        InkWell(
          onTap: () {
            Get.find<ApplicationsController>().showOnly(s);
            Get.find<HomeController>().tab.value = 1;
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              SizedBox(width: 92, child: Text(s.label, style: const TextStyle(fontSize: 13))),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: byStatus[s]! / max,
                    minHeight: 12,
                    color: s.color,
                    backgroundColor: s.color.withValues(alpha: 0.1),
                  ),
                ),
              ),
              SizedBox(width: 32, child: Text('${byStatus[s]}', textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600))),
            ]),
          ),
        ),
    ]);
  }
}

class _WeekBars extends StatelessWidget {
  const _WeekBars(this.weeks);
  final List<MapEntry<String, int>> weeks;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final max = weeks.fold<int>(1, (m, w) => w.value > m ? w.value : m);
    return SizedBox(
      height: 120,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (final w in weeks)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text('${w.value}', style: const TextStyle(fontSize: 11)),
                const SizedBox(height: 2),
                Container(
                  height: 80 * w.value / max,
                  decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(4)),
                ),
                const SizedBox(height: 4),
                Text(w.key.substring(5), style: TextStyle(fontSize: 9.5, color: scheme.onSurfaceVariant)),
              ]),
            ),
          ),
      ]),
    );
  }
}
