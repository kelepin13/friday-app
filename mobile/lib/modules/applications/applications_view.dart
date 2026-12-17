import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes.dart';
import '../../data/models/app_status.dart';
import '../../data/models/models.dart';
import '../../services/app_events.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';

class ApplicationsController extends GetxController {
  final _repo = Get.find<AuthService>().repo;
  final items = <JobApplication>[].obs;
  final filter = <AppStatus>{}.obs;
  final sort = 'updated'.obs;
  final loading = true.obs;
  final error = RxnString();
  final search = TextEditingController();
  Timer? _debounce;

  @override
  void onInit() {
    super.onInit();
    load();
    ever(Get.find<AppEvents>().changed, (_) => load());
  }

  Future<void> load() async {
    error.value = null;
    try {
      items.assignAll(await _repo.list(statuses: filter.toSet(), query: search.text, sort: sort.value));
    } catch (e) {
      error.value = e.toString();
    } finally {
      loading.value = false;
    }
  }

  void onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), load);
  }

  void toggle(AppStatus s) {
    if (filter.contains(s)) {
      filter.remove(s);
    } else {
      filter.add(s);
    }
    load();
  }

  void showOnly(AppStatus s) {
    filter
      ..clear()
      ..add(s);
    load();
  }

  void setSort(String value) {
    sort.value = value;
    load();
  }

  @override
  void onClose() {
    _debounce?.cancel();
    search.dispose();
    super.onClose();
  }
}

class ApplicationsView extends GetView<ApplicationsController> {
  const ApplicationsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: controller.search,
              onChanged: controller.onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Search company, role, country…',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            tooltip: 'Sort',
            onSelected: controller.setSort,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'updated', child: Text('Recently updated')),
              PopupMenuItem(value: 'created', child: Text('Recently added')),
              PopupMenuItem(value: 'followUp', child: Text('Follow-up date')),
              PopupMenuItem(value: 'company', child: Text('Company A–Z')),
            ],
          ),
        ]),
      ),
      SizedBox(
        height: 44,
        child: Obx(() {
          final selected = controller.filter.toSet(); // read inside Obx so the chips rebuild
          return ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final s in AppStatus.values)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FilterChip(
                    label: Text(s.label),
                    selected: selected.contains(s),
                    onSelected: (_) => controller.toggle(s),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          );
        }),
      ),
      Expanded(
        child: Obx(() {
          if (controller.loading.value) return const Center(child: CircularProgressIndicator());
          if (controller.error.value != null && controller.items.isEmpty) {
            return EmptyState(
              icon: Icons.cloud_off,
              title: 'Could not load applications',
              message: controller.error.value,
              action: FilledButton(onPressed: controller.load, child: const Text('Retry')),
            );
          }
          if (controller.items.isEmpty) {
            final filtered = controller.filter.isNotEmpty || controller.search.text.isNotEmpty;
            return EmptyState(
              icon: Icons.inbox_outlined,
              title: filtered ? 'No matching applications' : 'No applications yet',
              message: filtered ? 'Try another filter or search.' : 'Tap "Add job" to track your first application.',
            );
          }
          return RefreshIndicator(
            onRefresh: controller.load,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
              itemCount: controller.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) => _ApplicationTile(controller.items[i]),
            ),
          );
        }),
      ),
    ]);
  }
}

class _ApplicationTile extends StatelessWidget {
  const _ApplicationTile(this.app);
  final JobApplication app;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Get.toNamed(AppRoutes.detail, arguments: app.id),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            CircleAvatar(
              backgroundColor: app.status.color.withValues(alpha: 0.15),
              child: Text(app.company.characters.first.toUpperCase(), style: TextStyle(color: app.status.color, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(app.role, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text([app.company, if (app.place.isNotEmpty) app.place].join(' · '),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  StatusChip(app.status, dense: true),
                  if (app.aiSummary != null)
                    Text('${app.aiSummary!.matchScore}% match', style: TextStyle(fontSize: 11.5, color: scheme.primary, fontWeight: FontWeight.w600)),
                  if (app.followUpDue)
                    const Text('• follow up', style: TextStyle(fontSize: 11.5, color: Colors.orange, fontWeight: FontWeight.w600)),
                ]),
              ]),
            ),
            const Icon(Icons.chevron_right),
          ]),
        ),
      ),
    );
  }
}
