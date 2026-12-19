import 'bookmark_button.dart';
import 'destination_cover.dart';
import 'package:flutter/material.dart';

import '../controllers/ui_preference_controller.dart';
import '../models/destination_model.dart';

class DestinationDetailLayout extends StatelessWidget {
  const DestinationDetailLayout({
    super.key,
    required this.destination,
    required this.typeLabel,
    this.imageUrls = const [],
    this.relatedSection,
    this.detailsSection,
    this.actionLabel = 'Directions',
    this.onAction,
  });

  final DestinationModel destination;
  final String typeLabel;
  final List<String> imageUrls;
  final Widget? relatedSection;
  final Widget? detailsSection;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    const green = Color(0xff094f45);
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
      backgroundColor: const Color(0xfffcfaf5),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ImageHeader(
                          destination: destination,
                          imageUrls: imageUrls,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 12,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xffdfefe5),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      typeLabel.toUpperCase(),
                                      style: const TextStyle(
                                        color: green,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.2,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  if (destination.rating != null)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.star_rounded,
                                          color: Color(0xffb7771c),
                                          size: 21,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          destination.rating!.toStringAsFixed(
                                            1,
                                          ),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: green,
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                destination.name,
                                style: const TextStyle(
                                  fontSize: 27,
                                  height: 1.14,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.6,
                                  color: green,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    size: 19,
                                    color: green,
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      subtitle,
                                      style: const TextStyle(
                                        color: Color(0xff526961),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (destination.description?.trim().isNotEmpty ==
                                  true) ...[
                                const SizedBox(height: 18),
                                Text(
                                  destination.description!.trim(),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    height: 1.55,
                                    color: Color(0xff324e45),
                                  ),
                                ),
                              ],
                              if (detailsSection != null) ...[
                                const SizedBox(height: 22),
                                detailsSection!,
                              ],
                              if (relatedSection != null) ...[
                                const SizedBox(height: 24),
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
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: FilledButton.icon(
                    onPressed: onAction,
                    icon: const Icon(Icons.directions_outlined),
                    label: Text(
                      actionLabel,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: green,
                      minimumSize: const Size(double.infinity, 54),
                    ),
                  ),
                ),
              ],
            ),
          ),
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
      height: (MediaQuery.sizeOf(context).height * .34).clamp(200.0, 350.0),
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: imagePaths.isEmpty
                ? DestinationCover(widget.destination)
                : PageView.builder(
                    itemCount: imagePaths.length,
                    onPageChanged: (index) =>
                        setState(() => _activeIndex = index),
                    itemBuilder: (_, index) => DestinationCover(
                      widget.destination,
                      path: imagePaths[index],
                    ),
                  ),
          ),
          Positioned(
            top: 12,
            left: 12,
            child: _RoundIconButton(
              icon: Icons.arrow_back_rounded,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: BookmarkButton(widget.destination),
          ),
          if (imagePaths.length > 1)
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  imagePaths.length,
                  (index) => _PageDot(active: index == _activeIndex),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onPressed});
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const CircleBorder(),
    child: IconButton(tooltip: "Back", onPressed: onPressed, icon: Icon(icon)),
  );
}

class _PageDot extends StatelessWidget {
  const _PageDot({required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) => Container(
    width: active ? 20 : 7,
    height: 7,
    margin: const EdgeInsets.symmetric(horizontal: 3),
    decoration: BoxDecoration(
      color: active ? Colors.white : Colors.white54,
      borderRadius: BorderRadius.circular(5),
      boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black54)],
    ),
  );
}
