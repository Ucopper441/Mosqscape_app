import 'package:flutter/material.dart';
import '../controllers/app_locale.dart';
import '../models/traveller_profile.dart';
import '../theme/mosqscape_theme.dart';
import 'auth_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

/// Matches Figma Sec 01 • Welcome (`12:40`).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  Future<void> _startOnboarding(
    BuildContext context, {
    String name = '',
    String email = '',
    bool isGuest = true,
  }) async {
    final profile = await Navigator.push<TravellerProfile>(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          prefillName: name,
          prefillEmail: email,
          isGuest: isGuest,
        ),
      ),
    );
    if (!context.mounted || profile == null) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => HomeScreen(profile: profile)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    return Scaffold(
      backgroundColor: MosqColors.pine,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/MasjidTerapung1.jpg',
            fit: BoxFit.cover,
            alignment: const Alignment(0, -0.15),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xA3031D1B),
                  Color(0x00031D1B),
                  Color(0x0D031D1B),
                  Color(0xCF031D1B),
                  Color(0xFC031D1B),
                ],
                stops: [0.0, 0.24, 0.42, 0.64, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
              child: Column(
                children: [
                  const MosqscapeBrandMark(light: true),
                  const Spacer(),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      children: [
                        Text(
                          l.tr('Explore Malaysia', 'Teroka Malaysia'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 40,
                            height: 1.08,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -1.4,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          l.tr('your way.', 'cara anda.'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 40,
                            height: 1.08,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -1.4,
                            color: MosqColors.mint,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l.tr(
                            'Find mosques and places you’ll love.',
                            'Cari masjid dan tempat menarik yang anda sukai.',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 28),
                        MosqPillButton(
                          label: l.tr('Create account', 'Daftar akaun'),
                          mint: true,
                          height: 60,
                          onPressed: () async {
                            final account = await Navigator.push<AuthResult>(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const AuthScreen(isSignUp: true),
                              ),
                            );
                            if (!context.mounted || account == null) return;
                            await _startOnboarding(
                              context,
                              name: account.name,
                              email: account.email,
                              isGuest: false,
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: TextButton(
                            onPressed: () => _startOnboarding(context),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              textStyle: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                            child: Text(
                              l.tr('Continue as guest', 'Teruskan sebagai tetamu'),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: TextButton(
                            onPressed: () async {
                              final account = await Navigator.push<AuthResult>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const AuthScreen(isSignUp: false),
                                ),
                              );
                              if (!context.mounted || account == null) return;
                              final existing = await TravellerProfile.load();
                              if (!context.mounted) return;
                              final profile = (existing ??
                                      const TravellerProfile())
                                  .copyWith(
                                    name: account.name.isNotEmpty
                                        ? account.name
                                        : existing?.name ?? '',
                                    email: account.email,
                                    isGuest: false,
                                  );
                              await profile.save();
                              if (!context.mounted) return;
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => HomeScreen(profile: profile),
                                ),
                              );
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              textStyle: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                            ),
                            child: Text(
                              l.tr(
                                'I already have an account',
                                'Saya sudah ada akaun',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
