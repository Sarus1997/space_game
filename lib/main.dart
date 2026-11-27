import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game/space_game_screen.dart';
import 'l10n.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const SpaceGameApp());
}

class SpaceGameApp extends StatefulWidget {
  const SpaceGameApp({super.key});

  @override
  State<SpaceGameApp> createState() => _SpaceGameAppState();
}

class _SpaceGameAppState extends State<SpaceGameApp> {
  late final LanguageController _language = LanguageController();
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString('app_language');
    if (!mounted) return;
    setState(() {
      _language.setLanguage(
        code == AppLanguage.thai.code ? AppLanguage.thai : AppLanguage.english,
      );
      _loaded = true;
    });
  }

  Future<void> _saveLanguage(AppLanguage language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', language.code);
  }

  @override
  void dispose() {
    _language.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LanguageScope(
      notifier: _language,
      child: AnimatedBuilder(
        animation: _language,
        builder: (context, _) {
          return MaterialApp(
            title: 'Spark Interceptor',
            debugShowCheckedModeBanner: false,
            locale: _language.language.locale,
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en'), Locale('th')],
            theme: ThemeData.dark(useMaterial3: true),
            home: _loaded
                ? SpaceGameScreen(
                    onLanguageChanged: (language) async {
                      _language.setLanguage(language);
                      await _saveLanguage(language);
                    },
                  )
                : const Scaffold(
                    backgroundColor: Color(0xFF050812),
                    body: Center(child: CircularProgressIndicator()),
                  ),
          );
        },
      ),
    );
  }
}
