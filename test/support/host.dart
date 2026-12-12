import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:quran_yahdi/core/theme/app_theme.dart';
import 'package:quran_yahdi/l10n/app_localizations.dart';

/// Canonical MaterialApp shell shared by widget tests (locale ar/en, app
/// theme, l10n delegates). [wrap] applies around the MaterialApp so cubit
/// providers keep their original topology (wrap-outside vs inside [home]);
/// [textScale] non-null mirrors the text-scale probes' MediaQuery builder;
/// [theme] replaces the shipped light theme (prayer-palette tests), so the
/// app stays the single place that builds a MaterialApp.
///
/// Build test apps through this (or [pumpAppHost]); a raw `MaterialApp` in a
/// test is caught by `test/test_harness_guard_test.dart`, whose allowlist only
/// shrinks.
Widget appShell({
  required Widget home,
  Locale locale = const Locale('ar'),
  double? textScale,
  ThemeData? theme,
  Widget Function(Widget app)? wrap,
}) {
  final app = MaterialApp(
    locale: locale,
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: theme ?? AppTheme.light,
    builder: textScale == null
        ? null
        : (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
    home: home,
  );
  return wrap == null ? app : wrap(app);
}

/// Canonical routed shell: a [MaterialApp.router] driven by [router] with the
/// same locale / theme / delegate decisions as [appShell]. Route-stack tests
/// that own a real GoRouter build the app through this helper.
Widget routedAppShell({
  required GoRouter router,
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  ThemeData? darkTheme,
  ThemeMode themeMode = ThemeMode.system,
}) => MaterialApp.router(
  routerConfig: router,
  locale: locale,
  themeMode: themeMode,
  darkTheme: darkTheme,
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: theme ?? AppTheme.light,
);

/// Pumps [appShell] and settles unless [settle] is false (bounded-pump sites
/// keep their own pump sequence).
Future<void> pumpAppHost(
  WidgetTester tester, {
  required Widget home,
  Locale locale = const Locale('ar'),
  double? textScale,
  ThemeData? theme,
  Widget Function(Widget app)? wrap,
  bool settle = true,
}) async {
  await tester.pumpWidget(
    appShell(
      home: home,
      locale: locale,
      textScale: textScale,
      theme: theme,
      wrap: wrap,
    ),
  );
  if (settle) {
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 10),
    );
  }
}
