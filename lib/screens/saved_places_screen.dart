import 'package:flutter/material.dart';
import '../controllers/saved_places.dart';
import '../models/destination_model.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';
import '../widgets/bookmark_button.dart';
import '../widgets/destination_cover.dart';
import 'mosque_detail_screen.dart';
import 'directions_screen.dart';
import 'place_detail_screen.dart';

const _green = Color(0xff094f45);

class SavedPlacesLink extends StatelessWidget {
  const SavedPlacesLink({super.key});
  @override
  Widget build(BuildContext context) {
    final store = SavedScope.of(context);
    final m = store.mosqueCount, a = store.attractionCount;
    return Material(
      color: _green,
      borderRadius: BorderRadius.circular(20),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        leading: const Icon(Icons.bookmarks_rounded, color: Color(0xffffda9b)),
        title: const Text(
          'Saved places',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          store.loading
              ? 'Loading…'
              : store.unavailable
              ? 'Storage unavailable'
              : '$m ${m == 1 ? 'mosque' : 'mosques'} · $a ${a == 1 ? 'attraction' : 'attractions'}',
          style: const TextStyle(color: Color(0xffd5eae1)),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SavedPlacesScreen()),
        ),
      ),
    );
  }
}

enum _Filter {
  all('All'),
  mosques('Mosques'),
  attractions('Attractions');

  const _Filter(this.label);
  final String label;
}

class SavedPlacesScreen extends StatefulWidget {
  const SavedPlacesScreen({super.key});
  @override
  State<SavedPlacesScreen> createState() => _SavedPlacesScreenState();
}

class _SavedPlacesScreenState extends State<SavedPlacesScreen> {
  _Filter filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final store = SavedScope.of(context);
    final mosques = store.items.whereType<MosqueModel>().toList().reversed;
    final places = store.items.whereType<PlaceModel>().toList().reversed;
    final visible = <DestinationModel>[
      if (filter != _Filter.attractions) ...mosques,
      if (filter != _Filter.mosques) ...places,
    ];
    return Scaffold(
      backgroundColor: const Color(0xfffcfaf5),
      appBar: AppBar(
        title: const Text(
          'Saved places',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        foregroundColor: _green,
        backgroundColor: const Color(0xfffcfaf5),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final f in _Filter.values)
                        ChoiceChip(
                          label: Text(f.label),
                          showCheckmark: false,
                          selected: f == filter,
                          labelStyle: TextStyle(
                            color: f == filter ? Colors.white : _green,
                            fontWeight: FontWeight.w600,
                          ),
                          selectedColor: _green,
                          backgroundColor: Colors.white,
                          shape: const StadiumBorder(),
                          onSelected: (_) => setState(() => filter = f),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: store.loading
                      ? const Center(child: CircularProgressIndicator())
                      : visible.isEmpty
                      ? Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(26),
                            child: Column(
                              children: [
                                const CircleAvatar(
                                  radius: 36,
                                  backgroundColor: Color(0xffdfefe5),
                                  child: Icon(
                                    Icons.bookmark_border_rounded,
                                    size: 36,
                                    color: _green,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  store.unavailable
                                      ? 'Saved places unavailable'
                                      : 'No saved ${filter == _Filter.all ? 'places' : filter.label.toLowerCase()} yet',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: _green,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  store.unavailable
                                      ? 'Check device storage and try again.'
                                      : 'Tap Save on a destination to keep it here on this device.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Color(0xff516860),
                                    height: 1.5,
                                  ),
                                ),
                                if (store.unavailable)
                                  TextButton(
                                    onPressed: store.load,
                                    child: const Text('Retry'),
                                  ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          key: ValueKey(filter),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: visible.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, index) => _SavedCard(visible[index]),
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

class _SavedCard extends StatelessWidget {
  const _SavedCard(this.d);
  final DestinationModel d;
  @override
  Widget build(BuildContext context) {
    final item = d;
    final mosque = item is MosqueModel;
    final location = [d.city, d.state].whereType<String>().toSet().join(', ');
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xffe2e9e4)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => item is MosqueModel
                ? MosqueDetailScreen(mosque: item)
                : PlaceDetailScreen(place: item as PlaceModel),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 12, 4, 12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox.square(
                  dimension: 80,
                  child: DestinationCover(d),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mosque ? 'MOSQUE' : 'ATTRACTION',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        color: Color(0xff53776a),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      d.name,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _green,
                      ),
                    ),
                    if (location.isNotEmpty)
                      Text(
                        location,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xff516860),
                        ),
                      ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  BookmarkButton(d, compact: true),
                  IconButton(
                    tooltip: 'Directions to ${item.name}',
                    icon: const Icon(Icons.directions_outlined, color: _green),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DirectionsScreen(destination: item),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
