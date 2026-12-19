import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../controllers/app_locale.dart';
import '../theme/mosqscape_theme.dart';

/// Matches Figma Sec 16 • Check certification (`26:308`).
class HalalCheckScreen extends StatelessWidget {
  const HalalCheckScreen({super.key, this.placeName});
  final String? placeName;

  static final _jakimUri = Uri.parse('https://www.halal.gov.my/v4/');

  @override
  Widget build(BuildContext context) {
    final l = LocaleScope.of(context);
    return Scaffold(
      backgroundColor: MosqColors.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const MosqBackButton(),
                  Expanded(
                    child: Text(
                      l.tr('Halal verification', 'Semakan halal'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: MosqColors.pine,
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: MosqColors.amberBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  l.tr('Not JAKIM-verified in app', 'Belum disahkan JAKIM'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: MosqColors.amberText,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                placeName == null
                    ? l.tr(
                        'Check official halal certification',
                        'Semak pensijilan halal rasmi',
                      )
                    : placeName!,
                style: const TextStyle(
                  fontSize: 28,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                  color: MosqColors.pine,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l.tr(
                  'Mosqscape cannot confirm live halal certification status for sample or unverified food listings. Always verify directly with the official JAKIM Malaysia Halal Portal or check for a displayed certificate at the premises.',
                  'Mosqscape tidak dapat mengesahkan status pensijilan halal semasa bagi senarai contoh atau belum disahkan. Sentiasa semak terus di Portal Rasmi Halal JAKIM Malaysia atau sijil yang dipamerkan di premis.',
                ),
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.55,
                  color: MosqColors.muted,
                ),
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: MosqColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: MosqColors.border),
                ),
                child: Column(
                  children: [
                    _CheckRow(
                      icon: Icons.verified_user_outlined,
                      title: l.tr('Official JAKIM portal', 'Portal rasmi JAKIM'),
                      subtitle: 'halal.gov.my',
                    ),
                    const Divider(height: 24, color: MosqColors.border),
                    _CheckRow(
                      icon: Icons.storefront_outlined,
                      title: l.tr('At the restaurant', 'Di premis makanan'),
                      subtitle: l.tr(
                        'Look for an active Malaysia Halal certificate.',
                        'Semak sijil Halal Malaysia yang masih sah.',
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              MosqPillButton(
                label: l.tr('Check with JAKIM', 'Semak dengan JAKIM'),
                icon: Icons.open_in_new_rounded,
                onPressed: () => launchUrl(
                  _jakimUri,
                  mode: LaunchMode.externalApplication,
                ),
              ),
              const SizedBox(height: 10),
              MosqPillButton(
                label: l.tr('Back to Mosqscape', 'Kembali ke Mosqscape'),
                outlined: true,
                icon: null,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          color: MosqColors.mintSoft,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: MosqColors.emerald, size: 22),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: MosqColors.pine,
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 14,
                color: MosqColors.muted,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
