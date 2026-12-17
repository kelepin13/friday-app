import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../data/models/models.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import '../../widgets/summary_card.dart';
import '../application_form/form_page.dart';

class AnalyzeController extends GetxController {
  final _repo = Get.find<AuthService>().repo;
  final text = TextEditingController();
  final result = Rxn<JobSummary>();
  final loading = false.obs;
  final provider = RxnString();

  @override
  void onInit() {
    super.onInit();
    _repo.aiProvider().then((p) => provider.value = p, onError: (_) {}); // the label is optional
  }

  Future<void> paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) text.text = data!.text!;
  }

  Future<void> analyze() async {
    if (text.text.trim().length < 30) {
      showMessage('Too short', 'Paste the full job post (at least a few sentences).');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    loading.value = true;
    try {
      result.value = await _repo.analyzeJob(text.text.trim());
    } catch (e) {
      showError(e);
    } finally {
      loading.value = false;
    }
  }

  void saveAsApplication() {
    final r = result.value;
    if (r == null) return;
    Get.toNamed(AppRoutes.form, arguments: FormArgs(prefill: r, jobText: text.text.trim()));
  }

  void clear() {
    text.clear();
    result.value = null;
  }

  @override
  void onClose() {
    text.dispose();
    super.onClose();
  }
}

class AnalyzeView extends GetView<AnalyzeController> {
  const AnalyzeView({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Paste a job post to see how well it fits you, what to brush up on, and whether it offers visa support.',
          style: TextStyle(color: scheme.onSurfaceVariant)),
      const SizedBox(height: 12),
      TextField(
        controller: controller.text,
        minLines: 6,
        maxLines: 14,
        decoration: fieldDecoration('Job post', hint: 'Paste the full job description here…').copyWith(alignLabelWithHint: true),
      ),
      const SizedBox(height: 8),
      Row(children: [
        TextButton.icon(onPressed: controller.paste, icon: const Icon(Icons.content_paste), label: const Text('Paste')),
        TextButton.icon(onPressed: controller.clear, icon: const Icon(Icons.clear), label: const Text('Clear')),
        const Spacer(),
        Obx(() => FilledButton.icon(
              onPressed: controller.loading.value ? null : controller.analyze,
              icon: controller.loading.value
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.auto_awesome),
              label: const Text('Analyze'),
            )),
      ]),
      Obx(() => controller.provider.value == null
          ? const SizedBox.shrink()
          : Text('AI: ${controller.provider.value == 'mock' ? 'offline mode' : controller.provider.value}',
              style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant))),
      const SizedBox(height: 16),
      Obx(() {
        final r = controller.result.value;
        if (r == null) return const SizedBox.shrink();
        return SectionCard(
          title: 'Result',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            JobSummaryCard(r),
            const SizedBox(height: 16),
            FilledButton.icon(onPressed: controller.saveAsApplication, icon: const Icon(Icons.bookmark_add_outlined), label: const Text('Save as application')),
          ]),
        );
      }),
    ]);
  }
}
