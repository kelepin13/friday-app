import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'app/routes.dart';
import 'app/theme.dart';
import 'services/app_events.dart';
import 'services/auth_service.dart';
import 'services/push_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Get.put(AppEvents(), permanent: true);
  final auth = await Get.putAsync(() => AuthService().init(), permanent: true);
  await Get.putAsync(() => PushService().init(), permanent: true);
  runApp(JobHuntApp(startRoute: auth.isLoggedIn ? AppRoutes.home : AppRoutes.login));
}

class JobHuntApp extends StatelessWidget {
  const JobHuntApp({super.key, required this.startRoute});
  final String startRoute;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Friday',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      initialRoute: startRoute,
      getPages: appPages,
      defaultTransition: Transition.cupertino,
    );
  }
}
