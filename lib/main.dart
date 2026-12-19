import 'package:flutter/material.dart';

import 'config/supabase_config.dart';
import 'screens/welcome_screen.dart';
import 'screens/home_screen.dart';
import 'models/traveller_profile.dart';
import 'controllers/saved_places.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await SupabaseConfig.initialize();
  } catch (error) {
    debugPrint('Supabase initialisation failed: $error');
  }
  runApp(MyApp(profile: await TravellerProfile.load()));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.profile});
  final TravellerProfile? profile;
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _saved = SavedPlaces()..load();
  @override
  void dispose() {
    _saved.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SavedScope(
      store: _saved,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Mosqscape',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF356246), // Mosque app green
          ),
          scaffoldBackgroundColor: Colors.white,
        ),
        home: widget.profile == null
            ? const WelcomeScreen()
            : HomeScreen(profile: widget.profile!),
      ),
    );
  }
}
