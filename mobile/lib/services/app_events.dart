import 'package:get/get.dart';

/// Tells screens that application data changed, so lists and stats reload.
class AppEvents extends GetxService {
  final changed = 0.obs;
  void dataChanged() => changed.value++;
}
