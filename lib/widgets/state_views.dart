import 'package:flutter/material.dart';
import '../theme/mosqscape_theme.dart';

/// Shared illustrated empty/permission/error screen matching Figma Sections 18–20.
class MosqStatusScaffold extends StatelessWidget {
  const MosqStatusScaffold({
    super.key,
    required this.headerTitle,
    required this.icon,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.loading = false,
  });

  final String headerTitle;
  final IconData icon;
  final String title;
  final String message;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool loading;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: MosqColors.canvas,
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        child: Column(
          children: [
            Row(
              children: [
                const MosqBackButton(),
                Expanded(
                  child: Text(
                    headerTitle,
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
            const Spacer(),
            MosqStatusIllustration(icon: icon, loading: loading),
            const SizedBox(height: 36),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 28,
                height: 1.18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                color: MosqColors.pine,
              ),
            ),
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 310),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.5,
                  fontWeight: FontWeight.w500,
                  color: MosqColors.muted,
                ),
              ),
            ),
            const Spacer(),
            MosqPillButton(
              label: primaryLabel,
              onPressed: onPrimary,
            ),
            if (secondaryLabel != null) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: onSecondary,
                style: TextButton.styleFrom(
                  foregroundColor: MosqColors.pine,
                  minimumSize: const Size(double.infinity, 48),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(secondaryLabel!),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class MosqStatusIllustration extends StatelessWidget {
  const MosqStatusIllustration({
    super.key,
    required this.icon,
    this.loading = false,
    this.size = 180,
  });

  final IconData icon;
  final bool loading;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: MosqColors.mintSoft.withValues(alpha: 0.72),
      shape: BoxShape.circle,
    ),
    alignment: Alignment.center,
    child: Container(
      width: size * 0.64,
      height: size * 0.64,
      decoration: BoxDecoration(
        color: MosqColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: MosqColors.border),
        boxShadow: [
          BoxShadow(
            color: MosqColors.pine.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: loading
          ? const SizedBox(
              width: 44,
              height: 44,
              child: CircularProgressIndicator(
                strokeWidth: 4,
                color: MosqColors.emerald,
              ),
            )
          : Icon(icon, size: size * 0.3, color: MosqColors.emerald),
    ),
  );
}

/// Reusable inline feedback view for loading, empty, and error states.
class MosqInlineState extends StatelessWidget {
  const MosqInlineState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.loading = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool loading;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MosqStatusIllustration(icon: icon, loading: loading, size: 132),
          const SizedBox(height: 22),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: MosqColors.pine,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              height: 1.48,
              color: MosqColors.muted,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 22),
            SizedBox(
              width: 240,
              child: MosqPillButton(
                label: actionLabel!,
                onPressed: onAction,
                height: 52,
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
