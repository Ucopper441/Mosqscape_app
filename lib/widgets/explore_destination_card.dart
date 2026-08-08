import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../models/destination_model.dart';
import '../models/place_model.dart';

class ExploreDestinationCard extends StatelessWidget {
  const ExploreDestinationCard({
    super.key,
    required this.destination,
    required this.onTap,
  });

  final DestinationModel destination;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = destination is PlaceModel
        ? (destination as PlaceModel).category ?? 'Place'
        : destination.city ?? 'Mosque';

    return Material(
      color: const Color(0xFFF8F9FC),
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardImage(imagePath: destination.imageUrl),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(destination.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF183C27))),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardImage extends StatelessWidget {
  const _CardImage({this.imagePath});
  final String? imagePath;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
        child: SizedBox(
          height: 96,
          width: double.infinity,
          child: imagePath?.startsWith('assets/') == true
              ? Image.asset(imagePath!, fit: BoxFit.cover)
              : imagePath?.isNotEmpty == true
                  ? CachedNetworkImage(imageUrl: imagePath!, fit: BoxFit.cover)
                  : Container(
                      color: const Color(0xFFE7F0FF),
                      alignment: Alignment.center,
                      child: const Icon(Icons.image_outlined,
                          size: 34, color: Color(0xFF7A8A43)),
                    ),
        ),
      );
}
