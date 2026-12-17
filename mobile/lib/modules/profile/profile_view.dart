import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/config.dart';
import '../../app/theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';

class ProfileController extends GetxController {
  final auth = Get.find<AuthService>();
  final name = TextEditingController();
  final headline = TextEditingController();
  final location = TextEditingController();
  final skills = TextEditingController();
  final summary = TextEditingController();
  final saving = false.obs;

  @override
  void onInit() {
    super.onInit();
    _fill();
  }

  void _fill() {
    final u = auth.user.value;
    if (u == null) return;
    name.text = u.name;
    headline.text = u.headline ?? '';
    location.text = u.location ?? '';
    skills.text = u.skills.join(', ');
    summary.text = u.summary ?? '';
  }

  Future<void> save() async {
    saving.value = true;
    try {
      auth.user.value = await auth.repo.updateProfile({
        if (name.text.trim().isNotEmpty) 'name': name.text.trim(),
        'headline': headline.text.trim(),
        'location': location.text.trim(),
        'skills': skills.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toSet().toList(),
        'summary': summary.text.trim(),
      });
      _fill();
      FocusManager.instance.primaryFocus?.unfocus();
      showMessage('Profile saved', 'The AI will use it for match scores and cover letters.');
    } catch (e) {
      showError(e);
    } finally {
      saving.value = false;
    }
  }

  @override
  void onClose() {
    for (final c in [name, headline, location, skills, summary]) {
      c.dispose();
    }
    super.onClose();
  }
}

class ProfileView extends GetView<ProfileController> {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 12);
    final scheme = Theme.of(context).colorScheme;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Obx(() => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(child: Text((controller.auth.user.value?.name ?? '?').characters.first.toUpperCase())),
            title: Text(controller.auth.user.value?.name ?? ''),
            subtitle: Text(controller.auth.user.value?.email ?? ''),
          )),
      const SizedBox(height: 8),
      Text('The AI uses this profile for match scores and cover letters. It never invents experience you did not list.',
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
      const SizedBox(height: 16),
      TextField(controller: controller.name, decoration: fieldDecoration('Name')),
      gap,
      TextField(controller: controller.headline, decoration: fieldDecoration('Headline', hint: 'Full-Stack Developer (NestJS, Flutter)')),
      gap,
      TextField(controller: controller.location, decoration: fieldDecoration('Location', hint: 'Jakarta, Indonesia')),
      gap,
      TextField(controller: controller.skills, minLines: 2, maxLines: 4, decoration: fieldDecoration('Skills', hint: 'TypeScript, NestJS, PostgreSQL, Flutter')),
      gap,
      TextField(controller: controller.summary, minLines: 4, maxLines: 10, decoration: fieldDecoration('Career summary', hint: 'A few sentences about your experience and strengths')),
      const SizedBox(height: 20),
      Obx(() => FilledButton(
            onPressed: controller.saving.value ? null : controller.save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            child: controller.saving.value
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                : const Text('Save profile'),
          )),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: controller.auth.logout,
        icon: const Icon(Icons.logout),
        label: const Text('Sign out'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      ),
      const SizedBox(height: 16),
      Text('API: ${AppConfig.apiUrl}', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
    ]);
  }
}
