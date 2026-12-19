import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/destination_model.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';
import '../services/navigation_service.dart';
import '../services/nearby_places.dart';
import '../services/place_service.dart';
import '../widgets/destination_cover.dart';
import 'halal_check_screen.dart';
import 'place_detail_screen.dart';

import '../theme/mosqscape_theme.dart';
const _green = MosqColors.emerald;
const _muted = MosqColors.muted;
const _paper = MosqColors.canvas;
const _modes = {
  TravelMode.driving: ('Drive', Icons.directions_car_outlined),
  TravelMode.walking: ('Walk', Icons.directions_walk_rounded),
  TravelMode.transit: ('Transit', Icons.directions_transit_rounded),
};

class DirectionsScreen extends StatefulWidget {
  const DirectionsScreen({
    super.key,
    required this.destination,
    this.fromMosque,
    this.catalogue,
    this.foods,
    this.launch = NavigationService.open,
    this.initialMode = TravelMode.driving,
  });
  final Future<bool> Function(Uri) launch;
  final TravelMode initialMode;
  final DestinationModel destination;
  final MosqueModel? fromMosque;
  final Future<List<PlaceModel>>? catalogue;
  final Future<List<PlaceModel>>? foods;
  @override
  State<DirectionsScreen> createState() => _DirectionsScreenState();
}

class _DirectionsScreenState extends State<DirectionsScreen> {
  late TravelMode _mode = widget.initialMode;
  late bool _fromMosque = widget.fromMosque != null;
  DestinationModel get destination => widget.destination;
  MosqueModel? get origin => _fromMosque ? widget.fromMosque : null;

  Future<void> _open(Uri uri) async {
    if (await widget.launch(uri) || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text(
            'Could not open Maps. Copy the link to open it in a browser.',
          ),
          action: SnackBarAction(
            label: 'Copy link',
            onPressed: () =>
                Clipboard.setData(ClipboardData(text: uri.toString())),
          ),
        ),
      );
  }

  Widget _endpoint(
    IconData icon,
    String label,
    String text, {
    bool start = false,
  }) => Row(
    children: [
      CircleAvatar(
        radius: 19,
        backgroundColor: start ? const Color(0xffe3f0e8) : _green,
        foregroundColor: start ? _green : Colors.white,
        child: Icon(icon, size: 20),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
                fontSize: 11,
                color: _muted,
              ),
            ),
            Text(
              text,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                height: 1.3,
                fontSize: start ? 16 : 19,
                color: _green,
              ),
            ),
          ],
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final d = destination;
    final waze = _mode == TravelMode.driving && origin == null
        ? NavigationService.waze(d)
        : null;
    final pin = NavigationService.point(d);
    final start = origin == null ? null : NavigationService.point(origin!);
    final route = NavigationService.directions(d, _mode, origin: origin);
    return Scaffold(
      backgroundColor: _paper,
      appBar: AppBar(
        backgroundColor: _paper,
        foregroundColor: _green,
        title: const Text(
          'Directions',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: SizedBox(
                          height: 195,
                          child: pin == null
                              ? DestinationCover(d)
                              : _MapPreview(
                                  key: ValueKey(_fromMosque),
                                  point: pin,
                                  start: start,
                                  destination: d,
                                  onLink: _open,
                                ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xffe2e8e3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _endpoint(
                              Icons.my_location_rounded,
                              'FROM',
                              origin?.name ?? 'Your location',
                              start: true,
                            ),
                            if (widget.fromMosque != null)
                              Padding(
                                padding: const EdgeInsets.only(left: 44),
                                child: TextButton(
                                  onPressed: () => setState(
                                    () => _fromMosque = !_fromMosque,
                                  ),
                                  child: Text(
                                    _fromMosque
                                        ? 'Use my location'
                                        : 'Start at the mosque',
                                  ),
                                ),
                              ),
                            const Divider(indent: 52, height: 24),
                            _endpoint(
                              d is MosqueModel
                                  ? Icons.mosque_rounded
                                  : Icons.place_rounded,
                              'TO',
                              d.name,
                            ),
                            Padding(
                              padding: const EdgeInsets.only(left: 52, top: 4),
                              child: Text(
                                NavigationService.location(d),
                                style: const TextStyle(color: _muted),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final entry in _modes.entries)
                            ChoiceChip(
                              showCheckmark: false,
                              selected: _mode == entry.key,
                              onSelected: (_) =>
                                  setState(() => _mode = entry.key),
                              backgroundColor: Colors.white,
                              selectedColor: _green,
                              shape: const StadiumBorder(),
                              avatar: Icon(
                                entry.value.$2,
                                color: _mode == entry.key
                                    ? Colors.white
                                    : _green,
                                size: 18,
                              ),
                              label: Text(
                                entry.value.$1,
                                style: TextStyle(
                                  color: _mode == entry.key
                                      ? Colors.white
                                      : _green,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        pin == null
                            ? 'Maps will look up this place by name. Check the destination before starting.'
                            : 'Open Maps for the route and estimated travel time.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _muted, fontSize: 13),
                      ),
                      if (d is MosqueModel) ...[
                        const SizedBox(height: 24),
                        _ExploreNearby(
                          mosque: d,
                          mode: _mode,
                          catalogue: widget.catalogue,
                          foods: widget.foods,
                          onLink: _open,
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _green,
                            minimumSize: const Size(0, 54),
                          ),
                          onPressed: () => _open(route),
                          icon: const Icon(Icons.directions_rounded),
                          label: const Text(
                            'Open Google Maps',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      if (waze != null) ...[
                        const SizedBox(width: 10),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _green,
                            minimumSize: const Size(0, 54),
                          ),
                          onPressed: () => _open(waze),
                          child: const Text('Waze'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MapPreview extends StatelessWidget {
  const _MapPreview({
    super.key,
    required this.destination,
    required this.point,
    required this.start,
    required this.onLink,
  });
  final DestinationModel destination;
  final LatLng point;
  final LatLng? start;
  final ValueChanged<Uri> onLink;

  @override
  Widget build(BuildContext context) => FlutterMap(
    options: MapOptions(
      initialCenter: point,
      initialZoom: 15,
      initialCameraFit: start == null || start == point
          ? null
          : CameraFit.coordinates(
              coordinates: [start!, point],
              padding: const EdgeInsets.all(42),
              maxZoom: 16,
            ),
      interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
    ),
    children: [
      TileLayer(
        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        userAgentPackageName: 'com.example.mosqscape_app',
      ),
      MarkerLayer(
        markers: [
          if (start != null)
            Marker(
              point: start!,
              width: 34,
              height: 34,
              child: const CircleAvatar(
                backgroundColor: Colors.white,
                child: Icon(Icons.mosque_rounded, color: _green),
              ),
            ),
          Marker(
            point: point,
            width: 48,
            height: 48,
            child: Tooltip(
              message: destination.name,
              child: CircleAvatar(
                backgroundColor: Colors.white,
                child: CircleAvatar(
                  backgroundColor: _green,
                  child: Icon(
                    destination is MosqueModel
                        ? Icons.mosque_rounded
                        : Icons.place_rounded,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      Align(
        alignment: Alignment.bottomRight,
        child: Material(
          color: Colors.white,
          child: InkWell(
            onTap: () =>
                onLink(Uri.parse('https://www.openstreetmap.org/copyright')),
            child: const Text(
              ' © OpenStreetMap contributors ',
              style: TextStyle(fontSize: 11),
            ),
          ),
        ),
      ),
    ],
  );
}

class _ExploreNearby extends StatefulWidget {
  const _ExploreNearby({
    required this.mosque,
    required this.mode,
    required this.catalogue,
    required this.foods,
    required this.onLink,
  });
  final MosqueModel mosque;
  final TravelMode mode;
  final Future<List<PlaceModel>>? catalogue, foods;
  final ValueChanged<Uri> onLink;
  @override
  State<_ExploreNearby> createState() => _ExploreNearbyState();
}

class _ExploreNearbyState extends State<_ExploreNearby> {
  final _service = PlaceService();
  bool _food = false;
  late final _places = widget.catalogue ?? _service.fetchAllPlaces();
  late final _attractions = _places.then(
    (items) => NearbyPlaces.attractions(widget.mosque, items),
  );
  late final _restaurants = Future.wait([
    _places,
    widget.foods ?? _service.fetchAllFoods(),
  ]).then((sets) => NearbyPlaces.halal(widget.mosque, sets.expand((s) => s)));

  Widget _place(PlaceModel place) {
    final distance = NearbyPlaces.metres(widget.mosque, place);
    final subtitle = [
      place.category,
      place.city,
      if (distance != null)
        '${(distance / 1000).toStringAsFixed(1)} km straight-line',
    ].whereType<String>().join(' · ');
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xffe2e8e3)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  PlaceDetailScreen(place: place, fromMosque: widget.mosque),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 6, 10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox.square(
                    dimension: 64,
                    child: DestinationCover(place),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.name,
                        style: const TextStyle(
                          color: _green,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (subtitle.isNotEmpty)
                        Text(
                          subtitle,
                          style: const TextStyle(color: _muted, fontSize: 13),
                        ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Directions to ${place.name}',
                  icon: const Icon(Icons.directions_outlined),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DirectionsScreen(
                        destination: place,
                        fromMosque: widget.mosque,
                        initialMode: widget.mode,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mosque = widget.mosque;
    final category = _food ? 'Halal food' : 'Attractions';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Explore nearby',
          style: TextStyle(
            color: _green,
            fontWeight: FontWeight.w800,
            fontSize: 21,
          ),
        ),
        const SizedBox(height: 4),
        Text('Around ${mosque.name}', style: const TextStyle(color: _muted)),
        const SizedBox(height: 12),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text('Attractions')),
            ButtonSegment(value: true, label: Text('Halal food')),
          ],
          selected: {_food},
          onSelectionChanged: (choice) => setState(() => _food = choice.single),
        ),
        FutureBuilder<List<PlaceModel>>(
          key: ValueKey(_food),
          future: _food ? _restaurants : _attractions,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(18),
                child: LinearProgressIndicator(),
              );
            }
            final places = snapshot.data ?? [];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (snapshot.hasError || places.isEmpty || _food)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(
                      snapshot.hasError
                          ? 'Unable to load nearby places.'
                          : places.isEmpty
                          ? (_food
                                ? 'No nearby listings are marked halal. Check certification with the restaurant before visiting.'
                                : 'No nearby attractions are listed for this mosque yet.')
                          : 'These listings are marked halal. Confirm current certification with the restaurant.',
                      style: const TextStyle(color: _muted, height: 1.4),
                    ),
                  ),
                for (final place in places) _place(place),
                if (_food)
                  TextButton.icon(
                    icon: const Icon(Icons.verified_user_outlined, size: 18),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const HalalCheckScreen(),
                      ),
                    ),
                    label: const Text('Check with JAKIM'),
                  ),
                TextButton.icon(
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  onPressed: () => widget.onLink(
                    NavigationService.search(
                      '$category near ${mosque.name}, ${NavigationService.location(mosque)}',
                    ),
                  ),
                  label: Text(
                    _food
                        ? 'Search for halal food on Maps'
                        : 'Find more attractions on Maps',
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
