import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AmalColors {
  AmalColors._();

  static const navy = Color(0xFF0F2A5C);
  static const navyDeep = Color(0xFF0A1C3D);
  static const gold = Color(0xFFC9A44C);
  static const goldSoft = Color(0xFFE8D5A3);
  static const ink = Color(0xFF101B2D);
  static const surface = Color(0xFFF7F8FA);
  static const cream = Color(0xFFF6F0E6);
  static const border = Color(0xFFE2E6EE);
  static const muted = Color(0xFF5B6577);
  static const success = Color(0xFF0F8A4B);
  static const danger = Color(0xFFC62828);
}

class AmalTheme {
  AmalTheme._();

  static ThemeData light({bool useGoogleFonts = true}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AmalColors.navy,
      primary: AmalColors.navy,
      onPrimary: Colors.white,
      secondary: AmalColors.gold,
      onSecondary: AmalColors.navyDeep,
      surface: Colors.white,
      onSurface: AmalColors.ink,
      error: AmalColors.danger,
      onError: Colors.white,
      brightness: Brightness.light,
    ).copyWith(
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: AmalColors.surface,
      surfaceContainer: AmalColors.surface,
      surfaceContainerHigh: const Color(0xFFF0F3F8),
      surfaceContainerHighest: const Color(0xFFE8ECF3),
      outline: AmalColors.border,
      outlineVariant: const Color(0xFFE8ECF3),
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: AmalColors.surface,
      dividerColor: const Color(0xFFE8ECF3),
    );

    TextStyle font({
      double? fontSize,
      FontWeight? fontWeight,
      Color? color,
    }) {
      if (!useGoogleFonts) {
        return TextStyle(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
        );
      }
      return GoogleFonts.dmSans(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
      );
    }

    final textTheme = (useGoogleFonts
            ? GoogleFonts.dmSansTextTheme(base.textTheme)
            : base.textTheme)
        .apply(bodyColor: AmalColors.ink, displayColor: AmalColors.ink);

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AmalColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: font(
          fontWeight: FontWeight.w700,
          fontSize: 18,
          color: AmalColors.ink,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shadowColor: AmalColors.navy.withValues(alpha: 0.08),
        indicatorColor: AmalColors.navy.withValues(alpha: 0.12),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AmalColors.navy : AmalColors.muted,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return font(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? AmalColors.navy : AmalColors.muted,
          );
        }),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: AmalColors.navy,
        unselectedItemColor: AmalColors.muted,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AmalColors.navy,
        unselectedLabelColor: AmalColors.muted,
        indicatorColor: AmalColors.gold,
        dividerColor: const Color(0xFFE8ECF3),
        labelStyle: font(fontWeight: FontWeight.w800, fontSize: 13),
        unselectedLabelStyle: font(fontWeight: FontWeight.w600, fontSize: 13),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AmalColors.navy,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AmalColors.navy.withValues(alpha: 0.45),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: font(fontWeight: FontWeight.w700),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AmalColors.navy,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: font(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AmalColors.navy,
          side: const BorderSide(color: AmalColors.navy, width: 1.4),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: font(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AmalColors.navy,
          textStyle: font(fontWeight: FontWeight.w700),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return AmalColors.navy;
            return Colors.white;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return Colors.white;
            return AmalColors.ink;
          }),
          iconColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return Colors.white;
            return AmalColors.navy;
          }),
          side: WidgetStateProperty.all(
            const BorderSide(color: AmalColors.border),
          ),
          textStyle: WidgetStateProperty.all(
            font(fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return AmalColors.muted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AmalColors.navy;
          return const Color(0xFFE4E9F2);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AmalColors.navy;
          return Colors.white;
        }),
        checkColor: WidgetStateProperty.all(Colors.white),
        side: const BorderSide(color: AmalColors.border, width: 1.5),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AmalColors.navy;
          return AmalColors.muted;
        }),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: Colors.white,
        selectedColor: AmalColors.navy,
        checkmarkColor: Colors.white,
        labelStyle: WidgetStateTextStyle.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return font(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? Colors.white : AmalColors.ink,
          );
        }),
        secondaryLabelStyle: font(
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        side: WidgetStateBorderSide.resolveWith((states) {
          return BorderSide(
            color: states.contains(WidgetState.selected)
                ? AmalColors.navy
                : AmalColors.border,
          );
        }),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: font(
          fontWeight: FontWeight.w800,
          fontSize: 18,
          color: AmalColors.ink,
        ),
        contentTextStyle: font(
          fontSize: 14,
          color: AmalColors.muted,
        ).copyWith(height: 1.45),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: AmalColors.border,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AmalColors.navyDeep,
        contentTextStyle: font(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        labelStyle: font(color: AmalColors.muted),
        hintStyle: font(color: AmalColors.muted.withValues(alpha: 0.75)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AmalColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AmalColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AmalColors.navy, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AmalColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AmalColors.danger, width: 1.6),
        ),
      ),
    );
  }
}
