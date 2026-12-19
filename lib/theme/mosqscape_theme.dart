import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Exact design tokens extracted from the Mosqscape • Adaptive Home Figma file.
abstract final class MosqColors {
  static const pine = Color(0xFF0B372F);
  static const emerald = Color(0xFF095948);
  static const deepOverlay = Color(0xFF031D1B);
  static const mint = Color(0xFFBFF8DA);
  static const mintSoft = Color(0xFFE4EEE8);
  static const canvas = Color(0xFFF8F9F5);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFD6E1DB);
  static const muted = Color(0xFF45665C);
  static const amberBg = Color(0xFFF5EBDC);
  static const amberText = Color(0xFF8A5A1A);
  static const error = Color(0xFFB3261E);
  static const errorBg = Color(0xFFF9E9E7);
}

abstract final class MosqRadii {
  static const card = 20.0;
  static const banner = 22.0;
  static const sheet = 28.0;
  static const button = 30.0;
  static const search = 36.0;
  static const circle = 24.0;
}

ThemeData buildMosqscapeTheme() {
  final baseText = GoogleFonts.manropeTextTheme();
  final colorScheme = ColorScheme.fromSeed(
    seedColor: MosqColors.emerald,
    primary: MosqColors.emerald,
    onPrimary: Colors.white,
    secondary: MosqColors.mint,
    onSecondary: MosqColors.pine,
    surface: MosqColors.surface,
    onSurface: MosqColors.pine,
    surfaceContainerLowest: MosqColors.surface,
    surfaceContainerLow: MosqColors.canvas,
    surfaceContainer: MosqColors.mintSoft,
    outline: MosqColors.border,
    error: MosqColors.error,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: MosqColors.canvas,
    textTheme: baseText.apply(
      bodyColor: MosqColors.pine,
      displayColor: MosqColors.pine,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: MosqColors.canvas,
      foregroundColor: MosqColors.pine,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.manrope(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: MosqColors.pine,
        letterSpacing: -0.2,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: MosqColors.emerald,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 56),
        shape: const StadiumBorder(),
        textStyle: GoogleFonts.manrope(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: MosqColors.pine,
        side: const BorderSide(color: MosqColors.border, width: 1.2),
        backgroundColor: MosqColors.surface,
        minimumSize: const Size(0, 52),
        shape: const StadiumBorder(),
        textStyle: GoogleFonts.manrope(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MosqColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      hintStyle: GoogleFonts.manrope(
        color: MosqColors.muted,
        fontWeight: FontWeight.w500,
      ),
      labelStyle: GoogleFonts.manrope(
        color: MosqColors.muted,
        fontWeight: FontWeight.w600,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: MosqColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: MosqColors.emerald, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: MosqColors.error),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: MosqColors.pine,
      contentTextStyle: GoogleFonts.manrope(
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    cardTheme: CardThemeData(
      color: MosqColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MosqRadii.card),
        side: const BorderSide(color: MosqColors.border),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: MosqColors.surface,
      selectedColor: MosqColors.mintSoft,
      side: const BorderSide(color: MosqColors.border),
      shape: const StadiumBorder(),
      labelStyle: GoogleFonts.manrope(
        color: MosqColors.pine,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// Brand mark matching Figma component `Brand / Mosqscape`.
class MosqscapeBrandMark extends StatelessWidget {
  const MosqscapeBrandMark({
    super.key,
    this.light = true,
    this.fontSize = 22,
    this.iconSize = 28,
  });

  final bool light;
  final double fontSize;
  final double iconSize;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        Icons.mosque_outlined,
        size: iconSize,
        color: light ? MosqColors.mint : MosqColors.emerald,
      ),
      const SizedBox(width: 7),
      Text(
        'Mosqscape',
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          color: light ? Colors.white : MosqColors.pine,
        ),
      ),
    ],
  );
}

/// Circular soft-mint back button used across all Figma light screens.
class MosqBackButton extends StatelessWidget {
  const MosqBackButton({
    super.key,
    this.onPressed,
    this.dark = false,
    this.tooltip = 'Back',
  });

  final VoidCallback? onPressed;
  final bool dark;
  final String tooltip;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: dark
          ? MosqColors.pine.withValues(alpha: 0.72)
          : MosqColors.mintSoft,
      shape: CircleBorder(
        side: dark
            ? BorderSide(color: Colors.white.withValues(alpha: 0.45))
            : BorderSide.none,
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed ?? () => Navigator.of(context).maybePop(),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(
            Icons.arrow_back_rounded,
            size: 22,
            color: dark ? Colors.white : MosqColors.pine,
          ),
        ),
      ),
    ),
  );
}

/// Pill CTA button matching Figma's 60px high buttons with trailing arrow.
class MosqPillButton extends StatelessWidget {
  const MosqPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.mint = false,
    this.outlined = false,
    this.height = 58,
    this.icon = Icons.arrow_forward_rounded,
    this.leadingIcon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool mint;
  final bool outlined;
  final double height;
  final IconData? icon;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final bg = outlined
        ? MosqColors.mintSoft
        : mint
        ? MosqColors.mint
        : MosqColors.emerald;
    final fg = (outlined || mint) ? MosqColors.pine : Colors.white;
    return SizedBox(
      width: double.infinity,
      height: height,
      child: Material(
        color: onPressed == null ? bg.withValues(alpha: 0.55) : bg,
        borderRadius: BorderRadius.circular(height / 2),
        child: InkWell(
          borderRadius: BorderRadius.circular(height / 2),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Row(
              children: [
                if (leadingIcon != null) ...[
                  Icon(leadingIcon, color: fg, size: 22),
                  const SizedBox(width: 10),
                ] else
                  const SizedBox(width: 24),
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                if (icon != null)
                  Icon(icon, color: fg, size: 22)
                else
                  const SizedBox(width: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Top progress bar used in Figma onboarding (`1 / 4` .. `4 / 4`).
class MosqStepProgress extends StatelessWidget {
  const MosqStepProgress({
    super.key,
    required this.step,
    required this.total,
    this.onBack,
  });

  final int step;
  final int total;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      MosqBackButton(onPressed: onBack),
      const SizedBox(width: 14),
      Expanded(
        child: Row(
          children: List.generate(total, (i) {
            final active = i < step;
            return Expanded(
              child: Container(
                height: 4,
                margin: EdgeInsets.only(right: i == total - 1 ? 0 : 6),
                decoration: BoxDecoration(
                  color: active ? MosqColors.emerald : MosqColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }),
        ),
      ),
      const SizedBox(width: 14),
      Text(
        '$step / $total',
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: MosqColors.muted,
        ),
      ),
    ],
  );
}
