import 'package:flutter/material.dart';

import '../models/mosque_model.dart';
import '../models/place_model.dart';
import '../services/navigation_service.dart';
import '../services/place_service.dart';
import '../widgets/destination_detail_layout.dart';
import '../widgets/nearby_place_card.dart';
import 'place_detail_screen.dart';

class MosqueDetailScreen extends StatefulWidget {
  const MosqueDetailScreen({super.key, required this.mosque});

  final MosqueModel mosque;

  @override
  State<MosqueDetailScreen> createState() => _MosqueDetailScreenState();
}

class _MosqueDetailScreenState extends State<MosqueDetailScreen> {
  final PlaceService _placeService = PlaceService();
  late final Future<List<PlaceModel>> _nearbyPlaces;

  @override
  void initState() {
    super.initState();
    _nearbyPlaces = _placeService.fetchPlacesNearMosque(widget.mosque.id);
  }

  Future<void> _openMap() async {
    final latitude = widget.mosque.latitude;
    final longitude = widget.mosque.longitude;
    if (latitude == null || longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Map coordinates are not available yet.')),
      );
      return;
    }
    await NavigationService.openMapNavigation(
      latitude: latitude,
      longitude: longitude,
      placeName: widget.mosque.name,
    );
  }

  @override
  Widget build(BuildContext context) => DestinationDetailLayout(
        destination: widget.mosque,
        typeLabel: 'mosque',
        imageUrls: widget.mosque.imageUrls,
        detailsSection: _MosqueProfileSection(mosque: widget.mosque),
        relatedSection: _NearbyPlacesSection(places: _nearbyPlaces),
        onAction: _openMap,
      );
}

class _MosqueProfileSection extends StatelessWidget {
  const _MosqueProfileSection({required this.mosque});
  final MosqueModel mosque;

  @override
  Widget build(BuildContext context) {
    final details = <MapEntry<String, String>>[
      if (mosque.address?.isNotEmpty == true) MapEntry('Address', mosque.address!),
      if (mosque.capacity?.isNotEmpty == true) MapEntry('Capacity', mosque.capacity!),
      if (mosque.yearBuilt?.isNotEmpty == true) MapEntry('Year built', mosque.yearBuilt!),
      if (mosque.phone?.isNotEmpty == true) MapEntry('Phone', mosque.phone!),
      if (mosque.email?.isNotEmpty == true) MapEntry('Email', mosque.email!),
      if (mosque.website?.isNotEmpty == true) MapEntry('Website', mosque.website!),
      if (mosque.uniqueness?.isNotEmpty == true) MapEntry('What makes it special', mosque.uniqueness!),
      if (mosque.architecture?.isNotEmpty == true) MapEntry('Architecture', mosque.architecture!),
    ];
    if (details.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Mosque details', style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF274A33))),
        const SizedBox(height: 10),
        ...details.map((detail) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: RichText(
                text: TextSpan(
                  style: const TextStyle(color: Color(0xFF56655B), height: 1.45),
                  children: [
                    TextSpan(text: '${detail.key}: ', style: const TextStyle(fontWeight: FontWeight.w800)),
                    TextSpan(text: detail.value),
                  ],
                ),
              ),
            )),
      ],
    );
  }
}

class _NearbyPlacesSection extends StatelessWidget {
  const _NearbyPlacesSection({required this.places});
  final Future<List<PlaceModel>> places;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<PlaceModel>>(
        future: places,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 80,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final nearbyPlaces = snapshot.data ?? [];
          if (nearbyPlaces.isEmpty) return const SizedBox.shrink();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Places To Go Near the Mosque',
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: Color(0xFF274A33))),
              const SizedBox(height: 10),
              SizedBox(
                height: 155,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: nearbyPlaces.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 9),
                  itemBuilder: (context, index) {
                    final place = nearbyPlaces[index];
                    return NearbyPlaceCard(
                      place: place,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => PlaceDetailScreen(place: place)),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      );
}
