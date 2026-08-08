import 'package:flutter/material.dart';

import '../models/place_model.dart';
import '../services/navigation_service.dart';
import '../widgets/destination_detail_layout.dart';

/// Places use the same detail layout as mosques to give tourists a consistent UI.
class PlaceDetailScreen extends StatelessWidget {
  const PlaceDetailScreen({super.key, required this.place});

  final PlaceModel place;

  Future<void> _openMap(BuildContext context) async {
    await NavigationService.openGoogleMapsSearch(
      placeName: place.name,
      city: place.city,
    );
  }

  @override
  Widget build(BuildContext context) => DestinationDetailLayout(
        destination: place,
        typeLabel: 'place',
        distanceLabel: place.category ?? place.city,
        actionLabel: 'Go now',
        onAction: () => _openMap(context),
      );
}
