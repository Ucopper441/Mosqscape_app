import 'package:flutter/material.dart';

/// Consistent title-and-logo header used throughout the application.
class AppBrandHeader extends StatelessWidget {
  const AppBrandHeader({
    super.key,
    this.title,
    this.subtitle,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 8),
  });

  final String? title;
  final String? subtitle;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Row(
          children: [
            if (title?.trim().isNotEmpty == true)
              Expanded(
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title!,
                      style: const TextStyle(
                          color: Color(0xFF173C27),
                          fontSize: 20,
                          fontWeight: FontWeight.w800)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(subtitle!,
                        style: const TextStyle(color: Color(0xFF718076), fontSize: 13)),
                  ],
                ],
                ),
              ),
            if (title?.trim().isNotEmpty != true) const Spacer(),
            const AppLogoMark(),
          ],
        ),
      );
}

class AppLogoMark extends StatelessWidget {
  const AppLogoMark({super.key, this.height = 42});
  final double height;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/MSlogo.png',
        height: height,
        fit: BoxFit.contain,
        semanticLabel: 'Mosqscape logo',
      );
}
