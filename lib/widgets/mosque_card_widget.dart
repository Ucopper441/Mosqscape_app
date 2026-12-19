import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/mosque_model.dart';
import '../controllers/ui_preference_controller.dart';

class MosqueCardWidget extends StatelessWidget {
  final MosqueModel mosque;
  final VoidCallback onTap;

  const MosqueCardWidget({
    super.key,
    required this.mosque,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width:
            160 *
            (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1.0, 1.6),
        margin: const EdgeInsets.only(right: 16.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [_buildImageHeader(), _buildCardText()],
        ),
      ),
    );
  }

  /// Extracted private widget to keep the tree shallow (avoiding nested bracket hell)
  Widget _buildImageHeader() {
    final imagePath = mosque.imageUrl;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(12.0)),
      child: imagePath != null && imagePath.startsWith('assets/')
          ? Image.asset(
              imagePath,
              height: 100,
              width: double.infinity,
              fit: BoxFit.cover,
            )
          : CachedNetworkImage(
              imageUrl:
                  imagePath ??
                  'https://via.placeholder.com/400x200.png?text=No+Image',
              height: 100,
              width: double.infinity,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(color: Colors.grey[200]),
              errorWidget: (context, url, error) =>
                  Container(color: Colors.grey[300]),
            ),
    );
  }

  Widget _buildCardText() {
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            mosque.name,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            UiPreferenceController.formatDistance(mosque.distanceMeters) ??
                'Tap to view details',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
          ),
        ],
      ),
    );
  }
}
