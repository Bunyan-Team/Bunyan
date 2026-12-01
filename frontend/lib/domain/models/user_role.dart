import 'package:flutter/material.dart';

/// الأدوار الأساسية داخل تطبيق بُنيان في نسخة الـ MVP.
/// (مدير النظام يعمل عبر لوحة ويب Laravel المستقلة).
enum UserRole {
  homeowner(
    arabicLabel: 'صاحب منزل (مالك)',
    shortLabel: 'واجهة المالك',
    icon: Icons.home_work_outlined,
  ),
  professional(
    arabicLabel: 'مهني / مكتب هندسي / مقاول',
    shortLabel: 'مساحة عمل المهني',
    icon: Icons.architecture_outlined,
  );

  const UserRole({
    required this.arabicLabel,
    required this.shortLabel,
    required this.icon,
  });

  final String arabicLabel;
  final String shortLabel;
  final IconData icon;
}

