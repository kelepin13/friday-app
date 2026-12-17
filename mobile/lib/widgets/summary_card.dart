import 'package:flutter/material.dart';
import '../data/models/models.dart';

/// Shows an AI job analysis: match score, key facts, requirements and gaps.
class JobSummaryCard extends StatelessWidget {
  const JobSummaryCard(this.s, {super.key});
  final JobSummary s;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = s.matchScore >= 70 ? Colors.green : s.matchScore >= 40 ? Colors.orange : Colors.red;
    final facts = <(IconData, String)>[
      if (s.location != null || s.country != null) (Icons.place_outlined, [s.location, s.country].whereType<String>().join(', ')),
      if (s.workMode != 'unknown') (Icons.home_work_outlined, s.workMode[0].toUpperCase() + s.workMode.substring(1)),
      if (s.employmentType != null) (Icons.schedule, s.employmentType!),
      if (s.salary != null) (Icons.payments_outlined, s.salary!),
      if (s.languages.isNotEmpty) (Icons.translate, s.languages.join(', ')),
      (Icons.flight_takeoff, switch (s.visaSponsorship) { 'yes' => 'Visa / relocation support', 'no' => 'No visa sponsorship', _ => 'Visa sponsorship not mentioned' }),
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        SizedBox(
          width: 64,
          height: 64,
          child: Stack(alignment: Alignment.center, children: [
            CircularProgressIndicator(value: s.matchScore / 100, strokeWidth: 6, color: color, backgroundColor: color.withValues(alpha: 0.15)),
            Text('${s.matchScore}%', style: TextStyle(fontWeight: FontWeight.w800, color: color)),
          ]),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.role ?? 'Unknown role', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            if (s.company != null) Text(s.company!, style: TextStyle(color: scheme.onSurfaceVariant)),
            Text('Match with your profile', style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
          ]),
        ),
      ]),
      const SizedBox(height: 12),
      for (final (icon, text) in facts)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [Icon(icon, size: 16, color: scheme.onSurfaceVariant), const SizedBox(width: 8), Expanded(child: Text(text))]),
        ),
      _list(context, 'Why you fit', s.matchReasons, Icons.check_circle_outline, Colors.green),
      _list(context, 'Skills to brush up', s.missingSkills, Icons.school_outlined, Colors.orange),
      _list(context, 'Requirements', s.requirements, Icons.chevron_right, scheme.onSurfaceVariant),
      _list(context, 'Nice to have', s.niceToHave, Icons.add, scheme.onSurfaceVariant),
      _list(context, 'Red flags', s.redFlags, Icons.warning_amber, Colors.red),
      if (s.provider == 'mock')
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text('Offline analysis (no AI key on the server): results are approximate.',
              style: TextStyle(fontSize: 11.5, fontStyle: FontStyle.italic, color: scheme.onSurfaceVariant)),
        ),
    ]);
  }

  Widget _list(BuildContext context, String title, List<String> items, IconData icon, Color color) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        for (final i in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(child: Text(i)),
            ]),
          ),
      ]),
    );
  }
}
