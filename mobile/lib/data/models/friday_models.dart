import 'app_status.dart';

String? _s(dynamic v) => v is String && v.isNotEmpty ? v : null;
List<Map<String, dynamic>> _rows(dynamic v) => v is List ? v.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList() : [];

/// Friday says "interviewing", the Job Hunt API says "interview".
AppStatus statusFromFriday(String value) => AppStatus.parse(value == 'interviewing' ? 'interview' : value);

class ChatMessage {
  ChatMessage({required this.fromUser, required this.text, this.voicePath, DateTime? at}) : at = at ?? DateTime.now();
  final bool fromUser;
  final String text;
  /// Local file of Friday's spoken reply (WAV), when it answered by voice.
  final String? voicePath;
  final DateTime at;
}

class ChatReply {
  ChatReply({required this.text, required this.pending, this.voiceBase64});
  final String text;
  /// Friday is waiting for "yes" or "no".
  final bool pending;
  final String? voiceBase64;

  factory ChatReply.fromJson(Map<String, dynamic> j) => ChatReply(
        text: j['reply'] as String? ?? '',
        pending: j['pending'] == true,
        voiceBase64: (j['voice'] as Map?)?['data'] as String?,
      );
}

class Weather {
  Weather(this.place, this.description, this.min, this.max, this.rainChance, this.rainyHours);
  final String place, description;
  final num min, max, rainChance;
  final List<String> rainyHours;
}

class TodayEvent {
  TodayEvent(this.title, this.start, this.end, this.location);
  final String title, start;
  final String? end, location;
}

class TodayData {
  TodayData({
    required this.date, required this.userTitle, this.weather, required this.events, required this.calendar, this.calendarError,
    this.unread, required this.senders, required this.reminders, required this.followUps,
  });

  final String date, userTitle, calendar;
  final String? calendarError;
  final Weather? weather;
  final List<TodayEvent> events;
  /// Null when Gmail isn't connected.
  final int? unread;
  final List<String> senders;
  final List<MapEntry<String, String>> reminders; // time -> text
  final List<Map<String, dynamic>> followUps;

  factory TodayData.fromJson(Map<String, dynamic> j) {
    final w = j['weather'] as Map<String, dynamic>?;
    final emails = j['emails'] as Map<String, dynamic>?;
    return TodayData(
      date: j['date'] as String? ?? '',
      userTitle: j['user_title'] as String? ?? '',
      calendar: j['calendar'] as String? ?? 'not_configured',
      calendarError: _s(j['calendarError']),
      weather: w == null
          ? null
          : Weather(w['place'] as String? ?? '', w['description'] as String? ?? '', w['tempMin'] as num? ?? 0, w['tempMax'] as num? ?? 0,
              w['rainChance'] as num? ?? 0, (w['rainyHours'] as List? ?? []).cast<String>()),
      events: _rows(j['events']).map((e) => TodayEvent(e['title'] as String? ?? '', e['start'] as String? ?? '', _s(e['end']), _s(e['location']))).toList(),
      unread: (emails?['unread'] as num?)?.toInt(),
      senders: _rows(emails?['latest']).map((e) => e['from'] as String? ?? '').where((s) => s.isNotEmpty).toSet().take(4).toList(),
      reminders: _rows(j['reminders_today']).map((r) => MapEntry(r['time'] as String? ?? '', r['text'] as String? ?? '')).toList(),
      followUps: _rows(j['job_follow_ups']),
    );
  }
}

class JobEmailFinding {
  JobEmailFinding({required this.emailId, required this.from, required this.subject, required this.kind, this.applicationId, this.company, this.role, this.suggested});

  final String emailId, from, subject, kind;
  final String? applicationId, company, role;
  final AppStatus? suggested;

  String get who => company ?? from.replaceAll(RegExp(r'\s*<[^>]+>\s*$'), '').replaceAll('"', '');

  factory JobEmailFinding.fromJson(Map<String, dynamic> j) {
    final app = j['application'] as Map<String, dynamic>?;
    final s = _s(j['suggested_status']);
    return JobEmailFinding(
      emailId: j['email_id'] as String? ?? '',
      from: j['from'] as String? ?? '',
      subject: j['subject'] as String? ?? '',
      kind: j['kind'] as String? ?? '',
      applicationId: app?['id']?.toString(),
      company: _s(app?['company']),
      role: _s(app?['role']),
      suggested: s == null ? null : statusFromFriday(s),
    );
  }
}

class AppNotificationItem {
  AppNotificationItem({required this.id, required this.kind, required this.title, required this.body, required this.data, required this.at, required this.read});
  final int id;
  final String kind, title, body;
  final Map<String, String> data;
  final DateTime at;
  final bool read;

  factory AppNotificationItem.fromJson(Map<String, dynamic> j) => AppNotificationItem(
        id: (j['id'] as num).toInt(),
        kind: j['kind'] as String? ?? 'system',
        title: j['title'] as String? ?? '',
        body: j['body'] as String? ?? '',
        data: (j['data'] as Map? ?? {}).map((k, v) => MapEntry(k.toString(), v.toString())),
        at: DateTime.tryParse(j['createdAt']?.toString() ?? '')?.toLocal() ?? DateTime.now(),
        read: j['read'] == true,
      );
}
