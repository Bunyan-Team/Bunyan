import 'package:flutter/material.dart';

import '../motion/bunyan_motion.dart';
import 'bunyan_colors.dart';
import 'bunyan_spacing.dart';
import 'bunyan_typography.dart';

/// تهيئة ThemeData الموحدة لتطبيق «بُنيان» وفق Material 3.
abstract final class BunyanTheme {
  static ThemeData get light {
    const colorScheme = ColorScheme.light(
      primary: BunyanColors.primary800,
      onPrimary: Colors.white,
      primaryContainer: BunyanColors.primary100,
      onPrimaryContainer: BunyanColors.primary900,
      secondary: BunyanColors.accent500,
      onSecondary: Colors.white,
      secondaryContainer: BunyanColors.accent100,
      onSecondaryContainer: BunyanColors.accent700,
      surface: BunyanColors.cardBg,
      onSurface: BunyanColors.inkPrimary,
      error: BunyanColors.dangerInk,
      onError: Colors.white,
      outline: BunyanColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: BunyanTypography.fontFamily,
      textTheme: BunyanTypography.textTheme,
      scaffoldBackgroundColor: BunyanColors.scaffoldBg,
      colorScheme: colorScheme,
      splashFactory: InkRipple.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: BunyanPageTransitionsBuilder(),
          TargetPlatform.iOS: BunyanPageTransitionsBuilder(),
          TargetPlatform.windows: BunyanPageTransitionsBuilder(),
          TargetPlatform.macOS: BunyanPageTransitionsBuilder(),
          TargetPlatform.linux: BunyanPageTransitionsBuilder(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: BunyanColors.cardBg,
        foregroundColor: BunyanColors.inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),
      dividerTheme: const DividerThemeData(
        color: BunyanColors.border,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: BunyanColors.cardBg,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BunyanSpacing.radiusLg),
          side: const BorderSide(color: BunyanColors.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: BunyanColors.primary800,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BunyanSpacing.radiusMd),
          ),
          textStyle: const TextStyle(
            fontFamily: BunyanTypography.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: BunyanColors.primary800,
          backgroundColor: BunyanColors.cardBg,
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: const BorderSide(color: BunyanColors.primary800),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BunyanSpacing.radiusMd),
          ),
          textStyle: const TextStyle(
            fontFamily: BunyanTypography.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BunyanColors.proTileBg,
        labelStyle: const TextStyle(
          fontFamily: BunyanTypography.fontFamily,
          fontSize: 12.8,
          color: BunyanColors.inkMuted,
        ),
        floatingLabelStyle: const TextStyle(
          fontFamily: BunyanTypography.fontFamily,
          fontSize: 12.4,
          fontWeight: FontWeight.w700,
          color: BunyanColors.proCharcoal,
        ),
        hintStyle: const TextStyle(
          fontFamily: BunyanTypography.fontFamily,
          fontSize: 13.4,
          color: BunyanColors.inkHint,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BunyanSpacing.radiusMd),
          borderSide: const BorderSide(color: BunyanColors.proBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BunyanSpacing.radiusMd),
          borderSide: const BorderSide(color: BunyanColors.proBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BunyanSpacing.radiusMd),
          borderSide: const BorderSide(
            color: BunyanColors.proCharcoal,
            width: 1.4,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BunyanSpacing.radiusMd),
          borderSide: const BorderSide(color: BunyanColors.dangerInk),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BunyanSpacing.radiusMd),
          borderSide: const BorderSide(
            color: BunyanColors.dangerInk,
            width: 1.4,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        showCheckmark: false,
        surfaceTintColor: Colors.transparent,
        backgroundColor: BunyanColors.proTileBg,
        selectedColor: BunyanColors.proCharcoal,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        side: WidgetStateBorderSide.resolveWith((states) {
          return BorderSide(
            color: states.contains(WidgetState.selected)
                ? BunyanColors.proCharcoal
                : BunyanColors.proBorder,
          );
        }),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          fontFamily: BunyanTypography.fontFamily,
          fontSize: 12.6,
          fontWeight: FontWeight.w600,
          color: WidgetStateColor.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? Colors.white
                : BunyanColors.proCharcoal;
          }),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: BunyanColors.proBorder),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shadowColor: const Color(0x18000000),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: BunyanColors.proBorder),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: BunyanColors.cardBg,
        indicatorColor: BunyanColors.primary100,
        surfaceTintColor: Colors.transparent,
        height: 66,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: BunyanTypography.fontFamily,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? BunyanColors.primary800 : BunyanColors.inkMuted,
          );
        }),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: BunyanColors.cardBg,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: Color(0xFFD2CEC7),
        dragHandleSize: Size(38, 4),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
      ),
    );
  }
}

