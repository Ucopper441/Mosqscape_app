import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import '../models/traveller_profile.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width > 740;
    return Scaffold(
      backgroundColor: const Color(0xff073d38),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/Masjid_Kristal_1.jpg',
            fit: BoxFit.cover,
            alignment: const Alignment(.25, 0),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: wide ? Alignment.centerLeft : Alignment.bottomCenter,
                end: wide ? Alignment.centerRight : Alignment.topCenter,
                colors: const [
                  Color(0xff052e2c),
                  Color(0xc2093533),
                  Color(0x12002629),
                  Color(0x50002629),
                ],
                stops: const [0, .32, .78, 1],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? 72 : 26,
                vertical: 30,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.mosque_rounded,
                        color: Color(0xfff6d396),
                        size: 32,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Mosqscape',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.7,
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Align(
                      alignment: wide
                          ? Alignment.centerLeft
                          : Alignment.bottomCenter,
                      child: SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 510),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'EXPLORE MALAYSIA',
                                style: TextStyle(
                                  color: Color(0xffffdf9d),
                                  fontSize: 12,
                                  letterSpacing: 2.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Every mosque\nhas a story.',
                                style: TextStyle(
                                  fontSize: wide ? 64 : 43,
                                  height: 1.04,
                                  letterSpacing: -1.8,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 18),
                              const Text(
                                'Find a mosque, discover its history and explore the places around it.',
                                style: TextStyle(
                                  fontSize: 17,
                                  height: 1.45,
                                  color: Color(0xffe2eeea),
                                ),
                              ),
                              const SizedBox(height: 32),
                              SizedBox(
                                width: wide ? 270 : double.infinity,
                                height: 58,
                                child: FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xfffff9ee),
                                    foregroundColor: const Color(0xff083e36),
                                  ),
                                  onPressed: () async {
                                    final profile =
                                        await Navigator.push<TravellerProfile>(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const ProfileScreen(),
                                          ),
                                        );
                                    if (!context.mounted || profile == null)
                                      return;
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            HomeScreen(profile: profile),
                                      ),
                                    );
                                  },
                                  child: const Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            'Start exploring',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 17,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Icon(Icons.arrow_forward_rounded),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                          ),
                        ),
                      ),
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
