import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'config/supabase_config.dart';
import 'controllers/app_locale.dart';
import 'controllers/saved_places.dart';
import 'models/traveller_profile.dart';
import 'screens/home_screen.dart';
import 'screens/welcome_screen.dart';
import 'theme/mosqscape_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await SupabaseConfig.initialize();
  } catch (error) {
    debugPrint('Supabase initialisation failed: $error');
  }
  final locale = AppLocaleController();
  await locale.load();
  runApp(MyApp(profile: await TravellerProfile.load(), localeController: locale));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.profile, this.localeController});
  final TravellerProfile? profile;
  final AppLocaleController? localeController;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _saved = SavedPlaces()..load();
  late final _locale = widget.localeController ?? AppLocaleController();

  @override
  void dispose() {
    _saved.dispose();
    if (widget.localeController == null) _locale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SavedScope(
      store: _saved,
      child: LocaleScope(
        controller: _locale,
        child: ListenableBuilder(
          listenable: _locale,
          builder: (context, _) => MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Mosqscape',
            theme: buildMosqscapeTheme(),
            locale: _locale.language.locale,
            supportedLocales: const [Locale('en'), Locale('ms')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: widget.profile == null
                ? const WelcomeScreen()
                : HomeScreen(profile: widget.profile!),
          ),
        ),
      ),
    );
  }
}
