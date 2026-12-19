import 'package:flutter/material.dart';
import '../controllers/app_locale.dart';
import '../controllers/ui_preference_controller.dart';
import '../models/destination_model.dart';
import '../models/mosque_model.dart';
import '../theme/mosqscape_theme.dart';
import 'bookmark_button.dart';
import 'destination_cover.dart';

/// Matches Figma Sec 05–07 & Sec 10 (`Mosque details`, `Hill details`, `Farm details`).
class DestinationDetailLayout extends StatelessWidget {
  const DestinationDetailLayout({
    super.key,
    required this.destination,
    required this.typeLabel,
    this.imageUrls = const [],
    this.relatedSection,
    this.detailsSection,
    this.askCard,
    this.actionLabel = 'Get directions',
    this.onAction,
    this.onSeeNearby,
  });

  final DestinationModel destination;
  final String typeLabel;
  final List<String> imageUrls;
  final Widget? relatedSection;
  final Widget? detailsSection;
  final Widget? askCard;
  final String actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onSeeNearby;

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    final isMosque = destination is MosqueModel;
    final location = [
      destination.city,
      destination.state,
    ].whereType<String>().where((s) => s.trim().isNotEmpty).toSet().join(', ');
    final subtitle = [
      location.isEmpty ? 'Malaysia' : location,
      if (destination.distanceMeters != null)
        '${UiPreferenceController.formatDistance(destination.distanceMeters)} away',
    ].join(' · ');

    return Scaffold(
      backgroundColor: MosqColors.canvas,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                SizedBox(
                  height: 310,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _ImageCarousel(
                        destination: destination,
                        imageUrls: imageUrls,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x66031D1B), Color(0x22031D1B)],
                          ),
                        ),
                      ),
                      if (isMosque)
                        Center(
                          child: Container(
                            width: 66,
                            height: 66,
                            decoration: const BoxDecoration(
                              color: MosqColors.emerald,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.mosque_outlined,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                        ),
                      SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const MosqBackButton(dark: true),
                              BookmarkButton(destination),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 32,
                    decoration: const BoxDecoration(
                      color: MosqColors.canvas,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 32),
            sliver: SliverList.list(
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: MosqColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: MosqColors.muted,
                        ),
                      ),
                    ),
                    if (destination.rating != null) ...[
                      const Icon(
                        Icons.star_rounded,
                        size: 20,
                        color: Color(0xFFB7771C),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        destination.rating!.toStringAsFixed(1),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: MosqColors.pine,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  destination.name,
                  style: const TextStyle(
                    fontSize: 28,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.7,
                    color: MosqColors.pine,
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: MosqColors.mintSoft,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      typeLabel,
                      style: const TextStyle(
                        color: MosqColors.emerald,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                if (askCard != null) ...[
                  const SizedBox(height: 20),
                  askCard!,
                ],
                const SizedBox(height: 20),
                MosqPillButton(
                  label: actionLabel,
                  onPressed: onAction,
                ),
                if (onSeeNearby != null) ...[
                  const SizedBox(height: 12),
                  MosqPillButton(
                    label: l.tr(
                      'See nearby attractions',
                      'Lihat tarikan berdekatan',
                    ),
                    outlined: true,
                    onPressed: onSeeNearby,
                  ),
                ],
                if (destination.description?.isNotEmpty == true) ...[
                  const SizedBox(height: 24),
                  Text(
                    destination.description!,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.55,
                      color: MosqColors.muted,
                    ),
                  ),
                ],
                if (detailsSection != null) ...[
                  const SizedBox(height: 24),
                  detailsSection!,
                ],
                if (relatedSection != null) ...[
                  const SizedBox(height: 26),
                  relatedSection!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ImageCarousel extends StatefulWidget {
  const _ImageCarousel({
    required this.destination,
    required this.imageUrls,
  });

  final DestinationModel destination;
  final List<String> imageUrls;

  @override
  State<_ImageCarousel> createState() => _ImageCarouselState();
}

class _ImageCarouselState extends State<_ImageCarousel> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final urls = widget.imageUrls.isNotEmpty
        ? widget.imageUrls
        : [
            if (widget.destination.imageUrl?.isNotEmpty == true)
              widget.destination.imageUrl!,
          ];
    if (urls.length <= 1) {
      return DestinationCover(widget.destination);
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: urls.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (_, i) {
            final src = urls[i];
            return src.startsWith('http')
                ? Image.network(src, fit: BoxFit.cover)
                : Image.asset(src, fit: BoxFit.cover);
          },
        ),
        Positioned(
          bottom: 42,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              urls.length,
              (i) => Container(
                width: i == _page ? 18 : 7,
                height: 7,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: i == _page ? MosqColors.mint : Colors.white54,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
