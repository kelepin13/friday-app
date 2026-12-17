import 'package:flutter_test/flutter_test.dart';
import 'package:friday_app/data/models/app_status.dart';
import 'package:friday_app/data/models/friday_models.dart';
import 'package:friday_app/data/models/models.dart';

void main() {
  test('parses an application with an AI summary', () {
    final a = JobApplication.fromJson({
      'id': '1',
      'company': 'Nordwave',
      'role': 'Backend Developer',
      'status': 'interview',
      'location': 'Amsterdam',
      'country': 'Netherlands',
      'followUpAt': '2020-01-01',
      'updatedAt': '2026-12-17T01:00:00.000Z',
      'aiSummary': {'matchScore': 72, 'missingSkills': ['Docker'], 'workMode': 'hybrid'},
    });
    expect(a.status, AppStatus.interview);
    expect(a.place, 'Amsterdam, Netherlands');
    expect(a.followUpDue, isTrue);
    expect(a.aiSummary!.matchScore, 72);
    expect(a.aiSummary!.missingSkills, ['Docker']);
  });

  test('unknown status falls back to wishlist and closed jobs need no follow-up', () {
    final a = JobApplication.fromJson({'id': '2', 'company': 'A', 'role': 'B', 'status': 'rejected', 'followUpAt': '2020-01-01', 'updatedAt': ''});
    expect(a.followUpDue, isFalse);
    expect(AppStatus.parse('hired'), AppStatus.wishlist);
  });

  test('parses stats', () {
    final s = ApplicationStats.fromJson({
      'total': 3, 'active': 1, 'responseRate': 50, 'interviewRate': 25,
      'byStatus': {'applied': 2, 'offer': 1},
      'followUpsDue': [{'id': '1', 'company': 'A', 'role': 'B', 'status': 'applied', 'followUpAt': '2026-12-01'}],
      'stale': [], 'byCountry': [{'country': 'Poland', 'count': 2}], 'appliedPerWeek': [{'week': '2026-12-14', 'count': 3}],
    });
    expect(s.byStatus[AppStatus.applied], 2);
    expect(s.byStatus[AppStatus.wishlist], 0);
    expect(s.followUpsDue.single.company, 'A');
    expect(s.byCountry.first.key, 'Poland');
  });

  group('Friday', () {
    test('today overview', () {
      final t = TodayData.fromJson({
        'date': 'Thursday, 17 December 2026', 'user_title': 'Pin', 'calendar': 'ok',
        'weather': {'place': 'Tangerang', 'description': 'light rain', 'tempMin': 24, 'tempMax': 31.4, 'rainChance': 70, 'rainyHours': ['14:00–16:00']},
        'events': [{'title': 'Call with Catherine', 'start': '07:30', 'end': '08:00'}],
        'emails': {'unread': 3, 'latest': [{'from': 'HENNGE', 'subject': 'a'}, {'from': 'HENNGE', 'subject': 'b'}, {'from': 'Bank', 'subject': 'c'}]},
        'reminders_today': [{'time': '12:00', 'text': 'Pay electricity'}],
        'job_follow_ups': [{'id': 'abc', 'company': 'HENNGE', 'role': 'GIP', 'next_action': 'Thank-you email', 'due': '2026-12-17'}],
      });
      expect(t.weather!.max, 31.4);
      expect(t.events.single.end, '08:00');
      expect(t.unread, 3);
      expect(t.senders, ['HENNGE', 'Bank']);
      expect(t.reminders.single.value, 'Pay electricity');
      expect(TodayData.fromJson({'calendar': 'not_configured'}).unread, isNull);
    });

    test('job email finding maps interviewing to interview', () {
      final f = JobEmailFinding.fromJson({
        'email_id': 'm1', 'from': '"Talent Team" <jobs@nordwave.com>', 'subject': 'Interview', 'kind': 'interview_invite',
        'application': {'id': 'uuid-1', 'company': 'Nordwave', 'role': 'Backend', 'status': 'applied'},
        'suggested_status': 'interviewing',
      });
      expect(f.suggested, AppStatus.interview);
      expect(f.applicationId, 'uuid-1');
      expect(f.who, 'Nordwave');
      final unknown = JobEmailFinding.fromJson({'email_id': 'm2', 'from': '"Talent Team" <jobs@x.io>', 'subject': 's', 'kind': 'other', 'application': null, 'suggested_status': null});
      expect(unknown.who, 'Talent Team');
      expect(unknown.suggested, isNull);
    });

    test('chat reply and notifications', () {
      final r = ChatReply.fromJson({'reply': 'Shall I?', 'pending': true, 'voice': {'mimeType': 'audio/wav', 'data': 'UklGRg=='}});
      expect(r.pending, isTrue);
      expect(r.voiceBase64, 'UklGRg==');
      final n = AppNotificationItem.fromJson({'id': 4, 'kind': 'job_email', 'title': 'Nordwave: rejection', 'body': '…', 'data': {'application_id': 'u1'}, 'createdAt': '2026-12-17T02:00:00Z', 'read': false});
      expect(n.data['application_id'], 'u1');
      expect(n.at.isUtc, isFalse);
    });
  });
}
