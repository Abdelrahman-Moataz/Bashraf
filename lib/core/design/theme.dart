import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';
import 'type.dart';

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: BColor.text,
    onPrimary: BColor.ink,
    secondary: BColor.brass,
    onSecondary: BColor.ink,
    surface: BColor.surface,
    onSurface: BColor.text,
    error: Color(0xFFFF5A5A),
    onError: BColor.text,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: BColor.ink,
    canvasColor: BColor.ink,
    fontFamily: 'Inter',
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    dividerColor: BColor.line,
    textTheme: const TextTheme(
      displayLarge: BType.display,
      headlineMedium: BType.title,
      titleMedium: BType.headline,
      bodyMedium: BType.body,
      bodySmall: BType.caption,
      labelSmall: BType.eyebrow,
    ),
    iconTheme: const IconThemeData(color: BColor.text, size: 22),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: BColor.inkRaised,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: BColor.inkRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(BRadius.xl)),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _FadeThrough(),
        TargetPlatform.iOS: _FadeThrough(),
        TargetPlatform.linux: _FadeThrough(),
        TargetPlatform.macOS: _FadeThrough(),
        TargetPlatform.windows: _FadeThrough(),
      },
    ),
  );
}

/// Routes fade and lift a hair. No horizontal slide: it reads as Android stock.
class _FadeThrough extends PageTransitionsBuilder {
  const _FadeThrough();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Motion.out,
      reverseCurve: Motion.inOut,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.02),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
