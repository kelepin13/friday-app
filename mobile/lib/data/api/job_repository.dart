import '../models/app_status.dart';
import '../models/models.dart';
import 'api_client.dart';

/// All calls to the Job Hunt API.
class JobRepository {
  JobRepository(this._api);
  final ApiClient _api;

  // ---- auth & profile ----
  Future<(String, UserProfile)> login(String email, String password) async {
    final r = await _api.post('/auth/login', {'email': email, 'password': password}) as Map<String, dynamic>;
    return (r['accessToken'] as String, UserProfile.fromJson(r['user'] as Map<String, dynamic>));
  }

  Future<(String, UserProfile)> register(String name, String email, String password) async {
    final r = await _api.post('/auth/register', {'name': name, 'email': email, 'password': password}) as Map<String, dynamic>;
    return (r['accessToken'] as String, UserProfile.fromJson(r['user'] as Map<String, dynamic>));
  }

  Future<UserProfile> me() async => UserProfile.fromJson(await _api.get('/me') as Map<String, dynamic>);

  Future<UserProfile> updateProfile(Map<String, dynamic> fields) async =>
      UserProfile.fromJson(await _api.patch('/me', fields) as Map<String, dynamic>);

  // ---- applications ----
  Future<List<JobApplication>> list({Set<AppStatus> statuses = const {}, String query = '', String sort = 'updated'}) async {
    final r = await _api.get('/applications', query: {
      if (statuses.isNotEmpty) 'status': statuses.map((s) => s.name).join(','),
      if (query.trim().isNotEmpty) 'q': query.trim(),
      'sort': sort,
    }) as List;
    return r.cast<Map<String, dynamic>>().map(JobApplication.fromJson).toList();
  }

  Future<JobApplication> get(String id) async => JobApplication.fromJson(await _api.get('/applications/$id') as Map<String, dynamic>);

  Future<JobApplication> create(Map<String, dynamic> fields) async =>
      JobApplication.fromJson(await _api.post('/applications', fields) as Map<String, dynamic>);

  Future<JobApplication> update(String id, Map<String, dynamic> fields) async =>
      JobApplication.fromJson(await _api.patch('/applications/$id', fields) as Map<String, dynamic>);

  Future<JobApplication> changeStatus(String id, AppStatus status, {String? note}) async => JobApplication.fromJson(
      await _api.post('/applications/$id/status', {'status': status.name, if (note != null && note.trim().isNotEmpty) 'note': note.trim()})
          as Map<String, dynamic>);

  Future<void> addNote(String id, String message) => _api.post('/applications/$id/notes', {'message': message});

  Future<void> delete(String id) => _api.delete('/applications/$id');

  Future<List<TimelineEvent>> timeline(String id) async {
    final r = await _api.get('/applications/$id/timeline') as List;
    return r.cast<Map<String, dynamic>>().map(TimelineEvent.fromJson).toList();
  }

  Future<ApplicationStats> stats() async => ApplicationStats.fromJson(await _api.get('/applications/stats') as Map<String, dynamic>);

  // ---- AI ----
  Future<String> aiProvider() async => ((await _api.get('/ai/status')) as Map<String, dynamic>)['provider'] as String;

  Future<JobSummary> analyzeJob(String jobText, {String? applicationId}) async => JobSummary.fromJson(
      await _api.post('/ai/analyze-job', {'jobText': jobText, if (applicationId != null) 'applicationId': applicationId}) as Map<String, dynamic>);

  Future<String> coverLetter(String applicationId, {String tone = 'professional', String language = 'English'}) async {
    final r = await _api.post('/ai/cover-letter', {'applicationId': applicationId, 'tone': tone, 'language': language}) as Map<String, dynamic>;
    return r['coverLetter'] as String;
  }
}
