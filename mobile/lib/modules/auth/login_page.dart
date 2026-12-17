import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/theme.dart';
import '../../services/auth_service.dart';
import '../../widgets/common.dart';

class LoginController extends GetxController {
  final auth = Get.find<AuthService>();
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final registering = false.obs;
  final loading = false.obs;
  final hidePassword = true.obs;

  Future<void> submit() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    loading.value = true;
    try {
      if (registering.value) {
        await auth.register(name.text.trim(), email.text.trim(), password.text);
      } else {
        await auth.login(email.text.trim(), password.text);
      }
    } catch (e) {
      showError(e);
    } finally {
      loading.value = false;
    }
  }

  @override
  void onClose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.onClose();
  }
}

class LoginPage extends GetView<LoginController> {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: controller.formKey,
                child: Obx(() {
                  final reg = controller.registering.value;
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Icon(Icons.work_history_outlined, size: 56, color: scheme.primary),
                    const SizedBox(height: 12),
                    Text('Job Hunt', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('Track every application. Never miss a follow-up.', textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 32),
                    if (reg) ...[
                      TextFormField(
                        controller: controller.name,
                        textInputAction: TextInputAction.next,
                        decoration: fieldDecoration('Name', icon: Icons.person_outline),
                        validator: (v) => (v ?? '').trim().isEmpty ? 'Enter your name' : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: controller.email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      decoration: fieldDecoration('Email', icon: Icons.mail_outline),
                      validator: (v) => GetUtils.isEmail((v ?? '').trim()) ? null : 'Enter a valid email',
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: controller.password,
                      obscureText: controller.hidePassword.value,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => controller.submit(),
                      decoration: fieldDecoration('Password', icon: Icons.lock_outline).copyWith(
                        suffixIcon: IconButton(
                          icon: Icon(controller.hidePassword.value ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: controller.hidePassword.toggle,
                        ),
                      ),
                      validator: (v) => (v ?? '').length < 8 ? 'At least 8 characters' : null,
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: controller.loading.value ? null : controller.submit,
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                      child: controller.loading.value
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                          : Text(reg ? 'Create account' : 'Sign in'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: controller.registering.toggle,
                      child: Text(reg ? 'Already have an account? Sign in' : 'New here? Create an account'),
                    ),
                  ]);
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
