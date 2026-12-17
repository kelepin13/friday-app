import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../app/theme.dart';
import '../../data/models/app_status.dart';
import '../../data/models/models.dart';
import '../../services/app_events.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';

/// Arguments for the form route.
class FormArgs {
  const FormArgs({this.existing, this.prefill, this.jobText});
  /// Edit this application.
  final JobApplication? existing;
  /// Create a new application pre-filled from an AI analysis.
  final JobSummary? prefill;
  final String? jobText;
}

class ApplicationFormController extends GetxController {
  final _repo = Get.find<AuthService>().repo;
  final formKey = GlobalKey<FormState>();
  late final FormArgs args;

  final company = TextEditingController();
  final role = TextEditingController();
  final location = TextEditingController();
  final country = TextEditingController();
  final url = TextEditingController();
  final source = TextEditingController();
  final salary = TextEditingController();
  final nextAction = TextEditingController();
  final contactName = TextEditingController();
  final contactEmail = TextEditingController();
  final contactLinkedin = TextEditingController();
  final notes = TextEditingController();
  final jobDescription = TextEditingController();

  final status = AppStatus.wishlist.obs;
  final appliedAt = RxnString();
  final followUpAt = RxnString();
  final saving = false.obs;

  bool get isEdit => args.existing != null;

  @override
  void onInit() {
    super.onInit();
    args = Get.arguments is FormArgs ? Get.arguments as FormArgs : const FormArgs();
    final a = args.existing;
    if (a != null) {
      company.text = a.company;
      role.text = a.role;
      location.text = a.location ?? '';
      country.text = a.country ?? '';
      url.text = a.url ?? '';
      source.text = a.source ?? '';
      salary.text = a.salary ?? '';
      nextAction.text = a.nextAction ?? '';
      contactName.text = a.contactName ?? '';
      contactEmail.text = a.contactEmail ?? '';
      contactLinkedin.text = a.contactLinkedin ?? '';
      notes.text = a.notes ?? '';
      jobDescription.text = a.jobDescription ?? '';
      status.value = a.status;
      appliedAt.value = a.appliedAt;
      followUpAt.value = a.followUpAt;
    }
    final p = args.prefill;
    if (p != null) {
      company.text = p.company ?? '';
      role.text = p.role ?? '';
      location.text = p.location ?? '';
      country.text = p.country ?? '';
      salary.text = p.salary ?? '';
      jobDescription.text = args.jobText ?? '';
    }
  }

  Future<void> pickDate(RxnString target) async {
    final initial = DateTime.tryParse(target.value ?? '') ?? DateTime.now();
    final picked = await showDatePicker(context: Get.context!, initialDate: initial, firstDate: DateTime(2020), lastDate: DateTime(2035));
    if (picked != null) target.value = DateFormat('yyyy-MM-dd').format(picked);
  }

  Future<void> save() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    String? t(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final body = <String, dynamic>{
      'company': company.text.trim(),
      'role': role.text.trim(),
      'location': t(location),
      'country': t(country),
      'url': t(url),
      'source': t(source),
      'salary': t(salary),
      'nextAction': t(nextAction),
      'contactName': t(contactName),
      'contactEmail': t(contactEmail),
      'contactLinkedin': t(contactLinkedin),
      'notes': t(notes),
      'jobDescription': t(jobDescription),
      'status': status.value.name,
      'appliedAt': appliedAt.value,
      'followUpAt': followUpAt.value,
    };
    saving.value = true;
    try {
      final saved = isEdit ? await _repo.update(args.existing!.id, body) : await _repo.create(body);
      // Keep the AI analysis that created this application.
      if (!isEdit && args.prefill != null && (args.jobText ?? '').length >= 30) {
        try {
          await _repo.analyzeJob(args.jobText!, applicationId: saved.id);
        } catch (_) {/* the application itself is saved; analysis can be re-run from the detail page */}
      }
      Get.find<AppEvents>().dataChanged();
      Get.back(result: saved);
      showMessage(isEdit ? 'Saved' : 'Added', '${saved.role} at ${saved.company}');
    } catch (e) {
      showError(e);
    } finally {
      saving.value = false;
    }
  }

  @override
  void onClose() {
    for (final c in [company, role, location, country, url, source, salary, nextAction, contactName, contactEmail, contactLinkedin, notes, jobDescription]) {
      c.dispose();
    }
    super.onClose();
  }
}

class ApplicationFormPage extends GetView<ApplicationFormController> {
  const ApplicationFormPage({super.key});

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(
        title: Text(controller.isEdit ? 'Edit application' : 'New application'),
        actions: [
          Obx(() => TextButton(onPressed: controller.saving.value ? null : controller.save, child: const Text('Save'))),
        ],
      ),
      body: Form(
        key: controller.formKey,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(
            controller: controller.company,
            textCapitalization: TextCapitalization.words,
            decoration: fieldDecoration('Company *', icon: Icons.business),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
          ),
          gap,
          TextFormField(
            controller: controller.role,
            textCapitalization: TextCapitalization.words,
            decoration: fieldDecoration('Role *', icon: Icons.work_outline),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
          ),
          gap,
          Text('Status', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          Obx(() => Wrap(spacing: 6, runSpacing: 6, children: [
                for (final s in AppStatus.values)
                  ChoiceChip(
                    label: Text(s.label),
                    avatar: Icon(s.icon, size: 16),
                    selected: controller.status.value == s,
                    onSelected: (_) => controller.status.value = s,
                  ),
              ])),
          gap,
          Row(children: [
            Expanded(child: TextFormField(controller: controller.location, decoration: fieldDecoration('City'))),
            const SizedBox(width: 12),
            Expanded(child: TextFormField(controller: controller.country, decoration: fieldDecoration('Country'))),
          ]),
          gap,
          Row(children: [
            Expanded(child: Obx(() => _DateField(label: 'Applied on', value: controller.appliedAt.value, onTap: () => controller.pickDate(controller.appliedAt), onClear: () => controller.appliedAt.value = null))),
            const SizedBox(width: 12),
            Expanded(child: Obx(() => _DateField(label: 'Follow up on', value: controller.followUpAt.value, onTap: () => controller.pickDate(controller.followUpAt), onClear: () => controller.followUpAt.value = null))),
          ]),
          const SizedBox(height: 4),
          Text('Marking a job as Applied fills these in automatically (follow-up after 7 days).',
              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          gap,
          TextFormField(controller: controller.nextAction, decoration: fieldDecoration('Next step', hint: 'e.g. Send a thank-you email', icon: Icons.flag_outlined)),
          gap,
          TextFormField(
            controller: controller.url,
            keyboardType: TextInputType.url,
            decoration: fieldDecoration('Job link', hint: 'https://…', icon: Icons.link),
            validator: (v) {
              final s = (v ?? '').trim();
              return s.isEmpty || s.startsWith('http://') || s.startsWith('https://') ? null : 'Start with https://';
            },
          ),
          gap,
          Row(children: [
            Expanded(child: TextFormField(controller: controller.source, decoration: fieldDecoration('Source', hint: 'LinkedIn, referral…'))),
            const SizedBox(width: 12),
            Expanded(child: TextFormField(controller: controller.salary, decoration: fieldDecoration('Salary'))),
          ]),
          const SizedBox(height: 20),
          Text('Contact', style: Theme.of(context).textTheme.titleSmall),
          gap,
          TextFormField(controller: controller.contactName, decoration: fieldDecoration('Recruiter / contact name', icon: Icons.person_outline)),
          gap,
          TextFormField(
            controller: controller.contactEmail,
            keyboardType: TextInputType.emailAddress,
            decoration: fieldDecoration('Contact email', icon: Icons.mail_outline),
            validator: (v) => (v ?? '').trim().isEmpty || GetUtils.isEmail(v!.trim()) ? null : 'Not a valid email',
          ),
          gap,
          TextFormField(controller: controller.contactLinkedin, decoration: fieldDecoration('Contact LinkedIn', icon: Icons.badge_outlined)),
          const SizedBox(height: 20),
          TextFormField(controller: controller.notes, minLines: 3, maxLines: 6, decoration: fieldDecoration('Notes')),
          gap,
          TextFormField(
            controller: controller.jobDescription,
            minLines: 4,
            maxLines: 12,
            decoration: fieldDecoration('Job description', hint: 'Paste the job post here to use the AI tools'),
          ),
          const SizedBox(height: 24),
          Obx(() => FilledButton(
                onPressed: controller.saving.value ? null : controller.save,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                child: controller.saving.value
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Text(controller.isEdit ? 'Save changes' : 'Add application'),
              )),
          const SizedBox(height: 24),
        ]),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({required this.label, required this.value, required this.onTap, required this.onClear});
  final String label;
  final String? value;
  final VoidCallback onTap, onClear;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: fieldDecoration(label).copyWith(
          suffixIcon: value == null ? const Icon(Icons.event) : IconButton(icon: const Icon(Icons.clear), onPressed: onClear),
        ),
        child: Text(value ?? '—'),
      ),
    );
  }
}
