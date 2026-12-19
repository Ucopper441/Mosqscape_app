import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../widgets/discovery_sheet.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/destination_model.dart';
import '../models/traveller_profile.dart';
import 'package:flutter/material.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';
import '../controllers/discovery_guide.dart';
import '../services/navigation_service.dart';
import '../controllers/ui_preference_controller.dart';
import '../widgets/home_results.dart';
import 'profile_screen.dart';
import 'mosque_detail_screen.dart';
import 'place_detail_screen.dart';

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

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final map = _MapHome(profile: _profile, onProfile: _editProfile);
    return MediaQuery(
      data: media.copyWith(
        textScaler: _profile.effective == DisplayMode.comfort
            ? media.textScaler.clamp(minScaleFactor: 1.18)
            : media.textScaler,
      ),
      child: map,
    );
  }
}

class _MapHome extends StatefulWidget {
  const _MapHome({required this.profile, required this.onProfile});
  final TravellerProfile profile;
  final VoidCallback onProfile;
  @override
  State<_MapHome> createState() => _MapHomeState();
}

class _MapHomeState extends State<_MapHome> {
  final p = UiPreferenceController();
  final _query = TextEditingController();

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
  void dispose() {
    _map.dispose();
    _query.dispose();
    p.dispose();
    super.dispose();
  }

  Future<void> _openMosque(MosqueModel mosque) async {
    _guide.select(mosque);
    final follow = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (ctx) => MosqueDetailScreen(
          mosque: mosque,
          onDiscover: () => Navigator.pop(ctx, true),
        ),
      ),
    );
    if (mounted && follow == true) _discover();
  }

  void _openPlace(PlaceModel place, {MosqueModel? fromMosque}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlaceDetailScreen(place: place, fromMosque: fromMosque),
      ),
    );
  }

  static const ink = Color(0xff094f45);
  final _map = MapController();
  final _guide = DiscoveryGuide();
  DestinationModel? _guidePin;
  MosqueModel? _guideOrigin;
  bool _list = false;
  String _term = '';
  Interest? _focus;
  bool get _comfort => widget.profile.effective == DisplayMode.comfort;

  @override
  void didUpdateWidget(_MapHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile != widget.profile) {
      _guidePin = null;
      _focus = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _center();
      });
    }
  }

  List<T> _results<T extends DestinationModel>(List<T> items) {
    final matches = items.where(_matches);
    if (p.hasActivePreferences) return matches.toList();
    return widget.profile.ranked(matches);
  }

  Future<void> _load() async {
    await p.loadCatalogue();
    if (mounted) _center();
  }

  bool _matches(DestinationModel d) =>
      (_focus == null || _focus!.matches(d)) &&
      [
        d.name,
        d.city,
        d.state,
        d.description,
        if (d is PlaceModel) d.category,
        d is MosqueModel ? 'mosque masjid' : 'attraction',
      ].whereType<String>().join(' ').toLowerCase().contains(_term);

  LatLng? _point(DestinationModel d) => NavigationService.point(d);

  void _center() {
    for (final d in [
      ..._results(p.visibleMosques),
      ..._results(p.visibleAttractions),
    ]) {
      final point = _point(d);
      if (point != null) {
        _map.move(point, 13);
        return;
      }
    }
  }

  Future<void> _nearby() async {
    FocusScope.of(context).unfocus();
    _query.clear();
    setState(() {
      _term = '';
      _guidePin = null;
      _focus = null;
      _list = false;
    });
    await p.sendTextPrompt('near me');
    if (!mounted) return;
    if (p.errorMessage != null) {
      _notice(p.errorMessage!);
      return;
    }
    _center();
  }

  void _notice(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _filter(String text) {
    setState(() {
      _term = text.trim().toLowerCase();
      _guidePin = null;
      _focus = null;
      _list = _term.isNotEmpty;
    });
    _center();
  }

  Future<List<MosqueModel>> _locate() async {
    if (!mounted) return [];
    await p.detectDeviceGps();
    if (!mounted || p.errorMessage != null) return [];
    return p.allMosques
        .map(p.withDistance)
        .whereType<MosqueModel>()
        .where((m) => m.distanceMeters != null)
        .toList()
      ..sort((a, b) => a.distanceMeters!.compareTo(b.distanceMeters!));
  }

  Future<void> _discover({bool voice = false}) async {
    FocusScope.of(context).unfocus();
    if (p.isCatalogueLoading) {
      _notice('Loading the catalogue. Try again in a moment.');
      return;
    }
    final result =
        await showModalBottomSheet<
          ({DestinationModel item, bool map, MosqueModel? origin})
        >(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: const Color(0xfff4f6f1),
          clipBehavior: Clip.antiAlias,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          builder: (ctx) => DiscoverySheet(
            guide: _guide,
            profile: widget.profile,
            draft: voice || _guide.mosque != null ? '' : _query.text,
            voice: voice,
            bundled: p.usingBundledCatalogue,
            mosques: p.allMosques,
            attractions: p.allAttractions,
            locate: _locate,
            onMap: (item, origin) =>
                Navigator.pop(ctx, (item: item, map: true, origin: origin)),
            onOpen: (item, origin) =>
                Navigator.pop(ctx, (item: item, map: false, origin: origin)),
          ),
        );
    if (!mounted || result == null) return;
    final d = result.item;
    if (!result.map) {
      if (d is PlaceModel) {
        _openPlace(d, fromMosque: result.origin);
      } else {
        _open(d);
      }
      return;
    }
    if (d is MosqueModel) _guide.select(d);
    if (_point(d) == null) {
      _open(d);
      return;
    }
    p.resetPreferences();
    _query.clear();
    setState(() {
      _term = '';
      _focus = null;
      _list = false;
      _guidePin = d;
      _guideOrigin = result.origin;
    });
    _map.move(_point(d)!, 15);
  }

  void _open(DestinationModel d) {
    if (d is MosqueModel) _openMosque(d);
    if (d is PlaceModel)
      _openPlace(d, fromMosque: identical(d, _guidePin) ? _guideOrigin : null);
  }

  Marker _pin(DestinationModel d) {
    final mosque = d is MosqueModel;
    return Marker(
      point: _point(d)!,
      width: _comfort ? 60 : 48,
      height: _comfort ? 60 : 48,
      child: Tooltip(
        message: d.name,
        child: GestureDetector(
          onTap: () => _open(d),
          child: Center(
            child: Container(
              width: mosque ? (_comfort ? 56 : 44) : (_comfort ? 42 : 32),
              height: mosque ? (_comfort ? 56 : 44) : (_comfort ? 42 : 32),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: mosque ? ink : const Color(0xffac601c),
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(
                mosque ? Icons.mosque_rounded : Icons.landscape_rounded,
                size: mosque ? 23 : 17,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xffe9efe9),
    body: ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        final mosques = _results(p.visibleMosques);
        final places = _results(p.visibleAttractions);
        final busy = p.isCatalogueLoading || p.isAnalyzing || p.isLocating;
        final first = _guidePin ?? mosques.firstOrNull ?? places.firstOrNull;
        final area = [
          first?.city,
          first?.state,
        ].whereType<String>().toSet().join(', ');
        return Stack(
          fit: StackFit.expand,
          children: [
            FlutterMap(
              mapController: _map,
              options: const MapOptions(
                initialCenter: LatLng(4.5, 109),
                initialZoom: 5,
                minZoom: 3,
                maxZoom: 18,
                interactionOptions: InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.mosqscape_app',
                ),
                MarkerLayer(
                  markers: [
                    for (final d in [...places.reversed, ...mosques.reversed])
                      if (_point(d) != null &&
                          !(d.id == _guidePin?.id &&
                              d.runtimeType == _guidePin.runtimeType))
                        _pin(d),
                    if (_guidePin != null) _pin(_guidePin!),
                    if (p.userLat != null && p.userLng != null)
                      Marker(
                        point: LatLng(p.userLat!, p.userLng!),
                        child: const Icon(
                          Icons.my_location,
                          color: Colors.blue,
                        ),
                      ),
                  ],
                ),
              ],
            ),

            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 580),
                      child: Material(
                        elevation: 5,
                        shadowColor: Colors.black38,
                        borderRadius: BorderRadius.circular(26),
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 9, 9, 9),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  IconButton(
                                    tooltip: 'My profile',
                                    onPressed: widget.onProfile,
                                    icon: CircleAvatar(
                                      radius: _comfort ? 22 : 18,
                                      backgroundColor: ink,
                                      foregroundColor: Colors.white,
                                      child: widget.profile.name.isEmpty
                                          ? const Icon(
                                              Icons.person_outline_rounded,
                                            )
                                          : Text(
                                              widget
                                                  .profile
                                                  .name
                                                  .characters
                                                  .first
                                                  .toUpperCase(),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      area.isEmpty ? 'Malaysia' : area,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: ink,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Find nearby mosques',
                                    onPressed: busy ? null : _nearby,
                                    icon: const Icon(
                                      Icons.my_location_rounded,
                                      color: ink,
                                    ),
                                  ),
                                ],
                              ),
                              TextField(
                                controller: _query,
                                onChanged: _filter,
                                onSubmitted: _filter,
                                textInputAction: TextInputAction.search,
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: const Color(0xfff0f5f2),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(28),
                                    borderSide: BorderSide.none,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.search_rounded,
                                    color: ink,
                                  ),
                                  hintText: 'Search mosques or places',
                                  hintStyle: const TextStyle(fontSize: 14),
                                  suffixIcon: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (_term.isNotEmpty)
                                        IconButton(
                                          onPressed: () {
                                            _query.clear();
                                            _filter('');
                                          },
                                          icon: const Icon(Icons.close),
                                        ),
                                      IconButton.filled(
                                        style: IconButton.styleFrom(
                                          backgroundColor: ink,
                                        ),
                                        tooltip: 'Voice search',
                                        onPressed: busy
                                            ? null
                                            : () => _discover(voice: true),
                                        icon: const Icon(Icons.mic_rounded),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (busy) const LinearProgressIndicator(),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (widget.profile.effective == DisplayMode.explore &&
                        _term.isEmpty &&
                        !busy &&
                        MediaQuery.viewInsetsOf(context).bottom == 0)
                      SizedBox(
                        height: 52,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final interest
                                  in (widget.profile.interests.isEmpty
                                      ? Interest.values
                                      : widget.profile.interests))
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: FilterChip(
                                    selected: _focus == interest,
                                    label: Text(interest.label),
                                    backgroundColor: Colors.white,
                                    selectedColor: ink,
                                    checkmarkColor: Colors.white,
                                    labelStyle: TextStyle(
                                      color: _focus == interest
                                          ? Colors.white
                                          : ink,
                                    ),
                                    onSelected: (value) {
                                      setState(() {
                                        _guidePin = null;
                                        _focus = value ? interest : null;
                                      });
                                      _center();
                                      if (_results(p.visibleMosques).isEmpty &&
                                          _results(
                                            p.visibleAttractions,
                                          ).isEmpty) {
                                        _notice(
                                          'No matching listings. Tap the interest again to show all.',
                                        );
                                      }
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    if (p.usingBundledCatalogue)
                      Material(
                        color: const Color(0xfffcf6e7),
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          onTap: busy ? null : _load,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            child: Text(
                              'Using built-in Terengganu listings  •  Retry',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: _list
                          ? ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 580),
                              child: Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                clipBehavior: Clip.antiAlias,
                                child: HomeResults(
                                  mosques: mosques,
                                  places: places,
                                  mosqueTitle: p.mosqueSectionTitle,
                                  placeTitle: p.placeSectionTitle,
                                  matches: _matches,
                                  open: _open,
                                  close: () => setState(() => _list = false),
                                  loading: busy,
                                  error: p.errorMessage,
                                  reset: p.hasActivePreferences
                                      ? p.resetPreferences
                                      : null,
                                ),
                              ),
                            )
                          : const SizedBox.expand(),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xffffe5ae),
                            foregroundColor: ink,
                            minimumSize: Size(110, _comfort ? 60 : 48),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          onPressed: busy ? null : () => _discover(),
                          icon: const Icon(
                            Icons.auto_awesome_rounded,
                            size: 19,
                          ),
                          label: const Text('Ask guide'),
                        ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: ink,
                            minimumSize: Size(120, _comfort ? 60 : 48),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onPressed: () {
                            FocusScope.of(context).unfocus();
                            setState(() => _list = !_list);
                          },
                          icon: Icon(
                            _list
                                ? Icons.map_outlined
                                : Icons.format_list_bulleted_rounded,
                          ),
                          label: Text(_list ? 'Show map' : 'View results'),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Material(
                        color: Colors.white,
                        child: InkWell(
                          onTap: () => launchUrl(
                            Uri.parse(
                              'https://www.openstreetmap.org/copyright',
                            ),
                          ),
                          child: const Text(
                            ' © OpenStreetMap contributors ',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
