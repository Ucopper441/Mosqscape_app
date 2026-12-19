import 'package:flutter/material.dart';
import '../controllers/app_locale.dart';
import '../controllers/saved_places.dart';
import '../models/destination_model.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';
import '../theme/mosqscape_theme.dart';
import '../widgets/destination_cover.dart';
import '../widgets/state_views.dart';
import 'directions_screen.dart';
import 'mosque_detail_screen.dart';
import 'place_detail_screen.dart';

/// Matches Figma Sec 08 dark pine `Saved places` link card.
class SavedPlacesLink extends StatelessWidget {
  const SavedPlacesLink({super.key});

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    final store = SavedScope.of(context);
    final m = store.mosqueCount, a = store.attractionCount;

    return Material(
      color: MosqColors.emerald,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SavedPlacesScreen()),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          child: Row(
            children: [
              const Icon(
                Icons.bookmark_border_rounded,
                color: Colors.white,
                size: 26,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.tr('Saved places', 'Tempat disimpan'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      store.loading
                          ? l.tr('Loading…', 'Memuatkan…')
                          : store.unavailable
                          ? l.tr('Storage unavailable', 'Storan tidak tersedia')
                          : '$m ${m == 1 ? 'mosque' : 'mosques'} · $a ${a == 1 ? 'attraction' : 'attractions'}',
                      style: const TextStyle(
                        color: MosqColors.mint,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white),
            ],
          ),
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

/// Matches Figma Sec 09 (`Saved mosques`, `Saved attractions`) & Sec 20 (`No saved places`).
class SavedPlacesScreen extends StatefulWidget {
  const SavedPlacesScreen({super.key});
  @override
  State<SavedPlacesScreen> createState() => _SavedPlacesScreenState();
}

class _SavedPlacesScreenState extends State<SavedPlacesScreen> {
  _Filter filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    final store = SavedScope.of(context);
    final mosques = store.items.whereType<MosqueModel>().toList().reversed;
    final places = store.items.whereType<PlaceModel>().toList().reversed;
    final visible = <DestinationModel>[
      if (filter != _Filter.attractions) ...mosques,
      if (filter != _Filter.mosques) ...places,
    ];

    return Scaffold(
      backgroundColor: MosqColors.canvas,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
                  child: Row(
                    children: [
                      const MosqBackButton(),
                      Expanded(
                        child: Text(
                          l.tr('Saved places', 'Tempat disimpan'),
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
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final f in _Filter.values)
                        ChoiceChip(
                          label: Text(f.label),
                          showCheckmark: false,
                          selected: f == filter,
                          labelStyle: TextStyle(
                            color: f == filter
                                ? Colors.white
                                : MosqColors.pine,
                            fontWeight: FontWeight.w700,
                          ),
                          selectedColor: MosqColors.emerald,
                          backgroundColor: MosqColors.surface,
                          side: BorderSide(
                            color: f == filter
                                ? MosqColors.emerald
                                : MosqColors.border,
                          ),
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
                      ? MosqInlineState(
                          icon: Icons.bookmark_border_rounded,
                          title: store.unavailable
                              ? l.tr(
                                  'Saved places unavailable',
                                  'Storan tidak tersedia',
                                )
                              : filter == _Filter.all
                              ? l.tr('Nothing saved yet', 'Belum ada simpanan')
                              : 'No saved ${filter.label.toLowerCase()} yet',
                          message: store.unavailable
                              ? l.tr(
                                  'Check device storage and try again.',
                                  'Semak storan peranti dan cuba lagi.',
                                )
                              : l.tr(
                                  'Tap the bookmark on a mosque or attraction to keep it here for later.',
                                  'Ketik penanda buku pada masjid atau tarikan untuk menyimpannya di sini.',
                                ),
                          actionLabel: store.unavailable
                              ? l.tr('Retry', 'Cuba lagi')
                              : l.tr('Explore mosques', 'Teroka masjid'),
                          onAction: store.unavailable
                              ? store.load
                              : () => Navigator.pop(context),
                        )
                      : ListView.separated(
                          key: ValueKey(filter),
                          padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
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
  const _SavedCard(this.destination);
  final DestinationModel destination;

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    final isMosque = destination is MosqueModel;
    final location = [
      destination.city,
      destination.state,
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join(', ');

    return Material(
      color: MosqColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => isMosque
                ? MosqueDetailScreen(mosque: destination as MosqueModel)
                : PlaceDetailScreen(place: destination as PlaceModel),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: MosqColors.border),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 68,
                  height: 68,
                  child: DestinationCover(destination),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      destination.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: MosqColors.pine,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      location.isEmpty ? 'Malaysia' : location,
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
              IconButton(
                tooltip: 'Directions to ${destination.name}',
                icon: const Icon(
                  Icons.directions_outlined,
                  color: MosqColors.emerald,
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DirectionsScreen(destination: destination),
                  ),
                ),
              ),
              IconButton(
                tooltip: l.tr(
                  'Remove from saved places',
                  'Buang dari simpanan',
                ),
                icon: const Icon(
                  Icons.bookmark_rounded,
                  color: MosqColors.pine,
                ),
                onPressed: () async {
                  final store = SavedScope.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  final ok = await store.setSaved(destination, false);
                  if (!messenger.mounted) return;
                  messenger.clearSnackBars();
                  if (!ok) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Could not update saved places.'),
                      ),
                    );
                    return;
                  }
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Removed ${destination.name}'),
                      action: SnackBarAction(
                        label: 'Undo',
                        onPressed: () => store.setSaved(destination, true),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
