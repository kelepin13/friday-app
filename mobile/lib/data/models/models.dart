import 'app_status.dart';

String? _s(dynamic v) => v is String && v.isNotEmpty ? v : null;
List<String> _list(dynamic v) => v is List ? v.whereType<String>().toList() : <String>[];

class UserProfile {
  UserProfile({required this.id, required this.email, required this.name, this.headline, this.location, this.skills = const [], this.summary});

  final String id;
  final String email;
  final String name;
  final String? headline;
  final String? location;
  final List<String> skills;
  final String? summary;

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        id: j['id'] as String,
        email: j['email'] as String,
        name: j['name'] as String? ?? '',
        headline: _s(j['headline']),
        location: _s(j['location']),
        skills: _list(j['skills']),
        summary: _s(j['summary']),
      );
}

class JobSummary {
  JobSummary({
    this.company, this.role, this.location, this.country, this.workMode = 'unknown', this.employmentType, this.salary,
    this.visaSponsorship = 'unknown', this.languages = const [], this.requirements = const [], this.niceToHave = const [],
    this.redFlags = const [], this.matchScore = 0, this.matchReasons = const [], this.missingSkills = const [], this.provider = '',
  });

  final String? company, role, location, country, employmentType, salary;
  final String workMode, visaSponsorship, provider;
  final List<String> languages, requirements, niceToHave, redFlags, matchReasons, missingSkills;
  final int matchScore;

  factory JobSummary.fromJson(Map<String, dynamic> j) => JobSummary(
        company: _s(j['company']),
        role: _s(j['role']),
        location: _s(j['location']),
        country: _s(j['country']),
        workMode: _s(j['workMode']) ?? 'unknown',
        employmentType: _s(j['employmentType']),
        salary: _s(j['salary']),
        visaSponsorship: _s(j['visaSponsorship']) ?? 'unknown',
        languages: _list(j['languages']),
        requirements: _list(j['requirements']),
        niceToHave: _list(j['niceToHave']),
        redFlags: _list(j['redFlags']),
        matchScore: (j['matchScore'] as num?)?.round() ?? 0,
        matchReasons: _list(j['matchReasons']),
        missingSkills: _list(j['missingSkills']),
        provider: _s(j['provider']) ?? '',
      );
}

class JobApplication {
  JobApplication({
    required this.id, required this.company, required this.role, required this.status, this.location, this.country, this.url,
    this.source, this.salary, this.appliedAt, this.followUpAt, this.nextAction, this.contactName, this.contactEmail, this.contactLinkedin,
    this.notes, this.jobDescription, this.aiSummary, this.coverLetter, required this.updatedAt,
  });

  final String id;
  final String company;
  final String role;
  final AppStatus status;
  final String? location, country, url, source, salary, nextAction, contactName, contactEmail, contactLinkedin, notes, jobDescription, coverLetter;
  /// Dates as YYYY-MM-DD, exactly as the API sends them.
  final String? appliedAt, followUpAt;
  final JobSummary? aiSummary;
  final DateTime updatedAt;

  String get place => [location, country].whereType<String>().join(', ');

  bool get followUpDue {
    if (followUpAt == null || !status.isActive) return false;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return followUpAt!.compareTo(today) <= 0;
  }

  factory JobApplication.fromJson(Map<String, dynamic> j) => JobApplication(
        id: j['id'] as String,
        company: j['company'] as String,
        role: j['role'] as String,
        status: AppStatus.parse(j['status'] as String?),
        location: _s(j['location']),
        country: _s(j['country']),
        url: _s(j['url']),
        source: _s(j['source']),
        salary: _s(j['salary']),
        appliedAt: _s(j['appliedAt']),
        followUpAt: _s(j['followUpAt']),
        nextAction: _s(j['nextAction']),
        contactName: _s(j['contactName']),
        contactEmail: _s(j['contactEmail']),
        contactLinkedin: _s(j['contactLinkedin']),
        notes: _s(j['notes']),
        jobDescription: _s(j['jobDescription']),
        aiSummary: j['aiSummary'] is Map<String, dynamic> ? JobSummary.fromJson(j['aiSummary'] as Map<String, dynamic>) : null,
        coverLetter: _s(j['coverLetter']),
        updatedAt: DateTime.tryParse(j['updatedAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

class TimelineEvent {
  TimelineEvent({required this.type, this.fromStatus, this.toStatus, this.message, required this.createdAt});

  final String type;
  final AppStatus? fromStatus, toStatus;
  final String? message;
  final DateTime createdAt;

  factory TimelineEvent.fromJson(Map<String, dynamic> j) => TimelineEvent(
        type: j['type'] as String,
        fromStatus: j['fromStatus'] == null ? null : AppStatus.parse(j['fromStatus'] as String),
        toStatus: j['toStatus'] == null ? null : AppStatus.parse(j['toStatus'] as String),
        message: _s(j['message']),
        createdAt: DateTime.tryParse(j['createdAt']?.toString() ?? '')?.toLocal() ?? DateTime.now(),
      );
}

class DueItem {
  DueItem(this.id, this.company, this.role, this.detail);
  final String id, company, role, detail;
}

class ApplicationStats {
  ApplicationStats({
    required this.total, required this.byStatus, required this.active, required this.responseRate, required this.interviewRate,
    required this.followUpsDue, required this.stale, required this.byCountry, required this.appliedPerWeek,
  });

  final int total, active, responseRate, interviewRate;
  final Map<AppStatus, int> byStatus;
  final List<DueItem> followUpsDue, stale;
  final List<MapEntry<String, int>> byCountry, appliedPerWeek;

  factory ApplicationStats.fromJson(Map<String, dynamic> j) {
    final byStatus = <AppStatus, int>{for (final s in AppStatus.values) s: 0};
    (j['byStatus'] as Map<String, dynamic>? ?? {}).forEach((k, v) => byStatus[AppStatus.parse(k)] = (v as num).toInt());
    List<Map<String, dynamic>> rows(String key) => (j[key] as List? ?? []).cast<Map<String, dynamic>>();
    return ApplicationStats(
      total: (j['total'] as num?)?.toInt() ?? 0,
      active: (j['active'] as num?)?.toInt() ?? 0,
      responseRate: (j['responseRate'] as num?)?.toInt() ?? 0,
      interviewRate: (j['interviewRate'] as num?)?.toInt() ?? 0,
      byStatus: byStatus,
      followUpsDue: rows('followUpsDue').map((r) => DueItem(r['id'] as String, r['company'] as String, r['role'] as String, 'Follow up since ${r['followUpAt']}')).toList(),
      stale: rows('stale').map((r) => DueItem(r['id'] as String, r['company'] as String, r['role'] as String, 'No update for ${r['daysSinceUpdate']} days')).toList(),
      byCountry: rows('byCountry').map((r) => MapEntry(r['country'] as String, (r['count'] as num).toInt())).toList(),
      appliedPerWeek: rows('appliedPerWeek').map((r) => MapEntry(r['week'] as String, (r['count'] as num).toInt())).toList(),
    );
  }
}
