import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../controllers/ui_preference_controller.dart';
import '../models/destination_model.dart';
import 'app_brand_header.dart';

class DestinationDetailLayout extends StatelessWidget {
  const DestinationDetailLayout({
    super.key,
    required this.destination,
    required this.typeLabel,
    this.imageUrls = const [],
    this.distanceLabel,
    this.relatedSection,
    this.detailsSection,
    this.actionLabel = 'View on map',
    this.onAction,
  });

  final DestinationModel destination;
  final String typeLabel;
  final List<String> imageUrls;
  final String? distanceLabel;
  final Widget? relatedSection;
  final Widget? detailsSection;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppBrandHeader(title: 'Mosqscape'),
                    _ImageHeader(destination: destination, imageUrls: imageUrls),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(destination.name,
                                        style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF173C27))),
                                    const SizedBox(height: 4),
                                    Text(
                                      [
                                        distanceLabel ??
                                            destination.city ??
                                            'Terengganu',
                                        if (destination.distanceMeters != null)
                                          '${UiPreferenceController.formatDistance(destination.distanceMeters)} away',
                                      ].join(' · '),
                                      style: const TextStyle(
                                          color: Color(0xFF66806E),
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (detailsSection != null) ...[
                            const SizedBox(height: 20),
                            detailsSection!,
                          ],
                          if (destination.rating != null) ...[
                            const SizedBox(height: 20),
                            const Text('Google rating',
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF274A33))),
                            const SizedBox(height: 7),
                            _RatingStars(rating: destination.rating!),
                          ],
                          if (relatedSection != null) ...[
                            const SizedBox(height: 28),
                            relatedSection!,
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: SizedBox(
                height: 48,
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.directions_outlined),
                  label: Text(actionLabel),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF356246),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImageHeader extends StatefulWidget {
  const _ImageHeader({required this.destination, required this.imageUrls});

  final DestinationModel destination;
  final List<String> imageUrls;

  @override
  State<_ImageHeader> createState() => _ImageHeaderState();
}

class _ImageHeaderState extends State<_ImageHeader> {
  int _activeIndex = 0;

  @override
  Widget build(BuildContext context) {
    final imagePaths = widget.imageUrls.isNotEmpty
        ? widget.imageUrls
        : widget.destination.imageUrl?.trim().isNotEmpty == true
            ? [widget.destination.imageUrl!]
            : <String>[];
    return SizedBox(
      height: 250,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: imagePaths.isEmpty
                ? _placeholder()
                : PageView.builder(
                    itemCount: imagePaths.length,
                    onPageChanged: (index) => setState(() => _activeIndex = index),
                    itemBuilder: (_, index) => _buildImage(imagePaths[index]),
                  ),
          ),
          Positioned(
            top: 12,
            left: 12,
            child: _RoundIconButton(
              icon: Icons.close_rounded,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          if (imagePaths.length > 1)
            Positioned(
            bottom: 10,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(imagePaths.length,
                  (index) => _PageDot(active: index == _activeIndex)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImage(String imagePath) => imagePath.startsWith('assets/')
      ? Image.asset(imagePath, fit: BoxFit.cover)
      : CachedNetworkImage(
          imageUrl: imagePath,
          fit: BoxFit.cover,
          errorWidget: (_, __, ___) => _placeholder(),
        );

  Widget _placeholder() => Container(
        color: const Color(0xFFE8F0FC),
        alignment: Alignment.center,
        child: const Icon(Icons.image_outlined,
            size: 42, color: Color(0xFF89A278)),
      );
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onPressed});
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white.withOpacity(.92),
        shape: const CircleBorder(),
        child: IconButton(onPressed: onPressed, icon: Icon(icon)),
      );
}

class _PageDot extends StatelessWidget {
  const _PageDot({required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) => Container(
        width: active ? 6 : 5,
        height: active ? 6 : 5,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF2377DD) : const Color(0xFFC8D2DE),
          shape: BoxShape.circle,
        ),
      );
}

class _RatingStars extends StatelessWidget {
  const _RatingStars({required this.rating});
  final double rating;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          ...List.generate(5, (index) {
            final icon = rating >= index + 1
                ? Icons.star_rounded
                : rating > index
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded;
            return Icon(icon, size: 22, color: const Color(0xFF71813C));
          }),
          const SizedBox(width: 8),
          Text(rating.toStringAsFixed(1),
              style: const TextStyle(
                  color: Color(0xFF274A33), fontWeight: FontWeight.w800)),
        ],
      );
}
