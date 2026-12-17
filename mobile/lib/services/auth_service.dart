import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import '../app/config.dart';
import '../app/routes.dart';
import '../data/api/api_client.dart';
import '../data/api/friday_api.dart';
import '../data/api/job_repository.dart';
import '../data/models/models.dart';
import 'push_service.dart';

/// Holds the session. The token lives in the Keychain / Android Keystore via flutter_secure_storage.
class AuthService extends GetxService {
  static const _tokenKey = 'jobhunt_token';
  final _storage = const FlutterSecureStorage();

  String? _token;
  final user = Rxn<UserProfile>();
  late final JobRepository repo;
  /// Friday, the assistant (chat, today, notifications). Uses the same login token.
  late final FridayApi friday;

  bool get isLoggedIn => _token != null;

  Future<AuthService> init() async {
    repo = JobRepository(ApiClient(tokenProvider: () => _token, onUnauthorized: () => logout(expired: true)));
    friday = FridayApi(ApiClient(
      tokenProvider: () => _token,
      onUnauthorized: () => logout(expired: true),
      baseUrl: AppConfig.fridayUrl,
      receiveTimeout: const Duration(seconds: 120), // thinking + speech for voice replies
    ));
    _token = await _storage.read(key: _tokenKey);
    if (_token != null) {
      try {
        user.value = await repo.me();
      } on ApiException catch (e) {
        // Keep the token if the server is just unreachable; drop it if it was rejected.
        if (e.statusCode == 401) await _clear();
      }
    }
    return this;
  }

  Future<void> login(String email, String password) => _start(repo.login(email, password));

  Future<void> register(String name, String email, String password) => _start(repo.register(name, email, password));

  Future<void> _start(Future<(String, UserProfile)> call) async {
    final (token, profile) = await call;
    _token = token;
    user.value = profile;
    await _storage.write(key: _tokenKey, value: token);
    Get.offAllNamed(AppRoutes.home);
  }

  Future<void> logout({bool expired = false}) async {
    if (_token == null) return;
    if (Get.isRegistered<PushService>()) await Get.find<PushService>().unregister();
    await _clear();
    Get.offAllNamed(AppRoutes.login);
    if (expired) Get.snackbar('Session expired', 'Please sign in again.', snackPosition: SnackPosition.BOTTOM);
  }

  Future<void> _clear() async {
    _token = null;
    user.value = null;
    await _storage.delete(key: _tokenKey);
  }
}
