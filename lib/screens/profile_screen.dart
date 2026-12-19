import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../controllers/app_locale.dart';
import '../data/malaysia_regions.dart';
import '../models/traveller_profile.dart';
import '../theme/mosqscape_theme.dart';
import 'location_picker_screen.dart';
import 'saved_places_screen.dart';
import 'settings_screen.dart';

const _interestPhotos = <Interest, String>{
  Interest.history: 'assets/MasjidTerapung1.jpg',
  Interest.outdoors: 'assets/Explore2.jpg',
  Interest.architecture: 'assets/Explore1.jpg',
  Interest.culture: 'assets/Explore3.jpg',
  Interest.coast: 'assets/Masjid_Kristal_1.jpg',
  Interest.food: 'assets/Explore4.jpg',
};

/// Matches Figma Sec 01–02 (4-step onboarding + `Your picks`)
/// AND Sec 08 (`Profile`, `Travel interests`, `Display mode`).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.initial,
    this.prefillName = '',
    this.prefillEmail = '',
    this.isGuest = true,
  });

  final TravellerProfile? initial;
  final String prefillName;
  final String prefillEmail;
  final bool isGuest;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool get _editing => widget.initial != null;

  late final _name = TextEditingController(
    text: widget.initial?.name ?? widget.prefillName,
  );
  late AgeGroup _age = widget.initial?.age ?? AgeGroup.unspecified;
  late DisplayMode _mode = widget.initial?.mode ?? DisplayMode.automatic;
  late final Set<Interest> _interests = {...?widget.initial?.interests};
  late String _location = widget.initial?.location ?? 'Kuala Terengganu';
  late final String _email = widget.initial?.email ?? widget.prefillEmail;
  late final bool _isGuest = widget.initial?.isGuest ?? widget.isGuest;

  /// Onboarding steps: 0=Age, 1=Interests, 2=Display mode, 3=Location, 4=Your picks
  int _step = 0;
  bool _saving = false;
  bool _locating = false;

  DisplayMode get _effective =>
      _mode == DisplayMode.automatic ? _age.suggested : _mode;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  TravellerProfile _buildProfile() => TravellerProfile(
    name: _name.text.trim(),
    age: _age,
    mode: _mode,
    interests: Set.unmodifiable(_interests),
    location: _location,
    email: _email,
    isGuest: _isGuest,
  );

  Future<void> _saveAndPop({TravellerProfile? override}) async {
    if (_saving) return;
    setState(() => _saving = true);
    final profile = override ?? _buildProfile();
    final ok = await profile.save();
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Storage unavailable. Changes apply to this session only.',
          ),
        ),
      );
    }
    Navigator.pop(context, profile);
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    try {
      final service = await Geolocator.isLocationServiceEnabled();
      if (!service) throw Exception('Location disabled');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Permission denied');
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 6),
        ),
      );
      MalaysiaRegion closest = malaysiaRegions.first;
      double best = double.infinity;
      for (final r in malaysiaRegions) {
        final d = Geolocator.distanceBetween(
          pos.latitude,
          pos.longitude,
          r.latitude,
          r.longitude,
        );
        if (d < best) {
          best = d;
          closest = r;
        }
      }
      if (mounted) {
        setState(() {
          _location = closest.name;
          _step = 4;
        });
      }
    } catch (_) {
      if (!mounted) return;
      final picked = await Navigator.push<MalaysiaRegion>(
        context,
        MaterialPageRoute(
          builder: (_) => LocationPickerScreen(selected: _location),
        ),
      );
      if (picked != null && mounted) {
        setState(() {
          _location = picked.name;
          _step = 4;
        });
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_editing) return _buildProfileHub(context);
    return switch (_step) {
      0 => _buildAgeStep(context),
      1 => _buildInterestsStep(context),
      2 => _buildModeStep(context),
      3 => _buildLocationStep(context),
      _ => _buildReadyStep(context),
    };
  }

  // ---------------------------------------------------------------------------
  // SEC 08 • PROFILE HUB (when editing an existing profile)
  // ---------------------------------------------------------------------------
  Widget _buildProfileHub(BuildContext context) {
    final l = LocaleScope.of(context);
    final profile = _buildProfile();
    final region = regionByName(_location);
    final initial = profile.displayName.characters.first.toUpperCase();

    return Scaffold(
      backgroundColor: MosqColors.canvas,
      body: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(
              height: 230,
              child: Stack(
                clipBehavior: Clip.none,
                fit: StackFit.expand,
                children: [
                  Image.asset(region.heroAsset, fit: BoxFit.cover),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x99031D1B), Color(0x33031D1B)],
                      ),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 10,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MosqBackButton(
                            dark: true,
                            onPressed: () => _saveAndPop(),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                l.tr('My profile', 'Profil saya'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          Tooltip(
                            message: l.tr('Settings', 'Tetapan'),
                            child: Material(
                              color: MosqColors.pine.withValues(alpha: 0.72),
                              shape: CircleBorder(
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.45),
                                ),
                              ),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => SettingsScreen(
                                      profile: profile,
                                      onEditDisplayMode: () {
                                        Navigator.pop(context);
                                        _openModeEditor(context);
                                      },
                                      onLocationPicked: (city) {
                                        setState(() => _location = city);
                                        _buildProfile().save();
                                      },
                                    ),
                                  ),
                                ),
                                child: const SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Icon(
                                    Icons.settings_outlined,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -44,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          color: MosqColors.emerald,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: MosqColors.canvas,
                            width: 5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          initial,
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 54),
            Text(
              profile.displayName,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                color: MosqColors.pine,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${region.name}, ${region.state}',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: MosqColors.muted,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SavedPlacesLink(),
                  const SizedBox(height: 28),
                  Text(
                    l.tr('Preferences', 'Pilihan'),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: MosqColors.pine,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _PrefRow(
                    icon: Icons.favorite_border_rounded,
                    title: l.tr('Travel interests', 'Minat pelancongan'),
                    subtitle: _interests.isEmpty
                        ? l.tr('All sights', 'Semua tarikan')
                        : _interests.map((i) => i.label).join(' · '),
                    onTap: () => _openInterestsEditor(context),
                  ),
                  const SizedBox(height: 12),
                  _PrefRow(
                    icon: Icons.devices_outlined,
                    title: l.tr('Display mode', 'Mod paparan'),
                    subtitle: _effective.label,
                    onTap: () => _openModeEditor(context),
                  ),
                  const SizedBox(height: 12),
                  _PrefRow(
                    icon: Icons.location_on_outlined,
                    title: l.tr('Home location', 'Lokasi utama'),
                    subtitle: _location,
                    onTap: () async {
                      final picked = await Navigator.push<MalaysiaRegion>(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              LocationPickerScreen(selected: _location),
                        ),
                      );
                      if (picked != null && mounted) {
                        setState(() => _location = picked.name);
                        await _buildProfile().save();
                      }
                    },
                  ),
                  const SizedBox(height: 24),
                  MosqPillButton(
                    label: l.tr('Save changes', 'Simpan perubahan'),
                    onPressed: _saving ? null : () => _saveAndPop(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openInterestsEditor(BuildContext context) async {
    final next = await Navigator.push<Set<Interest>>(
      context,
      MaterialPageRoute(
        builder: (_) => _InterestsEditorScreen(initial: _interests),
      ),
    );
    if (next != null && mounted) {
      setState(() {
        _interests
          ..clear()
          ..addAll(next);
      });
      await _buildProfile().save();
    }
  }

  Future<void> _openModeEditor(BuildContext context) async {
    final next = await Navigator.push<DisplayMode>(
      context,
      MaterialPageRoute(
        builder: (_) => _DisplayModeEditorScreen(
          initial: _mode,
          suggested: _age.suggested,
        ),
      ),
    );
    if (next != null && mounted) {
      setState(() => _mode = next);
      await _buildProfile().save();
    }
  }

  // ---------------------------------------------------------------------------
  // SEC 01 • STEP 1 / 4 — AGE GROUP
  // ---------------------------------------------------------------------------
  Widget _buildAgeStep(BuildContext context) {
    final l = LocaleScope.of(context);
    final options = [
      AgeGroup.youth,
      AgeGroup.youngAdult,
      AgeGroup.adult,
      AgeGroup.senior,
    ];
    return Scaffold(
      backgroundColor: MosqColors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MosqStepProgress(step: 1, total: 4),
              const SizedBox(height: 28),
              Text(
                l.tr('Your age group', 'Kumpulan umur anda'),
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.9,
                  color: MosqColors.pine,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l.tr(
                  'We’ll suggest a layout. You can choose any mode or skip this question.',
                  'Kami akan mencadangkan susun atur. Anda boleh memilih mana-mana mod atau langkau.',
                ),
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.45,
                  color: MosqColors.muted,
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: ListView.separated(
                  itemCount: options.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final age = options[i];
                    final selected = _age == age;
                    return Material(
                      color: selected
                          ? MosqColors.mint.withValues(alpha: 0.45)
                          : MosqColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => setState(() => _age = age),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 19,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: selected
                                  ? MosqColors.emerald
                                  : MosqColors.border,
                              width: selected ? 1.6 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  age.label,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: MosqColors.pine,
                                  ),
                                ),
                              ),
                              Icon(
                                selected
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: selected
                                    ? MosqColors.emerald
                                    : MosqColors.border,
                                size: 26,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Center(
                child: TextButton(
                  onPressed: () => setState(() => _step = 1),
                  style: TextButton.styleFrom(
                    foregroundColor: MosqColors.emerald,
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(l.tr('Skip this question', 'Langkau soalan ini')),
                ),
              ),
              const SizedBox(height: 8),
              MosqPillButton(
                label: l.tr('Continue', 'Teruskan'),
                onPressed: () => setState(() => _step = 1),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SEC 01 • STEP 2 / 4 — INTERESTS (PHOTO CARDS)
  // ---------------------------------------------------------------------------
  Widget _buildInterestsStep(BuildContext context) {
    final l = LocaleScope.of(context);
    return Scaffold(
      backgroundColor: MosqColors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MosqStepProgress(
                step: 2,
                total: 4,
                onBack: () => setState(() => _step = 0),
              ),
              const SizedBox(height: 28),
              Text(
                l.tr('What draws you in?', 'Apa yang menarik minat anda?'),
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.9,
                  color: MosqColors.pine,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l.tr(
                  'Pick the sights you’d like to see first.',
                  'Pilih tarikan yang ingin anda lihat dahulu.',
                ),
                style: const TextStyle(fontSize: 15, color: MosqColors.muted),
              ),
              const SizedBox(height: 22),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.92,
                  children: [
                    for (final interest in Interest.featured)
                      _InterestPhotoCard(
                        interest: interest,
                        selected: _interests.contains(interest),
                        onTap: () => setState(() {
                          if (!_interests.remove(interest)) {
                            _interests.add(interest);
                          }
                        }),
                      ),
                  ],
                ),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    _interests.isEmpty
                        ? l.tr('Mosques always appear first.', 'Masjid sentiasa dipaparkan dahulu.')
                        : '${_interests.length} ${_interests.length == 1 ? 'interest' : 'interests'} selected',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: MosqColors.muted,
                    ),
                  ),
                ),
              ),
              MosqPillButton(
                label: l.tr('Continue', 'Teruskan'),
                onPressed: () => setState(() => _step = 2),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SEC 02 • STEP 3 / 4 — DISPLAY MODE
  // ---------------------------------------------------------------------------
  Widget _buildModeStep(BuildContext context) {
    final l = LocaleScope.of(context);
    final suggested = _age.suggested;
    final current = _mode == DisplayMode.automatic ? suggested : _mode;

    return Scaffold(
      backgroundColor: MosqColors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MosqStepProgress(
                step: 3,
                total: 4,
                onBack: () => setState(() => _step = 1),
              ),
              const SizedBox(height: 28),
              Text(
                l.tr('Choose your layout', 'Pilih susun atur anda'),
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.9,
                  color: MosqColors.pine,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l.tr(
                  '${suggested.label} is our suggestion. You can switch modes anytime in Profile.',
                  '${suggested.label} adalah cadangan kami. Anda boleh tukar mod bila-bila masa di Profil.',
                ),
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.45,
                  color: MosqColors.muted,
                ),
              ),
              const SizedBox(height: 22),
              Expanded(
                child: ListView(
                  children: [
                    for (final m in const [
                      DisplayMode.explore,
                      DisplayMode.standard,
                      DisplayMode.comfort,
                    ]) ...[
                      _DisplayModeCard(
                        mode: m,
                        selected: current == m,
                        onTap: () => setState(() => _mode = m),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
              MosqPillButton(
                label: l.tr('Continue', 'Teruskan'),
                onPressed: () => setState(() => _step = 3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SEC 02 • STEP 4 / 4 — LOCATION
  // ---------------------------------------------------------------------------
  Widget _buildLocationStep(BuildContext context) {
    final l = LocaleScope.of(context);
    return Scaffold(
      backgroundColor: MosqColors.canvas,
      body: Column(
        children: [
          SizedBox(
            height: 360,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                Image.asset('assets/Explore2.jpg', fit: BoxFit.cover),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x66031D1B), Color(0x00031D1B)],
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 12,
                    ),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: MosqBackButton(
                        dark: true,
                        onPressed: () => setState(() => _step = 2),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -28,
                  left: 22,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: MosqColors.mint,
                      shape: BoxShape.circle,
                      border: Border.all(color: MosqColors.canvas, width: 4),
                    ),
                    child: const Icon(
                      Icons.my_location_rounded,
                      color: MosqColors.pine,
                      size: 28,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 42, 22, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.tr('Where are you?', 'Di mana anda berada?'),
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.9,
                            color: MosqColors.pine,
                          ),
                        ),
                      ),
                      const Text(
                        '4 / 4',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: MosqColors.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l.tr(
                      'Use your location to find nearby places that match your interests, or choose a destination yourself.',
                      'Gunakan lokasi anda untuk mencari tempat berdekatan atau pilih destinasi sendiri.',
                    ),
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: MosqColors.muted,
                    ),
                  ),
                  const Spacer(),
                  MosqPillButton(
                    label: _locating
                        ? l.tr('Finding location…', 'Mencari lokasi…')
                        : l.tr('Use my location', 'Gunakan lokasi saya'),
                    onPressed: _locating ? null : _useCurrentLocation,
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton(
                      onPressed: () async {
                        final picked = await Navigator.push<MalaysiaRegion>(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                LocationPickerScreen(selected: _location),
                          ),
                        );
                        if (picked != null && mounted) {
                          setState(() {
                            _location = picked.name;
                            _step = 4;
                          });
                        }
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: MosqColors.emerald,
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: Text(l.tr('Choose a location', 'Pilih lokasi')),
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

  // ---------------------------------------------------------------------------
  // SEC 02 • YOUR PICKS SUMMARY
  // ---------------------------------------------------------------------------
  Widget _buildReadyStep(BuildContext context) {
    final l = LocaleScope.of(context);
    final region = regionByName(_location);
    final interestText = _interests.isEmpty
        ? l.tr('All sights', 'Semua tarikan')
        : _interests.map((i) => i.label).join(', ');

    return Scaffold(
      backgroundColor: MosqColors.pine,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(region.heroAsset, fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x8A031D1B),
                  Color(0x1A031D1B),
                  Color(0xD9031D1B),
                  Color(0xFF031D1B),
                ],
                stops: [0.0, 0.35, 0.65, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      MosqBackButton(
                        dark: true,
                        onPressed: () => setState(() => _step = 3),
                      ),
                      const Expanded(
                        child: Center(child: MosqscapeBrandMark(light: true)),
                      ),
                      const SizedBox(width: 44),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    l.tr(
                      'Your ${region.name} guide\nis ready.',
                      'Panduan ${region.name}\nanda sudah sedia.',
                    ),
                    style: const TextStyle(
                      fontSize: 34,
                      height: 1.12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.0,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _SummaryLine(
                    icon: Icons.location_on_outlined,
                    label: l.tr('Location', 'Lokasi'),
                    value: region.name,
                  ),
                  const Divider(color: Colors.white24, height: 22),
                  _SummaryLine(
                    icon: Icons.explore_outlined,
                    label: l.tr('Interest', 'Minat'),
                    value: interestText,
                  ),
                  const Divider(color: Colors.white24, height: 22),
                  _SummaryLine(
                    icon: Icons.tune_rounded,
                    label: l.tr('Layout', 'Susun atur'),
                    value: _effective.label,
                  ),
                  const SizedBox(height: 30),
                  MosqPillButton(
                    label: l.tr(
                      'Explore ${region.name}',
                      'Teroka ${region.name}',
                    ),
                    mint: true,
                    onPressed: _saving ? null : () => _saveAndPop(),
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

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: MosqColors.mint, size: 22),
      const SizedBox(width: 12),
      Text(
        label,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      const Spacer(),
      Flexible(
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}

class _InterestPhotoCard extends StatelessWidget {
  const _InterestPhotoCard({
    required this.interest,
    required this.selected,
    required this.onTap,
  });

  final Interest interest;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: selected ? MosqColors.emerald : Colors.transparent,
          width: 3,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              _interestPhotos[interest] ?? 'assets/Explore1.jpg',
              fit: BoxFit.cover,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x22031D1B), Color(0xCC031D1B)],
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: selected ? MosqColors.mint : Colors.black38,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  selected ? Icons.check_rounded : Icons.add_rounded,
                  size: 19,
                  color: selected ? MosqColors.pine : Colors.white,
                ),
              ),
            ),
            Positioned(
              left: 14,
              bottom: 12,
              right: 12,
              child: Text(
                interest.label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DisplayModeCard extends StatelessWidget {
  const _DisplayModeCard({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final DisplayMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final previewImage = switch (mode) {
      DisplayMode.explore => 'assets/Explore1.jpg',
      DisplayMode.standard => 'assets/Explore2.jpg',
      DisplayMode.comfort => 'assets/MasjidTerapung1.jpg',
      DisplayMode.automatic => 'assets/Masjid_Kristal_1.jpg',
    };
    return Material(
      color: selected ? MosqColors.mint.withValues(alpha: 0.35) : MosqColors.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? MosqColors.emerald : MosqColors.border,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 50,
                  height: 84,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(previewImage, fit: BoxFit.cover),
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          height: mode == DisplayMode.comfort ? 40 : 24,
                          padding: const EdgeInsets.all(4),
                          color: MosqColors.deepOverlay.withValues(alpha: 0.85),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                height: mode == DisplayMode.comfort ? 7 : 5,
                                decoration: BoxDecoration(
                                  color: mode == DisplayMode.comfort
                                      ? MosqColors.mint
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              if (mode != DisplayMode.explore) ...[
                                const SizedBox(height: 3),
                                Container(
                                  height: mode == DisplayMode.comfort ? 7 : 5,
                                  decoration: BoxDecoration(
                                    color: mode == DisplayMode.comfort
                                        ? Colors.white
                                        : Colors.white38,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mode.label,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: MosqColors.pine,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      mode.description,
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
}

class _PrefRow extends StatelessWidget {
  const _PrefRow({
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: MosqColors.pine,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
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

class _InterestsEditorScreen extends StatefulWidget {
  const _InterestsEditorScreen({required this.initial});
  final Set<Interest> initial;

  @override
  State<_InterestsEditorScreen> createState() => _InterestsEditorScreenState();
}

class _InterestsEditorScreenState extends State<_InterestsEditorScreen> {
  late final Set<Interest> _selected = {...widget.initial};

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    return Scaffold(
      backgroundColor: MosqColors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const MosqBackButton(),
                  Expanded(
                    child: Text(
                      l.tr('Travel interests', 'Minat pelancongan'),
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
              const SizedBox(height: 26),
              Text(
                l.tr('What interests you?', 'Apa yang menarik minat anda?'),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                  color: MosqColors.pine,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l.tr(
                  'Tap a photo to select or clear an interest.',
                  'Ketik gambar untuk pilih atau buang minat.',
                ),
                style: const TextStyle(fontSize: 15, color: MosqColors.muted),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.92,
                  children: [
                    for (final interest in Interest.featured)
                      _InterestPhotoCard(
                        interest: interest,
                        selected: _selected.contains(interest),
                        onTap: () => setState(() {
                          if (!_selected.remove(interest)) {
                            _selected.add(interest);
                          }
                        }),
                      ),
                  ],
                ),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    l.tr(
                      'Mosques always appear first.',
                      'Masjid sentiasa dipaparkan dahulu.',
                    ),
                    style: const TextStyle(
                      fontSize: 14,
                      color: MosqColors.muted,
                    ),
                  ),
                ),
              ),
              MosqPillButton(
                label: l.tr('Save interests', 'Simpan minat'),
                onPressed: () => Navigator.pop(context, _selected),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DisplayModeEditorScreen extends StatefulWidget {
  const _DisplayModeEditorScreen({
    required this.initial,
    required this.suggested,
  });

  final DisplayMode initial;
  final DisplayMode suggested;

  @override
  State<_DisplayModeEditorScreen> createState() =>
      _DisplayModeEditorScreenState();
}

class _DisplayModeEditorScreenState extends State<_DisplayModeEditorScreen> {
  late DisplayMode _selected = widget.initial == DisplayMode.automatic
      ? widget.suggested
      : widget.initial;

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    return Scaffold(
      backgroundColor: MosqColors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const MosqBackButton(),
                  Expanded(
                    child: Text(
                      l.tr('Display mode', 'Mod paparan'),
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
              const SizedBox(height: 26),
              Text(
                l.tr('Choose your layout', 'Pilih susun atur anda'),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                  color: MosqColors.pine,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l.tr(
                  'Switch anytime, regardless of age.',
                  'Tukar bila-bila masa, tanpa mengira umur.',
                ),
                style: const TextStyle(fontSize: 15, color: MosqColors.muted),
              ),
              const SizedBox(height: 22),
              Expanded(
                child: ListView(
                  children: [
                    for (final m in const [
                      DisplayMode.explore,
                      DisplayMode.standard,
                      DisplayMode.comfort,
                    ]) ...[
                      _DisplayModeCard(
                        mode: m,
                        selected: _selected == m,
                        onTap: () => setState(() => _selected = m),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
              MosqPillButton(
                label: l.tr('Save display mode', 'Simpan mod paparan'),
                onPressed: () => Navigator.pop(context, _selected),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
