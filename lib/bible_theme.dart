import 'package:flutter/material.dart';

ThemeData bibleTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors = ColorScheme.fromSeed(
    seedColor: const Color(0xff696133),
    brightness: brightness,
    primary: dark ? const Color(0xffe2c992) : const Color(0xff595025),
    onPrimary: dark ? const Color(0xff292016) : const Color(0xfffff8e8),
    surface: dark ? const Color(0xff291f17) : const Color(0xfff7e7c5),
    onSurface: dark ? const Color(0xfffae9cb) : const Color(0xff302215),
    onSurfaceVariant: dark ? const Color(0xffdec8a7) : const Color(0xff59432d),
    surfaceContainerLow: dark ? const Color(0xff34271d) : const Color(0xfffff2d6),
    surfaceContainer: dark ? const Color(0xff3a2c20) : const Color(0xfff1dfb8),
    surfaceContainerHigh: dark ? const Color(0xff443223) : const Color(0xffeddbb4),
    outline: dark ? const Color(0xffb69a73) : const Color(0xff806344),
    outlineVariant: dark ? const Color(0xff654f37) : const Color(0xffc6a77d),
    primaryContainer: dark ? const Color(0xff544629) : const Color(0xffe9d9aa),
    onPrimaryContainer: dark ? const Color(0xffffedc0) : const Color(0xff342a15),
  );
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
    side: BorderSide(color: colors.outlineVariant),
  );
  return ThemeData(
    colorScheme: colors,
    fontFamily: 'serif',
    scaffoldBackgroundColor: colors.surface,
    canvasColor: colors.surfaceContainerLow,
    cardTheme: CardThemeData(
      elevation: 0,
      color: colors.surfaceContainerLow,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: shape,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      surfaceTintColor: Colors.transparent,
      shape: Border(bottom: BorderSide(color: colors.outlineVariant)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      indicatorColor: colors.primaryContainer,
      height: 76,
    ),
    dividerTheme: DividerThemeData(color: colors.outlineVariant),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: colors.surfaceContainerLow),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: colors.onSurface,
      contentTextStyle: TextStyle(color: colors.surface, fontFamily: 'serif'),
    ),
  );
}
