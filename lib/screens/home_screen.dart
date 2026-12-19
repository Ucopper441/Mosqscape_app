import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../controllers/app_locale.dart';
import '../controllers/discovery_guide.dart';
import '../controllers/ui_preference_controller.dart';
import '../data/malaysia_regions.dart';
import '../models/destination_model.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';
import '../models/traveller_profile.dart';
import '../services/navigation_service.dart';
import '../theme/mosqscape_theme.dart';
import '../widgets/destination_cover.dart';
import '../widgets/discovery_sheet.dart';
import '../widgets/home_results.dart';
import 'ask_mosqscape_screen.dart';
import 'location_picker_screen.dart';
import 'mosque_detail_screen.dart';
import 'place_detail_screen.dart';
import 'profile_screen.dart';

/// Matches Figma:
/// - `Home / Compare modes` (`Immersive`, `Standard`, `Easy`)
/// - `01 / Across Malaysia` & `02 / What changes`
/// - `Sec 05–07` (`AI recommendations` map + numbered pins + preview sheet)
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.profile});
  final TravellerProfile profile;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late TravellerProfile _profile = widget.profile;

  Future<void> _editProfile() async {
    final result = await Navigator.push<TravellerProfile>(
      context,
      MaterialPageRoute(builder: (_) => ProfileScreen(initial: _profile)),
    );
    if (mounted && result != null) setState(() => _profile = result);
  }

  Future<void> _pickLocation() async {
    final picked = await Navigator.push<MalaysiaRegion>(
      context,
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(selected: _profile.location),
      ),
    );
    if (picked == null || !mounted) return;
    final next = _profile.copyWith(location: picked.name);
    setState(() => _profile = next);
    await next.save();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final child = _AdaptiveHomeShell(
      profile: _profile,
      onProfile: _editProfile,
      onPickLocation: _pickLocation,
    );
    return MediaQuery(
      data: media.copyWith(
        textScaler: _profile.effective == DisplayMode.comfort
            ? media.textScaler.clamp(minScaleFactor: 1.12)
            : media.textScaler,
      ),
      child: child,
    );
  }
}

class _AdaptiveHomeShell extends StatefulWidget {
  const _AdaptiveHomeShell({
    required this.profile,
    required this.onProfile,
    required this.onPickLocation,
  });

  final TravellerProfile profile;
  final VoidCallback onProfile;
  final VoidCallback onPickLocation;

  @override
  State<_AdaptiveHomeShell> createState() => _AdaptiveHomeShellState();
}

class _AdaptiveHomeShellState extends State<_AdaptiveHomeShell> {
  final p = UiPreferenceController();
  final _query = TextEditingController();
  final _map = MapController();
  final _guide = DiscoveryGuide();

  /// Toggle between Figma Adaptive Home Hero (false) and Interactive Map View (true).
  bool _showMap = false;
  bool _showResults = false;
  String _term = '';
  DestinationModel? _preview;
  MosqueModel? _previewOrigin;

  DisplayMode get _mode => widget.profile.effective;
  bool get _isEasy => _mode == DisplayMode.comfort;
  bool get _isImmersive => _mode == DisplayMode.explore;
  MalaysiaRegion get _region => regionByName(widget.profile.location);

  @override
  void initState() {
    super.initState();
    p.onRequestOpenDestination = (item) {
      if (!mounted) return;
      if (item is MosqueModel) _openMosque(item);
      if (item is PlaceModel) _openPlace(item);
    };
    _load();
  }

  @override
  void didUpdateWidget(_AdaptiveHomeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.location != widget.profile.location && _showMap) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _centerOnRegion();
      });
    }
  }

  @override
  void dispose() {
    _map.dispose();
    _query.dispose();
    p.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await p.loadCatalogue();
    if (mounted && _showMap) _centerOnRegion();
  }

  List<MosqueModel> _allMosques() {
    final seen = <String>{};
    final out = <MosqueModel>[];
    for (final m in [...p.visibleMosques, ...featuredMalaysiaMosques]) {
      if (seen.add(m.id.toString())) out.add(m);
    }
    return widget.profile.ranked(out);
  }

  List<PlaceModel> _allPlaces() {
    final seen = <String>{};
    final out = <PlaceModel>[];
    for (final pl in [...p.visibleAttractions, ...featuredMalaysiaPlaces]) {
      if (seen.add(pl.id.toString())) out.add(pl);
    }
    return widget.profile.ranked(out);
  }

  List<T> _filter<T extends DestinationModel>(List<T> items) {
    final q = _term.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items.where((d) {
      final haystack = [
        d.name,
        d.city,
        d.state,
        d.description,
        if (d is PlaceModel) d.category,
        d is MosqueModel ? 'mosque masjid' : 'attraction',
      ].whereType<String>().join(' ').toLowerCase();
      return haystack.contains(q);
    }).toList();
  }

  void _centerOnRegion() {
    final region = _region;
    final matching = _allMosques().where(
      (m) =>
          (m.state?.toLowerCase() == region.state.toLowerCase()) ||
          (m.city?.toLowerCase() == region.name.toLowerCase()),
    );
    for (final m in matching) {
      final pt = NavigationService.point(m);
      if (pt != null) {
        _map.move(pt, 12.5);
        return;
      }
    }
    _map.move(LatLng(region.latitude, region.longitude), 11.5);
  }

  void _openMap({String query = '', bool openResults = false}) {
    setState(() {
      _showMap = true;
      _showResults = openResults;
      _term = query;
      _query.text = query;
      _preview = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (query.trim().isNotEmpty) {
        final first = [
          ..._filter(_allMosques()),
          ..._filter(_allPlaces()),
        ].firstOrNull;
        final pt = first == null ? null : NavigationService.point(first);
        if (pt != null) {
          _map.move(pt, 13.5);
          return;
        }
      }
      _centerOnRegion();
    });
  }

  Future<void> _openMosque(MosqueModel mosque) async {
    _guide.select(mosque);
    final openAsk = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (ctx) => MosqueDetailScreen(
          mosque: mosque,
          onDiscover: () => Navigator.pop(ctx, true),
        ),
      ),
    );
    if (mounted && openAsk == true) _openAsk(mosque: mosque);
  }

  void _openPlace(PlaceModel place, {MosqueModel? fromMosque}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlaceDetailScreen(place: place, fromMosque: fromMosque),
      ),
    );
  }

  void _openAsk({MosqueModel? mosque, bool voice = false}) {
    final target = mosque ?? _guide.mosque ?? _allMosques().firstOrNull;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AskMosqscapeScreen(
          mosque: target,
          mosques: _allMosques(),
          attractions: _allPlaces(),
          profile: widget.profile,
          startWithVoice: voice,
          locate: () async {
            await p.sendTextPrompt('near me');
            return _allMosques();
          },
          onOpenDestination: (d, origin) {
            if (d is MosqueModel) _openMosque(d);
            if (d is PlaceModel) _openPlace(d, fromMosque: origin);
          },
          onShowOnMap: (d, origin) {
            setState(() {
              _showMap = true;
              _showResults = false;
              _preview = d;
              _previewOrigin = origin;
            });
            final pt = NavigationService.point(d);
            if (pt != null) _map.move(pt, 14);
          },
        ),
      ),
    );
  }

  Future<void> _openDiscoverySheet({bool voice = false}) async {
    final result = await showModalBottomSheet<(DestinationModel, MosqueModel?, bool)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: MosqColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => DiscoverySheet(
        guide: _guide,
        mosques: _allMosques(),
        attractions: _allPlaces(),
        profile: widget.profile,
        voice: voice,
        draft: _query.text,
        bundled: p.usingBundledCatalogue,
        locate: () async {
          await p.sendTextPrompt('near me');
          return _allMosques();
        },
        onOpen: (d, origin) => Navigator.pop(ctx, (d, origin, false)),
        onMap: (d, origin) => Navigator.pop(ctx, (d, origin, true)),
      ),
    );
    if (!mounted || result == null) return;
    final (d, origin, onMap) = result;
    if (!onMap) {
      if (d is MosqueModel) _openMosque(d);
      if (d is PlaceModel) _openPlace(d, fromMosque: origin);
      return;
    }
    setState(() {
      _showMap = true;
      _showResults = false;
      _preview = d;
      _previewOrigin = origin;
    });
    final pt = NavigationService.point(d);
    if (pt != null) _map.move(pt, 14.5);
  }

  @override
  Widget build(BuildContext context) {
    if (!_showMap) return _buildAdaptiveHero(context);
    return _buildMapExplore(context);
  }

  // ---------------------------------------------------------------------------
  // FIGMA ADAPTIVE HOME HERO (Immersive / Standard / Easy)
  // ---------------------------------------------------------------------------
  Widget _buildAdaptiveHero(BuildContext context) {
    final l = LocaleScope.of(context);
    final region = _region;
    final initial = widget.profile.displayName.characters.first.toUpperCase();

    return Scaffold(
      backgroundColor: MosqColors.pine,
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: Image.asset(
              region.heroAsset,
              key: ValueKey(region.heroAsset),
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: _isEasy
                    ? const [
                        Color(0xD9031C1B),
                        Color(0x3D031C1B),
                        Color(0x14031C1B),
                        Color(0xF5031C1B),
                        Color(0xFF031C1B),
                      ]
                    : const [
                        Color(0xDB031C1B),
                        Color(0x40031C1B),
                        Color(0x03031C1B),
                        Color(0x0F031C1B),
                        Color(0xC7031C1B),
                        Color(0xF7031C1B),
                        Color(0xFF031C1B),
                      ],
                stops: _isEasy
                    ? const [0.0, 0.22, 0.42, 0.62, 1.0]
                    : const [0.0, 0.19, 0.35, 0.45, 0.63, 0.85, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
              child: Column(
                crossAxisAlignment: _isImmersive
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: MosqscapeBrandMark(light: true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (_isEasy)
                        Tooltip(
                          message: l.tr('My profile', 'Profil saya'),
                          child: Material(
                            color: MosqColors.pine.withValues(alpha: 0.72),
                            shape: StadiumBorder(
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.45),
                              ),
                            ),
                            child: InkWell(
                              customBorder: const StadiumBorder(),
                              onTap: widget.onProfile,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 11,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.person_outline_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      l.tr('Profile', 'Profil'),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        Tooltip(
                          message: l.tr('My profile', 'Profil saya'),
                          child: Material(
                            color: MosqColors.pine.withValues(alpha: 0.6),
                            shape: CircleBorder(
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.45),
                              ),
                            ),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: widget.onProfile,
                              child: SizedBox(
                                width: 46,
                                height: 46,
                                child: Center(
                                  child: widget.profile.name.isNotEmpty
                                      ? Text(
                                          initial,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.person_outline_rounded,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Material(
                      color: MosqColors.pine.withValues(alpha: 0.84),
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.44),
                        ),
                      ),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: widget.onPickLocation,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: _isEasy ? 12 : 10,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                color: MosqColors.mint,
                                size: _isEasy ? 22 : 19,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                region.name,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: _isEasy ? 18 : 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (_isEasy)
                    _buildEasyControls(context, l)
                  else if (_isImmersive)
                    _buildImmersiveControls(context, l, region)
                  else
                    _buildStandardControls(context, l, region),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImmersiveControls(
    BuildContext context,
    AppLocaleController l,
    MalaysiaRegion region,
  ) => Column(
    children: [
      Text(
        region.headlineTop,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 44,
          height: 1.04,
          fontWeight: FontWeight.w600,
          letterSpacing: -1.6,
          color: Colors.white,
        ),
      ),
      Text(
        region.headlineAccent,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 44,
          height: 1.06,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.6,
          color: MosqColors.mint,
        ),
      ),
      const SizedBox(height: 36),
      _HeroSearchPill(
        hint: region.searchHint,
        height: 64,
        onTapSearch: () => _openMap(openResults: true),
        onTapVoice: () => _openAsk(voice: true),
      ),
      const SizedBox(height: 14),
      TextButton.icon(
        onPressed: () => _openMap(),
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 48),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        icon: const Icon(Icons.map_outlined, size: 21),
        label: Text(l.tr('Explore map', 'Teroka peta')),
      ),
    ],
  );

  Widget _buildStandardControls(
    BuildContext context,
    AppLocaleController l,
    MalaysiaRegion region,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        region.headlineTop,
        style: const TextStyle(
          fontSize: 41,
          height: 1.06,
          fontWeight: FontWeight.w600,
          letterSpacing: -1.5,
          color: Colors.white,
        ),
      ),
      Text(
        region.headlineAccent,
        style: const TextStyle(
          fontSize: 41,
          height: 1.08,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.5,
          color: MosqColors.mint,
        ),
      ),
      const SizedBox(height: 12),
      Text(
        region.subtitle,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
      ),
      const SizedBox(height: 28),
      _HeroSearchPill(
        hint: region.searchHint,
        height: 70,
        onTapSearch: () => _openMap(openResults: true),
        onTapVoice: () => _openAsk(voice: true),
      ),
      const SizedBox(height: 14),
      SizedBox(
        width: double.infinity,
        height: 60,
        child: OutlinedButton.icon(
          onPressed: () => _openMap(),
          style: OutlinedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          icon: const Icon(Icons.map_outlined, size: 23),
          label: Text(l.tr('Explore map', 'Teroka peta')),
        ),
      ),
    ],
  );

  Widget _buildEasyControls(BuildContext context, AppLocaleController l) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.tr('Where would you\nlike to go?', 'Ke mana anda\ningin pergi?'),
            style: const TextStyle(
              fontSize: 34,
              height: 1.15,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.0,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 26),
          MosqPillButton(
            label: l.tr('Speak to search', 'Bercakap untuk cari'),
            mint: true,
            height: 68,
            leadingIcon: Icons.mic_none_rounded,
            icon: null,
            onPressed: () => _openAsk(voice: true),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 68,
            child: ElevatedButton.icon(
              onPressed: () => _openMap(openResults: true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: MosqColors.pine,
                shape: const StadiumBorder(),
                elevation: 0,
                textStyle: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              icon: const Icon(Icons.keyboard_outlined, size: 25),
              label: Text(l.tr('Type to search', 'Taip untuk cari')),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 62,
            child: OutlinedButton.icon(
              onPressed: () => _openMap(),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              icon: const Icon(Icons.map_outlined, size: 24),
              label: Text(l.tr('Open map', 'Buka peta')),
            ),
          ),
        ],
      );

  // ---------------------------------------------------------------------------
  // FIGMA SEC 05–07 • MAP EXPLORE + NUMBERED PINS + PREVIEW SHEET
  // ---------------------------------------------------------------------------
  Widget _buildMapExplore(BuildContext context) {
    final l = LocaleScope.of(context);
    final mosques = _filter(_allMosques());
    final places = _filter(_allPlaces());
    final featuredMosque = _preview is MosqueModel
        ? _preview as MosqueModel
        : mosques.firstOrNull;
    final nearbyPlaces = places.take(3).toList();

    return Scaffold(
      backgroundColor: MosqColors.mintSoft,
      body: Stack(
        fit: StackFit.expand,
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: LatLng(_region.latitude, _region.longitude),
              initialZoom: 11.5,
              minZoom: 4,
              maxZoom: 18,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              onTap: (_, _) {
                if (_preview != null) setState(() => _preview = null);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.mosqscape_app',
              ),
              MarkerLayer(
                markers: [
                  for (var i = 0; i < places.length; i++)
                    if (NavigationService.point(places[i]) case final pt?)
                      Marker(
                        point: pt,
                        width: 44,
                        height: 44,
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _preview = places[i];
                            _previewOrigin = featuredMosque;
                            _showResults = false;
                          }),
                          child: Container(
                            decoration: BoxDecoration(
                              color: MosqColors.surface,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _preview?.id == places[i].id
                                    ? MosqColors.pine
                                    : MosqColors.emerald,
                                width: _preview?.id == places[i].id ? 3 : 2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 8,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                color: MosqColors.pine,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ),
                  for (final m in mosques)
                    if (NavigationService.point(m) case final pt?)
                      Marker(
                        point: pt,
                        width: _isEasy ? 58 : 48,
                        height: _isEasy ? 58 : 48,
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _preview = m;
                            _previewOrigin = null;
                            _showResults = false;
                          }),
                          child: Container(
                            decoration: BoxDecoration(
                              color: MosqColors.emerald,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 3,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 10,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.mosque_outlined,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                ],
              ),
            ],
          ),
          // Top floating search & back pill
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 580),
                  child: Material(
                    elevation: 6,
                    shadowColor: Colors.black26,
                    borderRadius: BorderRadius.circular(32),
                    color: MosqColors.surface,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: l.tr('Back', 'Kembali'),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: MosqColors.pine,
                            ),
                            onPressed: () => setState(() {
                              _showMap = false;
                              _showResults = false;
                              _preview = null;
                            }),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _query,
                              onChanged: (v) => setState(() => _term = v),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                fillColor: Colors.transparent,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                hintText: l.tr(
                                  'Mosques & sights in ${_region.name}',
                                  'Masjid & tarikan di ${_region.name}',
                                ),
                              ),
                            ),
                          ),
                          if (_term.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _query.clear();
                                setState(() => _term = '');
                              },
                            ),
                          Material(
                            color: MosqColors.emerald,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => _openDiscoverySheet(voice: true),
                              child: const SizedBox(
                                width: 42,
                                height: 42,
                                child: Icon(
                                  Icons.mic_none_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Bottom sheet: Preview Card / Results / Recommendations
          Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: _preview != null
                  ? _MapPreviewCard(
                      destination: _preview!,
                      onClose: () => setState(() => _preview = null),
                      onDetails: () {
                        final item = _preview!;
                        final origin = _previewOrigin;
                        if (item is MosqueModel) _openMosque(item);
                        if (item is PlaceModel) {
                          _openPlace(item, fromMosque: origin);
                        }
                      },
                    )
                  : _showResults
                  ? _buildFullResultsSheet(context, l, mosques, places)
                  : _buildRecommendationsSheet(
                      context,
                      l,
                      featuredMosque,
                      nearbyPlaces,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationsSheet(
    BuildContext context,
    AppLocaleController l,
    MosqueModel? mosque,
    List<PlaceModel> nearbyPlaces,
  ) => Container(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
    decoration: const BoxDecoration(
      color: MosqColors.canvas,
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      boxShadow: [
        BoxShadow(
          color: Colors.black26,
          blurRadius: 20,
          offset: Offset(0, -4),
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: MosqColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.mosque_outlined,
                color: MosqColors.pine,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.tr('Nearby mosque', 'Masjid berdekatan'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: MosqColors.pine,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _showResults = true),
                style: TextButton.styleFrom(
                  foregroundColor: MosqColors.emerald,
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
                child: Text(l.tr('View all', 'Lihat semua')),
              ),
            ],
          ),
          if (mosque != null) ...[
            const SizedBox(height: 8),
            Material(
              color: MosqColors.emerald,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _openMosque(mosque),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.mosque_outlined,
                        color: MosqColors.mint,
                        size: 26,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mosque.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              l.tr(
                                'Prayer stop in ${mosque.city ?? _region.name}',
                                'Hentian solat di ${mosque.city ?? _region.name}',
                              ),
                              style: const TextStyle(
                                color: MosqColors.mint,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (nearbyPlaces.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              l.tr('Nearby attractions', 'Tarikan berdekatan'),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: MosqColors.pine,
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < nearbyPlaces.length; i++) ...[
              Material(
                color: MosqColors.surface,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _openPlace(
                    nearbyPlaces[i],
                    fromMosque: mosque,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: MosqColors.border),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 52,
                            height: 52,
                            child: DestinationCover(
                              nearbyPlaces[i],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${i + 1}. ${nearbyPlaces[i].name}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: MosqColors.pine,
                                ),
                              ),
                              Text(
                                nearbyPlaces[i].category ??
                                    nearbyPlaces[i].city ??
                                    'Malaysia',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: MosqColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: MosqColors.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (i < nearbyPlaces.length - 1) const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    ),
  );

  Widget _buildFullResultsSheet(
    BuildContext context,
    AppLocaleController l,
    List<MosqueModel> mosques,
    List<PlaceModel> places,
  ) => SizedBox(
    height: MediaQuery.sizeOf(context).height * 0.62,
    child: Material(
      color: MosqColors.canvas,
      elevation: 16,
      shadowColor: Colors.black38,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 12, 6),
              child: Row(
                children: [
                  Text(
                    l.tr('All results', 'Semua hasil'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: MosqColors.pine,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => setState(() => _showResults = false),
                    child: Text(l.tr('Compact', 'Padat')),
                  ),
                ],
              ),
            ),
            Expanded(
              child: HomeResults(
                mosques: mosques,
                places: places,
                mosqueTitle: l.tr('Mosques', 'Masjid'),
                placeTitle: l.tr('Attractions', 'Tarikan'),
                open: (d) {
                  if (d is MosqueModel) _openMosque(d);
                  if (d is PlaceModel) _openPlace(d);
                },
                close: () => setState(() => _showResults = false),
                matches: (_) => true,
                loading: p.isCatalogueLoading,
                error: p.errorMessage,
                reset: p.resetPreferences,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _HeroSearchPill extends StatelessWidget {
  const _HeroSearchPill({
    required this.hint,
    required this.height,
    required this.onTapSearch,
    required this.onTapVoice,
  });

  final String hint;
  final double height;
  final VoidCallback onTapSearch;
  final VoidCallback onTapVoice;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(height / 2),
    child: InkWell(
      borderRadius: BorderRadius.circular(height / 2),
      onTap: onTapSearch,
      child: Container(
        height: height,
        padding: const EdgeInsets.fromLTRB(20, 8, 10, 8),
        child: Row(
          children: [
            const Icon(
              Icons.search_rounded,
              color: MosqColors.emerald,
              size: 26,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: MosqColors.muted,
                ),
              ),
            ),
            Material(
              color: MosqColors.emerald,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTapVoice,
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(
                    Icons.mic_none_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Matches Figma Sec 05–07 in-map preview card (`Mosque preview`, `Hill preview`, `Farm preview`).
class _MapPreviewCard extends StatelessWidget {
  const _MapPreviewCard({
    required this.destination,
    required this.onClose,
    required this.onDetails,
  });

  final DestinationModel destination;
  final VoidCallback onClose;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    final isMosque = destination is MosqueModel;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
      decoration: const BoxDecoration(
        color: MosqColors.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: MosqColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 120,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DestinationCover(destination),
                    if (isMosque)
                      Center(
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            color: MosqColors.emerald,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.mosque_outlined,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    destination.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: MosqColors.pine,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Material(
                  color: MosqColors.mintSoft,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onClose,
                    child: const SizedBox(
                      width: 36,
                      height: 36,
                      child: Icon(
                        Icons.close_rounded,
                        color: MosqColors.pine,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              destination.description ??
                  [destination.city, destination.state]
                      .whereType<String>()
                      .join(', '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                height: 1.45,
                color: MosqColors.muted,
              ),
            ),
            const SizedBox(height: 18),
            MosqPillButton(
              label: l.tr('View details', 'Lihat butiran'),
              onPressed: onDetails,
            ),
          ],
        ),
      ),
    );
  }
}
