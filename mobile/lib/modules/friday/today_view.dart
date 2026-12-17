import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes.dart';
import '../../data/models/app_status.dart';
import '../../data/models/friday_models.dart';
import '../../services/app_events.dart';
import '../../services/auth_service.dart';
import '../../services/push_service.dart';
import '../../widgets/common.dart';

const kindLabels = {
  'rejection': 'Rejection',
  'interview_invite': 'Interview invite',
  'assessment': 'Assessment',
  'offer': 'Offer',
  'recruiter_reply': 'Recruiter reply',
  'application_received': 'Application received',
  'other': 'Job related',
};

class TodayController extends GetxController {
  final _auth = Get.find<AuthService>();
  final today = Rxn<TodayData>();
  final jobEmails = Rxn<List<JobEmailFinding>>();
  final emailsChecked = false.obs;
  final loading = true.obs;
  final error = RxnString();
  /// Emails already applied or dismissed on this screen.
  final handled = <String>{}.obs;

  @override
  void onInit() {
    super.onInit();
    refreshAll();
    if (Get.isRegistered<PushService>()) {
      ever(Get.find<PushService>().received, (_) => refreshAll(quiet: true));
    }
  }

  Future<void> refreshAll({bool quiet = false}) async {
    if (!quiet) loading.value = true;
    error.value = null;
    try {
      final results = await Future.wait([_auth.friday.today(), _auth.friday.jobEmails(days: 7)]);
      today.value = results[0] as TodayData;
      jobEmails.value = results[1] as List<JobEmailFinding>?;
      emailsChecked.value = true;
    } catch (e) {
      error.value = e.toString();
    } finally {
      loading.value = false;
    }
  }

  Future<void> applySuggestion(JobEmailFinding f) async {
    if (f.applicationId == null || f.suggested == null) return;
    try {
      await _auth.repo.changeStatus(f.applicationId!, f.suggested!, note: 'From email: ${f.subject}');
      handled.add(f.emailId);
      Get.find<AppEvents>().dataChanged();
      showMessage('Updated', '${f.who} is now ${f.suggested!.label}.');
    } catch (e) {
      showError(e);
    }
  }
}

class TodayView extends GetView<TodayController> {
  const TodayView({super.key});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: controller.refreshAll,
      child: Obx(() {
        if (controller.loading.value && controller.today.value == null) return const Center(child: CircularProgressIndicator());
        final t = controller.today.value;
        if (t == null) {
          return ListView(children: [
            const SizedBox(height: 80),
            EmptyState(
              icon: Icons.cloud_off_outlined,
              title: 'Friday is not reachable',
              message: controller.error.value,
              action: FilledButton(onPressed: controller.refreshAll, child: const Text('Try again')),
            ),
          ]);
        }
        return ListView(padding: const EdgeInsets.all(16), children: [
          _Greeting(t),
          const SizedBox(height: 12),
          if (t.weather != null) _WeatherCard(t.weather!),
          _ScheduleCard(t),
          _JobEmailsCard(),
          if (t.reminders.isNotEmpty)
            SectionCard(
              title: 'Reminders today',
              child: Column(children: [
                for (final r in t.reminders)
                  ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.alarm), title: Text(r.value), trailing: Text(r.key)),
              ]),
            ),
          if (t.followUps.isNotEmpty)
            SectionCard(
              title: 'Job follow-ups due',
              child: Column(children: [
                for (final j in t.followUps)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.flag_outlined),
                    title: Text('${j['company'] ?? ''} · ${j['role'] ?? ''}'),
                    subtitle: Text([j['next_action'], j['due']].whereType<String>().join(' · ')),
                    onTap: j['id'] == null ? null : () => Get.toNamed(AppRoutes.detail, arguments: j['id'].toString()),
                  ),
              ]),
            ),
          _InboxCard(t),
        ]);
      }),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting(this.t);
  final TodayData t;
  @override
  Widget build(BuildContext context) {
    final h = DateTime.now().hour;
    final hello = h < 11 ? 'Good morning' : h < 15 ? 'Good afternoon' : h < 19 ? 'Good evening' : 'Good night';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$hello, ${t.userTitle}', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      Text(t.date, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
    ]);
  }
}

class _WeatherCard extends StatelessWidget {
  const _WeatherCard(this.w);
  final Weather w;
  @override
  Widget build(BuildContext context) => SectionCard(
        title: 'Weather · ${w.place}',
        child: Row(children: [
          Icon(w.rainChance >= 50 ? Icons.umbrella : Icons.wb_sunny_outlined, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${w.description}, ${w.min.round()}–${w.max.round()}°C\n'
              'Rain chance ${w.rainChance.round()}%${w.rainyHours.isEmpty ? '' : ' · ${w.rainyHours.join(', ')}'}',
            ),
          ),
        ]),
      );
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard(this.t);
  final TodayData t;
  @override
  Widget build(BuildContext context) {
    Widget body;
    if (t.calendar != 'ok') {
      body = Text(t.calendar == 'not_configured'
          ? 'Calendar not connected. Ask Friday in chat to connect Google.'
          : 'Could not read your calendar${t.calendarError == null ? '' : ': ${t.calendarError}'}');
    } else if (t.events.isEmpty) {
      body = const Text('Nothing scheduled. A free day.');
    } else {
      body = Column(children: [
        for (final e in t.events)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: SizedBox(width: 64, child: Text(e.end == null ? e.start : '${e.start}\n${e.end}', style: const TextStyle(fontWeight: FontWeight.w600))),
            title: Text(e.title),
            subtitle: e.location == null ? null : Text(e.location!),
          ),
      ]);
    }
    return SectionCard(title: 'Schedule', child: body);
  }
}

class _JobEmailsCard extends GetView<TodayController> {
  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final list = controller.jobEmails.value;
      if (list == null) return const SizedBox.shrink(); // Gmail not connected: the inbox card says so
      final open = list.where((f) => !controller.handled.contains(f.emailId)).toList();
      return SectionCard(
        title: 'Job emails (7 days)',
        child: open.isEmpty
            ? const Text('No new replies from companies.')
            : Column(children: [for (final f in open) _JobEmailTile(f)]),
      );
    });
  }
}

class _JobEmailTile extends GetView<TodayController> {
  const _JobEmailTile(this.f);
  final JobEmailFinding f;
  @override
  Widget build(BuildContext context) {
    final s = f.suggested;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${f.who} · ${kindLabels[f.kind] ?? f.kind}', style: const TextStyle(fontWeight: FontWeight.w600)),
        Text(f.subject, maxLines: 2, overflow: TextOverflow.ellipsis),
        if (f.applicationId != null && s != null)
          Row(children: [
            TextButton.icon(onPressed: () => controller.applySuggestion(f), icon: Icon(s.icon, size: 18), label: Text('Mark as ${s.label}')),
            TextButton(onPressed: () => controller.handled.add(f.emailId), child: const Text('Dismiss')),
          ])
        else if (f.applicationId == null)
          Text('Not in your tracker yet', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ]),
    );
  }
}

class _InboxCard extends StatelessWidget {
  const _InboxCard(this.t);
  final TodayData t;
  @override
  Widget build(BuildContext context) => SectionCard(
        title: 'Inbox',
        child: Text(t.unread == null
            ? 'Gmail not connected. Ask Friday in chat to connect Google.'
            : t.unread == 0
                ? 'No unread email.'
                : '${t.unread} unread${t.senders.isEmpty ? '' : ' · from ${t.senders.join(', ')}'}'),
      );
}

/// Used by the notifications page too.
Future<void> offerStatusChange(String applicationId, AppStatus status, String company) async {
  final ok = await Get.dialog<bool>(AlertDialog(
    title: Text('Mark $company as ${status.label}?'),
    content: const Text('Friday found an email that suggests this change.'),
    actions: [
      TextButton(onPressed: () => Get.back(result: false), child: const Text('Not now')),
      FilledButton(onPressed: () => Get.back(result: true), child: const Text('Update')),
    ],
  ));
  if (ok != true) return;
  try {
    await Get.find<AuthService>().repo.changeStatus(applicationId, status, note: 'From a job email Friday found');
    Get.find<AppEvents>().dataChanged();
    showMessage('Updated', '$company is now ${status.label}.');
  } catch (e) {
    showError(e);
  }
}
