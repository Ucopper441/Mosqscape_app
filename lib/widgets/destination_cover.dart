import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../models/destination_model.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';

class DestinationCover extends StatelessWidget {
  const DestinationCover(this.destination, {super.key, this.path});
  final DestinationModel destination;
  final String? path;

  @override
  Widget build(BuildContext context) {
    final d = destination;
    final url =
        (path ??
                d.imageUrl ??
                (d is MosqueModel ? d.imageUrls.firstOrNull : null))
            ?.trim();
    if (url == null || url.isEmpty) return _art();
    if (url.startsWith('assets/')) {
      return Image.asset(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _art(),
      );
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      placeholder: (_, _) => _art(),
      errorWidget: (_, _, _) => _art(),
    );
  }

  Widget _art() {
    final d = destination;
    final icon = d is MosqueModel
        ? Icons.mosque_rounded
        : switch ((d as PlaceModel).category?.toLowerCase()) {
            'nature' || 'park' => Icons.forest_rounded,
            'museum' || 'heritage' => Icons.account_balance_rounded,
            'beach' || 'jetty' => Icons.sailing_rounded,
            'market' || 'craft centre' => Icons.storefront_rounded,
            'food' || 'food and local products' => Icons.restaurant_rounded,
            'landmark' => Icons.location_city_rounded,
            _ => Icons.landscape_rounded,
          };
    return LayoutBuilder(
      builder: (_, bounds) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xffdcece2), Color(0xff9bcaba)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _Hills()),
            Align(
              alignment: const Alignment(0, .05),
              child: Icon(
                icon,
                color: const Color(0xff125148),
                size: bounds.biggest.shortestSide * .43,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hills extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawCircle(
      Offset(w * .67, h * .34),
      size.shortestSide * .14,
      Paint()..color = const Color(0xffffe2a4),
    );
    for (final flip in [false, true]) {
      canvas.save();
      if (flip) {
        canvas.translate(w, h * .09);
        canvas.scale(-1, 1);
      }
      canvas.drawPath(
        Path()
          ..moveTo(0, h * .46)
          ..cubicTo(w * .35, h * .46, w * .5, h * 1.1, w, h * .56)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        Paint()
          ..color = flip ? const Color(0xff438777) : const Color(0xff74ad96),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Hills oldDelegate) => false;
}
