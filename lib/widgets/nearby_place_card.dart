import 'package:flutter/material.dart';

import '../models/place_model.dart';

class NearbyPlaceCard extends StatelessWidget {
  const NearbyPlaceCard({
    super.key,
    required this.place,
    required this.onTap,
  });

  final PlaceModel place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 148,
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
                  Container(
                    height: 70,
                    width: double.infinity,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5EFFC),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.image_outlined,
                        color: Color(0xFF789060), size: 30),
                  ),
                  const Spacer(),
                  Text(place.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(place.category ?? 'Place',
                      style: const TextStyle(fontSize: 10, color: Color(0xFF627568))),
                ],
              ),
            ),
          ),
        ),
      );
}
