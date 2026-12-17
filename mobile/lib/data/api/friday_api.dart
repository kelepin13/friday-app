import '../models/friday_models.dart';
import 'api_client.dart';

/// Calls to Friday's app API (/friday/...).
class FridayApi {
  FridayApi(this._api);
  final ApiClient _api;

  Future<ChatReply> chat(String text) async => ChatReply.fromJson(await _api.post('/chat', {'text': text}) as Map<String, dynamic>);

  Future<ChatReply> chatVoice(String base64Wav) async =>
      ChatReply.fromJson(await _api.post('/chat', {'audio': {'mimeType': 'audio/wav', 'data': base64Wav}}) as Map<String, dynamic>);

  /// Oldest first, plus whether Friday is waiting for a yes/no.
  Future<(List<ChatMessage>, bool)> history({int limit = 50}) async {
    final r = await _api.get('/history', query: {'limit': limit}) as Map<String, dynamic>;
    final messages = (r['messages'] as List? ?? [])
        .cast<Map<String, dynamic>>()
        .map((m) => ChatMessage(fromUser: m['role'] == 'user', text: m['content'] as String? ?? ''))
        .toList();
    return (messages, r['pending'] == true);
  }

  Future<void> reset() => _api.post('/reset');

  Future<TodayData> today() async => TodayData.fromJson(await _api.get('/today') as Map<String, dynamic>);

  /// Null when Gmail isn't connected to Friday.
  Future<List<JobEmailFinding>?> jobEmails({int days = 7}) async {
    final r = await _api.get('/job-emails', query: {'days': days}) as Map<String, dynamic>;
    if (r['connected'] != true) return null;
    return (r['findings'] as List? ?? []).cast<Map<String, dynamic>>().map(JobEmailFinding.fromJson).toList();
  }

  Future<(List<AppNotificationItem>, int)> notifications({int limit = 50}) async {
    final r = await _api.get('/notifications', query: {'limit': limit}) as Map<String, dynamic>;
    final items = (r['notifications'] as List? ?? []).cast<Map<String, dynamic>>().map(AppNotificationItem.fromJson).toList();
    return (items, (r['unread'] as num?)?.toInt() ?? 0);
  }

  Future<void> markRead([List<int>? ids]) => _api.post('/notifications/read', {if (ids != null) 'ids': ids});

  Future<void> registerDevice(String token, String platform) => _api.post('/devices', {'token': token, 'platform': platform});

  Future<void> unregisterDevice(String token) => _api.delete('/devices', {'token': token});
}
