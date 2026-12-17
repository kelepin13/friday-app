import 'package:get/get.dart';
import '../modules/application_detail/detail_page.dart';
import '../modules/application_form/form_page.dart';
import '../modules/auth/login_page.dart';
import '../modules/friday/notifications_page.dart';
import '../modules/home/home_page.dart';

abstract class AppRoutes {
  static const login = '/login';
  static const home = '/';
  static const form = '/application/form';
  static const detail = '/application';
  static const notifications = '/notifications';
}

final appPages = [
  GetPage(name: AppRoutes.login, page: () => const LoginPage(), binding: BindingsBuilder.put(() => LoginController())),
  GetPage(name: AppRoutes.home, page: () => const HomePage(), binding: HomeBinding()),
  GetPage(name: AppRoutes.form, page: () => const ApplicationFormPage(), binding: BindingsBuilder.put(() => ApplicationFormController())),
  GetPage(name: AppRoutes.detail, page: () => const ApplicationDetailPage(), binding: BindingsBuilder.put(() => ApplicationDetailController())),
  GetPage(name: AppRoutes.notifications, page: () => const NotificationsPage(), binding: BindingsBuilder.put(() => NotificationsController())),
];
