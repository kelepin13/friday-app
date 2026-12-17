import 'package:flutter/material.dart';

class AppTheme {
  static const seed = Color(0xFF2563EB);

  static ThemeData light() => ThemeData(useMaterial3: true, colorSchemeSeed: seed, brightness: Brightness.light);
  static ThemeData dark() => ThemeData(useMaterial3: true, colorSchemeSeed: seed, brightness: Brightness.dark);
}

/// Outlined text field decoration used across forms.
InputDecoration fieldDecoration(String label, {String? hint, IconData? icon}) => InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon),
      border: const OutlineInputBorder(),
    );
