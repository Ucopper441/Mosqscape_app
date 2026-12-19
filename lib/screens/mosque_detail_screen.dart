import 'package:flutter/material.dart';
import '../controllers/app_locale.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';
import '../services/nearby_places.dart';
import '../services/place_service.dart';
import '../theme/mosqscape_theme.dart';
import '../widgets/destination_detail_layout.dart';
import '../widgets/nearby_place_card.dart';
import 'directions_screen.dart';
import 'place_detail_screen.dart';

/// Matches Figma Sec 05 • Mosque details (`19:95`).
class MosqueDetailScreen extends StatefulWidget {
  const MosqueDetailScreen({super.key, required this.mosque, this.onDiscover});
  final VoidCallback? onDiscover;
  final MosqueModel mosque;

  @override
  State<MosqueDetailScreen> createState() => _MosqueDetailScreenState();
}

class _MosqueDetailScreenState extends State<MosqueDetailScreen> {
  final PlaceService _placeService = PlaceService();
  late final Future<List<PlaceModel>> _catalogue;
  late final Future<List<PlaceModel>> _nearbyPlaces;

  @override
  void initState() {
    super.initState();
    _catalogue = _placeService.fetchAllPlaces();
    _nearbyPlaces = _catalogue.then(
      (items) => NearbyPlaces.attractions(widget.mosque, items),
    );
  }

  void _openDirections() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) =>
          DirectionsScreen(destination: widget.mosque, catalogue: _catalogue),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    return DestinationDetailLayout(
      destination: widget.mosque,
      typeLabel: l.tr('Mosque', 'Masjid'),
      imageUrls: widget.mosque.imageUrls,
      askCard: widget.onDiscover == null
          ? null
          : Material(
              color: MosqColors.mint.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: widget.onDiscover,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.auto_awesome_rounded,
                                  color: MosqColors.pine,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  l.tr('Ask Mosqscape', 'Tanya Mosqscape'),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: MosqColors.pine,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              l.tr(
                                'Nearby attractions and halal food',
                                'Tarikan berdekatan dan makanan halal',
                              ),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: MosqColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: MosqColors.pine,
                      ),
                    ],
                  ),
                ),
              ),
            ),
      actionLabel: l.tr('Get directions', 'Dapatkan arah'),
      onAction: _openDirections,
      onSeeNearby: _openDirections,
      detailsSection: _MosqueProfileSection(mosque: widget.mosque),
      relatedSection: _NearbyPlacesSection(
        places: _nearbyPlaces,
        mosque: widget.mosque,
      ),
    );
  }
}

class _MosqueProfileSection extends StatelessWidget {
  const _MosqueProfileSection({required this.mosque});
  final MosqueModel mosque;

  @override
  Widget build(BuildContext context) {
    final details = <MapEntry<String, String>>[
      if (mosque.address?.isNotEmpty == true)
        MapEntry('Address', mosque.address!),
      if (mosque.capacity?.isNotEmpty == true)
        MapEntry('Capacity', mosque.capacity!),
      if (mosque.yearBuilt?.isNotEmpty == true)
        MapEntry('Year built', mosque.yearBuilt!),
      if (mosque.phone?.isNotEmpty == true) MapEntry('Phone', mosque.phone!),
      if (mosque.email?.isNotEmpty == true) MapEntry('Email', mosque.email!),
      if (mosque.website?.isNotEmpty == true)
        MapEntry('Website', mosque.website!),
      if (mosque.uniqueness?.isNotEmpty == true)
        MapEntry('What makes it special', mosque.uniqueness!),
      if (mosque.architecture?.isNotEmpty == true)
        MapEntry('Architecture', mosque.architecture!),
    ];
    if (details.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MosqColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MosqColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mosque details',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: MosqColors.pine,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < details.length; i++) ...[
            if (i > 0) const Divider(height: 18, color: MosqColors.border),
            Text(
              details[i].key,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: MosqColors.muted,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              details[i].value,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: MosqColors.pine,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NearbyPlacesSection extends StatelessWidget {
  const _NearbyPlacesSection({
    required this.places,
    required this.mosque,
  });

  final Future<List<PlaceModel>> places;
  final MosqueModel mosque;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<PlaceModel>>(
    future: places,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: CircularProgressIndicator(),
          ),
        );
      }
      final items = snapshot.data ?? const [];
      if (items.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Places To Go Near the Mosque',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: MosqColors.pine,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 175,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              itemBuilder: (context, index) => NearbyPlaceCard(
                place: items[index],
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PlaceDetailScreen(
                      place: items[index],
                      fromMosque: mosque,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}
