import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../data/models/app_status.dart';
import '../../data/models/models.dart';
import '../../services/app_events.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import '../../widgets/summary_card.dart';
import '../application_form/form_page.dart';

class ApplicationDetailController extends GetxController {
  final _repo = Get.find<AuthService>().repo;
  late final String id;
  final app = Rxn<JobApplication>();
  final timeline = <TimelineEvent>[].obs;
  final loading = true.obs;
  final analyzing = false.obs;
  final writing = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    id = Get.arguments as String;
    load();
  }

  Future<void> load() async {
    error.value = null;
    try {
      final results = await Future.wait([_repo.get(id), _repo.timeline(id)]);
      app.value = results[0] as JobApplication;
      timeline.assignAll(results[1] as List<TimelineEvent>);
    } catch (e) {
      error.value = e.toString();
    } finally {
      loading.value = false;
    }
  }

  void _changed() {
    Get.find<AppEvents>().dataChanged();
    load();
  }

  Future<void> changeStatus(AppStatus status, String? note) async {
    try {
      await _repo.changeStatus(id, status, note: note);
      _changed();
    } catch (e) {
      showError(e);
    }
  }

  Future<void> addNote(String message) async {
    if (message.trim().isEmpty) return;
    try {
      await _repo.addNote(id, message.trim());
      _changed();
    } catch (e) {
      showError(e);
    }
  }

  Future<void> analyze() async {
    final text = app.value?.jobDescription;
    if (text == null || text.length < 30) {
      showMessage('Job description needed', 'Edit the application and paste the job post first.');
      return;
    }
    analyzing.value = true;
    try {
      await _repo.analyzeJob(text, applicationId: id);
      _changed();
    } catch (e) {
      showError(e);
    } finally {
      analyzing.value = false;
    }
  }

  Future<void> writeCoverLetter(String tone) async {
    writing.value = true;
    try {
      await _repo.coverLetter(id, tone: tone);
      _changed();
    } catch (e) {
      showError(e);
    } finally {
      writing.value = false;
    }
  }

  Future<void> edit() async {
    final a = app.value;
    if (a == null) return;
    final result = await Get.toNamed(AppRoutes.form, arguments: FormArgs(existing: a));
    if (result != null) load();
  }

  Future<void> delete() async {
    final ok = await Get.dialog<bool>(AlertDialog(
      title: const Text('Delete application?'),
      content: Text('${app.value?.role} at ${app.value?.company} and its timeline will be removed.'),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Get.back(result: true), child: const Text('Delete')),
      ],
    ));
    if (ok != true) return;
    try {
      await _repo.delete(id);
      Get.find<AppEvents>().dataChanged();
      Get.back();
    } catch (e) {
      showError(e);
    }
  }

  Future<void> openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      showMessage('Cannot open link', url);
    }
  }
}

class ApplicationDetailPage extends GetView<ApplicationDetailController> {
  const ApplicationDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final a = controller.app.value;
      return Scaffold(
        appBar: AppBar(
          title: Text(a?.company ?? 'Application'),
          actions: [
            if (a != null) IconButton(icon: const Icon(Icons.edit_outlined), tooltip: 'Edit', onPressed: controller.edit),
            if (a != null) IconButton(icon: const Icon(Icons.delete_outline), tooltip: 'Delete', onPressed: controller.delete),
          ],
        ),
        body: controller.loading.value
            ? const Center(child: CircularProgressIndicator())
            : a == null
                ? EmptyState(icon: Icons.error_outline, title: 'Could not load this application', message: controller.error.value,
                    action: FilledButton(onPressed: controller.load, child: const Text('Retry')))
                : RefreshIndicator(onRefresh: controller.load, child: _Body(a)),
        bottomNavigationBar: a == null
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.note_add_outlined),
                        label: const Text('Add note'),
                        onPressed: () => _noteDialog(controller),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.swap_horiz),
                        label: const Text('Update status'),
                        onPressed: () => _statusSheet(context, controller, a.status),
                      ),
                    ),
                  ]),
                ),
              ),
      );
    });
  }
}

class _Body extends GetView<ApplicationDetailController> {
  const _Body(this.a);
  final JobApplication a;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fmt = DateFormat('d MMM yyyy');
    String date(String? d) => d == null ? '—' : fmt.format(DateTime.parse(d));
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text(a.role, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text([a.company, if (a.place.isNotEmpty) a.place].join(' · '), style: TextStyle(color: scheme.onSurfaceVariant)),
      const SizedBox(height: 10),
      Row(children: [
        StatusChip(a.status),
        if (a.followUpDue) ...[
          const SizedBox(width: 8),
          const Chip(avatar: Icon(Icons.notifications_active, size: 16, color: Colors.orange), label: Text('Follow up now'), visualDensity: VisualDensity.compact),
        ],
      ]),
      const SizedBox(height: 16),
      SectionCard(
        title: 'Details',
        child: Column(children: [
          _row(Icons.send_outlined, 'Applied', date(a.appliedAt)),
          _row(Icons.event_repeat, 'Follow up', date(a.followUpAt)),
          if (a.nextAction != null) _row(Icons.flag_outlined, 'Next step', a.nextAction!),
          if (a.salary != null) _row(Icons.payments_outlined, 'Salary', a.salary!),
          if (a.source != null) _row(Icons.travel_explore, 'Source', a.source!),
          if (a.contactName != null || a.contactEmail != null)
            _row(Icons.person_outline, 'Contact', [a.contactName, a.contactEmail].whereType<String>().join('\n')),
          if (a.url != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(onPressed: () => controller.openUrl(a.url!), icon: const Icon(Icons.open_in_new, size: 18), label: const Text('Open job post')),
            ),
          if (a.notes != null) Padding(padding: const EdgeInsets.only(top: 8), child: Align(alignment: Alignment.centerLeft, child: Text(a.notes!))),
        ]),
      ),
      SectionCard(
        title: 'AI analysis',
        trailing: Obx(() => controller.analyzing.value
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : TextButton(onPressed: controller.analyze, child: Text(a.aiSummary == null ? 'Analyze' : 'Re-run'))),
        child: a.aiSummary == null
            ? Text(a.jobDescription == null ? 'Paste the job description (Edit) to get a match score and the skills to brush up.' : 'Tap Analyze to compare this job with your profile.',
                style: TextStyle(color: scheme.onSurfaceVariant))
            : JobSummaryCard(a.aiSummary!),
      ),
      SectionCard(
        title: 'Cover letter',
        trailing: Obx(() => controller.writing.value
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : PopupMenuButton<String>(
                tooltip: 'Write with AI',
                onSelected: controller.writeCoverLetter,
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'professional', child: Text('Professional')),
                  PopupMenuItem(value: 'friendly', child: Text('Friendly')),
                  PopupMenuItem(value: 'concise', child: Text('Concise')),
                ],
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(a.coverLetter == null ? 'Write with AI' : 'Rewrite', style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w600)),
                ),
              )),
        child: a.coverLetter == null
            ? Text('Generate a draft from your profile and this job post. Always review it before sending.', style: TextStyle(color: scheme.onSurfaceVariant))
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SelectableText(a.coverLetter!),
                const SizedBox(height: 8),
                TextButton.icon(
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('Copy'),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: a.coverLetter!));
                    showMessage('Copied', 'Cover letter copied to the clipboard');
                  },
                ),
              ]),
      ),
      SectionCard(
        title: 'Timeline',
        child: Obx(() => Column(children: [for (final e in controller.timeline) _TimelineTile(e)])),
      ),
      const SizedBox(height: 16),
    ]);
  }

  Widget _row(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18),
          const SizedBox(width: 10),
          SizedBox(width: 80, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
          Expanded(child: Text(value)),
        ]),
      );
}

class _TimelineTile extends StatelessWidget {
  const _TimelineTile(this.e);
  final TimelineEvent e;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, title) = switch (e.type) {
      'status' => (e.toStatus?.icon ?? Icons.swap_horiz, '${e.fromStatus?.label ?? '?'} → ${e.toStatus?.label ?? '?'}'),
      'note' => (Icons.sticky_note_2_outlined, 'Note'),
      'ai' => (Icons.auto_awesome, 'AI'),
      _ => (Icons.add_circle_outline, 'Created'),
    };
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: e.type == 'status' ? e.toStatus?.color : scheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text([if (e.message != null) e.message!, DateFormat('d MMM yyyy, HH:mm').format(e.createdAt)].join('\n')),
    );
  }
}

Future<void> _noteDialog(ApplicationDetailController c) async {
  final text = TextEditingController();
  final ok = await Get.dialog<bool>(AlertDialog(
    title: const Text('Add note'),
    content: TextField(controller: text, autofocus: true, minLines: 2, maxLines: 5, decoration: fieldDecoration('What happened?')),
    actions: [
      TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
      FilledButton(onPressed: () => Get.back(result: true), child: const Text('Add')),
    ],
  ));
  if (ok == true) await c.addNote(text.text);
  text.dispose();
}

void _statusSheet(BuildContext context, ApplicationDetailController c, AppStatus current) {
  final note = TextEditingController();
  Get.bottomSheet(
    SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Move to…', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            TextField(controller: note, decoration: fieldDecoration('Note (optional)', hint: 'e.g. Recruiter call on Monday')),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in AppStatus.values.where((s) => s != current))
                ActionChip(
                  avatar: Icon(s.icon, size: 16, color: s.color),
                  label: Text(s.label),
                  onPressed: () {
                    Get.back();
                    c.changeStatus(s, note.text);
                  },
                ),
            ]),
          ]),
        ),
      ),
    ),
    backgroundColor: Theme.of(context).colorScheme.surface,
    isScrollControlled: true,
  );
}
