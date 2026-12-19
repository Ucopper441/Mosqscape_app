import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../controllers/app_locale.dart';
import '../models/traveller_profile.dart';
import '../theme/mosqscape_theme.dart';
import '../widgets/state_views.dart';
import 'location_picker_screen.dart';

/// Matches Figma Sec 17 (`Settings` / `Tetapan`, `29:92` & `29:127`)
/// plus links to `Language preferences` (`29:162`) and Permission screens (Sec 18 & 20).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.profile,
    required this.onEditDisplayMode,
    required this.onLocationPicked,
  });

  final TravellerProfile profile;
  final VoidCallback onEditDisplayMode;
  final ValueChanged<String> onLocationPicked;

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    return Scaffold(
      backgroundColor: MosqColors.canvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          children: [
            Row(
              children: [
                const MosqBackButton(),
                Expanded(
                  child: Text(
                    l.tr('My profile', 'Profil saya'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: MosqColors.pine,
                    ),
                  ),
                ),
                const SizedBox(width: 44),
              ],
            ),
            const SizedBox(height: 28),
            Text(
              l.tr('Settings', 'Tetapan'),
              style: const TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.1,
                color: MosqColors.pine,
              ),
            ),
            const SizedBox(height: 28),
            _SectionHeading(
              l.tr('Language and display', 'Bahasa dan paparan'),
            ),
            const SizedBox(height: 12),
            _SettingsTile(
              icon: Icons.language_rounded,
              title: l.tr('App language', 'Bahasa aplikasi'),
              subtitle: l.language.label,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const LanguagePreferencesScreen(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _SettingsTile(
              icon: Icons.devices_outlined,
              title: l.tr('Display mode', 'Mod paparan'),
              subtitle: l.tr('Choose your layout', 'Pilih susun atur'),
              onTap: onEditDisplayMode,
            ),
            const SizedBox(height: 28),
            _SectionHeading(l.tr('Permissions', 'Kebenaran')),
            const SizedBox(height: 12),
            _SettingsTile(
              icon: Icons.location_on_outlined,
              title: l.tr('Location', 'Lokasi'),
              subtitle: l.tr('Find mosques nearby', 'Cari masjid berdekatan'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => LocationPermissionScreen(
                    onManualLocation: (city) {
                      onLocationPicked(city);
                      Navigator.pop(context);
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _SettingsTile(
              icon: Icons.mic_none_rounded,
              title: l.tr('Microphone', 'Mikrofon'),
              subtitle: l.tr('Use voice search', 'Gunakan carian suara'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MicrophonePermissionScreen(),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              l.tr(
                'You can also choose a city and type your search.',
                'Anda juga boleh memilih bandar dan menaip carian anda.',
              ),
              style: const TextStyle(
                fontSize: 15,
                height: 1.48,
                fontWeight: FontWeight.w500,
                color: MosqColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 19,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
      color: MosqColors.pine,
    ),
  );
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: MosqColors.surface,
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 82),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: MosqColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: MosqColors.mintSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: MosqColors.emerald, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: MosqColors.pine,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: MosqColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: MosqColors.muted),
          ],
        ),
      ),
    ),
  );
}

/// Matches Figma Sec 17 • Language preferences (`29:162`).
class LanguagePreferencesScreen extends StatefulWidget {
  const LanguagePreferencesScreen({super.key});

  @override
  State<LanguagePreferencesScreen> createState() =>
      _LanguagePreferencesScreenState();
}

class _LanguagePreferencesScreenState extends State<LanguagePreferencesScreen> {
  AppLanguage? _selected;

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    final selected = _selected ?? l.language;

    return Scaffold(
      backgroundColor: MosqColors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  MosqBackButton(),
                  Expanded(
                    child: Text(
                      'Language / Bahasa',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: MosqColors.pine,
                      ),
                    ),
                  ),
                  SizedBox(width: 44),
                ],
              ),
              const SizedBox(height: 28),
              const Text(
                'Choose a language',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  color: MosqColors.pine,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pilih bahasa',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: MosqColors.muted,
                ),
              ),
              const SizedBox(height: 24),
              for (final lang in AppLanguage.values) ...[
                _LanguageOptionCard(
                  language: lang,
                  selected: selected == lang,
                  onTap: () => setState(() => _selected = lang),
                ),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: SizedBox(
                  height: 156,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/MasjidTerapung1.jpg',
                        fit: BoxFit.cover,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x55031D1B), Color(0xCC031D1B)],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Mosqscape',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              selected == AppLanguage.ms
                                  ? 'Cari masjid berdekatan'
                                  : 'Find a nearby mosque',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              MosqPillButton(
                label: 'Save / Simpan',
                onPressed: () async {
                  await l.setLanguage(selected);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageOptionCard extends StatelessWidget {
  const _LanguageOptionCard({
    required this.language,
    required this.selected,
    required this.onTap,
  });

  final AppLanguage language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? MosqColors.mint.withValues(alpha: 0.45) : MosqColors.surface,
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? MosqColors.emerald : MosqColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    language.label,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: MosqColors.pine,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    language.subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: MosqColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? MosqColors.emerald : MosqColors.border,
              size: 26,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Figma Sec 18 (`Location permission`) & Sec 20 (`Manual location`).
class LocationPermissionScreen extends StatelessWidget {
  const LocationPermissionScreen({super.key, this.onManualLocation});
  final ValueChanged<String>? onManualLocation;

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    return MosqStatusScaffold(
      headerTitle: l.tr('Location', 'Lokasi'),
      icon: Icons.location_on_outlined,
      title: l.tr('Allow location access', 'Benarkan akses lokasi'),
      message: l.tr(
        'We use your location to show nearby mosques and distances across Malaysia. You can also choose a town manually.',
        'Kami menggunakan lokasi anda untuk menunjukkan masjid berdekatan dan jarak di seluruh Malaysia. Anda juga boleh memilih bandar secara manual.',
      ),
      primaryLabel: l.tr('Open device settings', 'Buka tetapan peranti'),
      onPrimary: () => openAppSettings(),
      secondaryLabel: l.tr('Choose a town or state', 'Pilih bandar atau negeri'),
      onSecondary: () async {
        final region = await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const LocationPickerScreen()),
        );
        if (region != null && onManualLocation != null) {
          onManualLocation!(region.name);
        }
      },
    );
  }
}

/// Figma Sec 18 (`Microphone permission`) & Sec 20 (`Voice search off`).
class MicrophonePermissionScreen extends StatelessWidget {
  const MicrophonePermissionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    return MosqStatusScaffold(
      headerTitle: l.tr('Voice search', 'Carian suara'),
      icon: Icons.mic_off_outlined,
      title: l.tr('Voice search is off', 'Carian suara dimatikan'),
      message: l.tr(
        'You can still type a question and get the same recommendations. Enable the microphone to speak instead.',
        'Anda masih boleh menaip soalan dan mendapatkan cadangan yang sama. Aktifkan mikrofon untuk bercakap.',
      ),
      primaryLabel: l.tr('Review microphone access', 'Semak akses mikrofon'),
      onPrimary: () => openAppSettings(),
      secondaryLabel: l.tr('Type a search', 'Taip carian'),
      onSecondary: () => Navigator.pop(context),
    );
  }
}
