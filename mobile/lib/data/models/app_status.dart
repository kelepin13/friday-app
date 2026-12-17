import 'package:flutter/material.dart';

/// Mirrors APPLICATION_STATUSES in the backend.
enum AppStatus {
  wishlist('Wishlist', Icons.bookmark_border, Colors.blueGrey),
  applied('Applied', Icons.send_outlined, Colors.blue),
  screening('Screening', Icons.phone_in_talk_outlined, Colors.teal),
  interview('Interview', Icons.groups_outlined, Colors.indigo),
  offer('Offer', Icons.celebration_outlined, Colors.green),
  rejected('Rejected', Icons.close, Colors.red),
  ghosted('Ghosted', Icons.visibility_off_outlined, Colors.grey),
  withdrawn('Withdrawn', Icons.undo, Colors.brown);

  const AppStatus(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;

  static AppStatus parse(String? value) =>
      AppStatus.values.firstWhere((s) => s.name == value, orElse: () => AppStatus.wishlist);

  bool get isActive => const [applied, screening, interview, offer].contains(this);
}
