// lib/theme.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const bg = Color(0xFFF6F7FB);
  static const surface = Colors.white;
  static const surfaceAlt = Color(0xFFF0F2F8);
  static const border = Color(0xFFE5E9F2);
  static const borderDark = Color(0xFFCDD3E4);
  static const textPrimary = Color(0xFF0E1117);
  static const textSecondary = Color(0xFF6B7280);
  static const textMuted = Color(0xFFAAB4C8);
  static const accent = Color(0xFF4F63F0);
  static const accentLight = Color(0xFFEEF0FD);
  static const accentDark = Color(0xFF3B4FD8);
  static const green = Color(0xFF16A34A);
  static const greenLight = Color(0xFFDCFCE7);
  static const amber = Color(0xFFD97706);
  static const amberLight = Color(0xFFFEF3C7);
  static const red = Color(0xFFDC2626);
  static const redLight = Color(0xFFFEE2E2);
  static const blue = Color(0xFF0284C7);
  static const blueLight = Color(0xFFE0F2FE);
  static const purple = Color(0xFF7C3AED);
  static const purpleLight = Color(0xFFEDE9FE);
  static const orange = Color(0xFFEA580C);
  static const orangeLight = Color(0xFFFFF7ED);

  static Color priorityColor(String p) => p == 'high'
      ? red
      : p == 'medium'
          ? amber
          : green;
  static Color priorityLight(String p) => p == 'high'
      ? redLight
      : p == 'medium'
          ? amberLight
          : greenLight;

  static Color projectTypeColor(String t) {
    switch (t) {
      case 'thesis':
        return purple;
      case 'system':
        return accent;
      case 'both':
        return blue;
      case 'graphics':
        return orange;
      default:
        return textSecondary;
    }
  }

  static Color projectTypeLight(String t) {
    switch (t) {
      case 'thesis':
        return purpleLight;
      case 'system':
        return accentLight;
      case 'both':
        return blueLight;
      case 'graphics':
        return orangeLight;
      default:
        return surfaceAlt;
    }
  }
}

class AppTheme {
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: const ColorScheme.light(
          primary: AppColors.accent,
          secondary: AppColors.accent,
          surface: AppColors.surface,
          background: AppColors.bg,
          error: AppColors.red,
        ),
        textTheme: GoogleFonts.interTextTheme().copyWith(
          headlineLarge:
              GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 24),
          headlineMedium:
              GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 20),
          headlineSmall:
              GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 17),
          titleLarge:
              GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 16),
          titleMedium:
              GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
          bodyLarge: GoogleFonts.inter(fontSize: 15),
          bodyMedium: GoogleFonts.inter(fontSize: 14),
          bodySmall:
              GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.surface,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: GoogleFonts.inter(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700),
          iconTheme: const IconThemeData(color: AppColors.textPrimary),
          surfaceTintColor: Colors.transparent,
        ),
        cardTheme: CardThemeData(
          color: AppColors.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.border),
          ),
          margin: EdgeInsets.zero,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.surfaceAlt,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.border)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  const BorderSide(color: AppColors.accent, width: 1.5)),
          labelStyle:
              const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accent,
            foregroundColor: Colors.white,
            elevation: 0,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            textStyle:
                GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          ),
        ),
        dividerTheme: const DividerThemeData(
            color: AppColors.border, space: 1, thickness: 1),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: AppColors.surface,
          selectedItemColor: AppColors.accent,
          unselectedItemColor: AppColors.textMuted,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          selectedLabelStyle:
              TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          unselectedLabelStyle: TextStyle(fontSize: 11),
        ),
      );
}

// ── Reusable widgets ───────────────────────────────────────────────────────

class AppBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color bgColor;
  const AppBadge(
      {super.key,
      required this.label,
      required this.color,
      required this.bgColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: bgColor, borderRadius: BorderRadius.circular(20)),
      child: Text(label,
          style: GoogleFonts.inter(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2)),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionHeader({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  const StatCard(
      {super.key,
      required this.label,
      required this.value,
      required this.color,
      required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: FittedBox(
        alignment: Alignment.topLeft,
        fit: BoxFit.scaleDown,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(height: 10),
            Text(value,
                style: GoogleFonts.inter(
                    fontSize: 20, fontWeight: FontWeight.w700, color: color),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 1),
            Text(label,
                style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    letterSpacing: 0.2),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

// ── Utility functions ──────────────────────────────────────────────────────

String fmtTime(String t) {
  final p = t.split(':');
  final h = int.parse(p[0]);
  return '${h % 12 == 0 ? 12 : h % 12}:${p[1]} ${h >= 12 ? 'PM' : 'AM'}';
}

String fmtMins(int? mins) {
  if (mins == null) return '';
  if (mins < 60) return '${mins}m';
  final h = mins ~/ 60;
  final r = mins % 60;
  return r > 0 ? '${h}h ${r}m' : '${h}h';
}

String fmtDate(String? d) {
  if (d == null || d.isEmpty) return '';
  final dt = DateTime.tryParse(d);
  if (dt == null) return d;
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
}

String fmtGHS(double v) =>
    'GHS ${v.toStringAsFixed(2).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+\.)'), (m) => '${m[1]},')}';

int daysUntil(String deadline) {
  final d = DateTime.tryParse(deadline);
  if (d == null) return 0;
  return d.difference(DateTime.now()).inDays;
}

String projectTypeLabel(String t) {
  switch (t) {
    case 'thesis':
      return 'Thesis';
    case 'system':
      return 'System';
    case 'both':
      return 'Thesis + System';
    case 'graphics':
      return 'Graphics';
    default:
      return t;
  }
}

class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 10, bottom: 4),
        width: 36,
        height: 4,
        decoration: BoxDecoration(
            color: AppColors.border, borderRadius: BorderRadius.circular(2)),
      );
}
