import 'package:flutter/material.dart';

import '../models/place_model.dart';
import 'destination_cover.dart';
import '../controllers/ui_preference_controller.dart';

class NearbyPlaceCard extends StatelessWidget {
  const NearbyPlaceCard({super.key, required this.place, required this.onTap});

  final PlaceModel place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width:
        148 * (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1.0, 1.6),
    child: Material(
      color: const Color(0xFFF7F9FC),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 70,
                width: double.infinity,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: DestinationCover(place),
                ),
              ),
              const Spacer(),
              Text(
                place.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                UiPreferenceController.formatDistance(place.distanceMeters) ??
                    place.category ??
                    'Place',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, color: Color(0xFF627568)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
