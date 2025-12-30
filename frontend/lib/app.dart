import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'services/theme_service.dart';
import 'services/translation_service.dart';
import 'screens/splash_screen.dart';

class VoiceTaskApp extends StatefulWidget {
  const VoiceTaskApp({super.key});

  @override
  State<VoiceTaskApp> createState() => _VoiceTaskAppState();
}

class _VoiceTaskAppState extends State<VoiceTaskApp> {
  final ThemeService _themeService = ThemeService();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _themeService,
      builder: (context, _) {
        return ValueListenableBuilder<String>(
          valueListenable: TranslationService.currentLanguage,
          builder: (context, lang, child) {
            return MaterialApp(
              title: 'VoiceTask',
              debugShowCheckedModeBanner: false,
              theme: _themeService.currentTheme.themeData,
              home: SplashScreen(themeService: _themeService),
              locale: Locale(lang),
              supportedLocales: const [
                Locale('en'),
                Locale('fr'),
                Locale('ar'),
                Locale('es'),
                Locale('de'),
              ],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
            );
          },
        );
      },
    );
  }
}
