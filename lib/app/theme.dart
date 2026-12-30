import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Raffa brand: near-black, glowing lime green, soft dark cards. No orange anywhere.
class RC {
  static const bg = Color(0xFF050605);
  static const surface = Color(0xFF0D110D);
  static const surface2 = Color(0xFF141A14);
  static const line = Color(0xFF1D241D);
  static const green = Color(0xFF94E04C);
  static const greenDeep = Color(0xFF15210E);
  static const greenTint = Color(0xFF0F170B);
  static const greenEdge = Color(0xFF3E5F22);
  static const onGreen = Color(0xFF0A1004);
  static const text = Color(0xFFF2F5F0);
  static const soft = Color(0xFFA7B0A6);
  static const dim = Color(0xFF8A948A);
  static const faint = Color(0xFF4A564A);
  static const water = Color(0xFF5FB4FF);
  static const carbs = Color(0xFF5FB4FF);
  static const fat = Color(0xFFFF7AAE);
  static const danger = Color(0xFFFF6B6B);

  static const r = 20.0;
  static const rSmall = 14.0;

  static List<BoxShadow> glow([double o = .35, double blur = 24]) =>
      [BoxShadow(color: green.withOpacity(o), blurRadius: blur, spreadRadius: -4)];
}

ThemeData buildTheme() {
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  final text = GoogleFonts.getTextTheme('IBM Plex Sans Arabic', base.textTheme).apply(bodyColor: RC.text, displayColor: RC.text);
  return base.copyWith(
    scaffoldBackgroundColor: RC.bg,
    colorScheme: const ColorScheme.dark(
      primary: RC.green,
      onPrimary: RC.onGreen,
      secondary: RC.green,
      surface: RC.surface,
      onSurface: RC.text,
      error: RC.danger,
    ),
    textTheme: text.copyWith(
      displaySmall: text.displaySmall?.copyWith(fontWeight: FontWeight.w700, height: 1.2),
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      bodyMedium: text.bodyMedium?.copyWith(height: 1.5),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: RC.bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: text.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.w700, color: RC.text),
    ),
    dividerColor: RC.line,
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: RC.surface2,
      contentTextStyle: TextStyle(color: RC.text),
      behavior: SnackBarBehavior.floating,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: RC.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(RC.rSmall),
        borderSide: const BorderSide(color: RC.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(RC.rSmall),
        borderSide: const BorderSide(color: RC.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(RC.rSmall),
        borderSide: const BorderSide(color: RC.green, width: 1.5),
      ),
      labelStyle: const TextStyle(color: RC.dim),
      hintStyle: const TextStyle(color: Color(0xFF6F7A6E)),
      prefixIconColor: const Color(0xFF6F7A6E),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: RC.green,
        foregroundColor: RC.onGreen,
        disabledBackgroundColor: const Color(0xFF172012),
        disabledForegroundColor: const Color(0xFF5A6656),
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: RC.text,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: RC.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(RC.rSmall)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: RC.green)),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? RC.text : RC.dim),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? RC.green : RC.surface2),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: RC.bg,
      indicatorColor: RC.greenDeep,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(fontSize: 12, color: s.contains(WidgetState.selected) ? RC.text : RC.dim, fontWeight: FontWeight.w600),
      ),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? RC.green : RC.dim)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Color(0xFF0A0D0A), showDragHandle: true, dragHandleColor: Color(0xFF2A322A)),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilderCompat(), TargetPlatform.iOS: CupertinoPageTransitionsBuilder()},
    ),
  );
}

/// Light fade+slide transition for Android (kept local to avoid depending on newer Flutter APIs).
class FadeForwardsPageTransitionsBuilderCompat extends PageTransitionsBuilder {
  const FadeForwardsPageTransitionsBuilderCompat();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> a, Animation<double> b, Widget child) {
    final curved = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  }
}
