import 'package:flutter/material.dart';

import '../models/place_model.dart';
import '../models/mosque_model.dart';
import 'directions_screen.dart';
import '../widgets/destination_detail_layout.dart';

/// Places use the same detail layout as mosques to give tourists a consistent UI.
class PlaceDetailScreen extends StatelessWidget {
  const PlaceDetailScreen({super.key, required this.place, this.fromMosque});
  final MosqueModel? fromMosque;

  final PlaceModel place;

  @override
  Widget build(BuildContext context) => DestinationDetailLayout(
    destination: place,
    typeLabel: place.category ?? 'Attraction',
    onAction: () => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            DirectionsScreen(destination: place, fromMosque: fromMosque),
      ),
    ),
  );
}
