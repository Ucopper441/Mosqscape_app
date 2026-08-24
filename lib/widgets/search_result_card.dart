import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/mosque_model.dart';

class SearchResultCard extends StatelessWidget {
  const SearchResultCard({
    super.key,
    required this.mosque,
    required this.onTap,
  });

  final MosqueModel mosque;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final location = mosque.city?.trim().isNotEmpty == true
        ? mosque.city!
        : 'Location details available inside';

    return Semantics(
      button: true,
      label: 'View ${mosque.name}',
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE8EEE9)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A183E26),
                  blurRadius: 18,
                  offset: Offset(0, 7),
                ),
              ],
            ),
            child: Row(
              children: [
                _MosqueImage(imageUrl: mosque.imageUrl),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 15, 12, 15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mosque.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF173C27),
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined,
                                size: 16, color: Color(0xFF7A8E7F)),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF66776C),
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: Icon(Icons.chevron_right_rounded,
                      color: Color(0xFF6E8D78)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MosqueImage extends StatelessWidget {
  const _MosqueImage({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.trim().isNotEmpty;

    return ClipRRect(
      borderRadius: const BorderRadius.horizontal(left: Radius.circular(19)),
      child: SizedBox(
        width: 100,
        height: 104,
        child: imageUrl?.startsWith('assets/') == true
            ? Image.asset(imageUrl!, fit: BoxFit.cover)
            : hasImage
                ? CachedNetworkImage(
                    imageUrl: imageUrl!,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => _fallback(),
                    errorWidget: (_, __, ___) => _fallback(),
                  )
                : _fallback(),
      ),
    );
  }

  Widget _fallback() => Container(
        color: const Color(0xFFEAF3EC),
        child: const Icon(Icons.mosque_outlined,
            size: 42, color: Color(0xFF527B60)),
      );
}
