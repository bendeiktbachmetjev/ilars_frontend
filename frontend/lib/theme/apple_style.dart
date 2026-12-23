import 'package:flutter/material.dart';

import '../widgets/fitted_text.dart';

/// The look of the whole app: colors, text styles and the shared theme.
///
/// The idea is one thing at a time. Screens are a light paper tone with flat
/// white cards (no shadows, no frames); one violet marks what can be tapped
/// or is chosen; the brand gradient is kept for the iLARS wordmark. Every
/// text color below reads at 4.5:1 or better on [surface], [card] and
/// [accentWash].
class AppleStyle {
  AppleStyle._();

  // ---- Surfaces -----------------------------------------------------------
  /// Main app background. All top-level surfaces (scaffold, app bar, nav
  /// bar, screen bodies) use this tone so there are no visible "white vs
  /// grey" seams between chrome and content.
  static const Color surface = Color(0xFFF5F5FA);

  /// Card fill. Cards are told from [surface] by tone alone.
  static const Color card = Colors.white;

  /// Fill of what can be tapped or typed into: text fields, unchosen
  /// answers, plus and minus, the track of a switch.
  static const Color controlFill = Color(0xFFEAE8F4);

  /// Hairline dividers.
  static const Color track = Color(0xFFE7E6F0);

  /// Outlines that must stay visible (radio marks, checkboxes): 3:1.
  static const Color outline = Color(0xFF8E8BA3);

  // ---- Text ---------------------------------------------------------------
  static const Color primaryText = Color(0xFF1B1830);
  static const Color secondaryText = Color(0xFF67647C);

  // ---- Semantic colors ----------------------------------------------------
  static const Color success = Color(0xFF2E9E68);
  static const Color warning = Color(0xFFE0952F);
  static const Color destructive = Color(0xFFD9483E);

  /// Darker shades of the semantic colors, readable as text on their own
  /// light tint.
  static const Color successText = Color(0xFF1E7A4C);
  static const Color warningText = Color(0xFF9A5B00);
  static const Color destructiveText = Color(0xFFC2362D);

  // ---- Brand / accent -----------------------------------------------------
  /// Brand gradient endpoints (the iLARS wordmark, the exercise figures).
  static const Color gradientStart = Color(0xFF3A8DFF);
  static const Color gradientEnd = Color(0xFF8F5CFF);

  /// The one color of actions and choices.
  static const Color accent = Color(0xFF5A47E0);

  /// Light tint of [accent]: a chosen answer, a note, an icon's backing.
  static const Color accentWash = Color(0xFFEFEDFD);

  /// Softer [accent], 3:1 on [card]: the days of the diary's chart around the
  /// chosen one.
  static const Color accentSoft = Color(0xFF9487EE);

  /// Light tint of [success]: what is done.
  static const Color successWash = Color(0xFFE2F1EA);

  /// The warm side of the app icon. Only the step bars of the diary use it; the
  /// darker shade is the bar of the chosen day.
  static const Color steps = Color(0xFFEF9A6B);
  static const Color stepsShown = Color(0xFFBF5722);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [gradientStart, gradientEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ---- Text styles --------------------------------------------------------
  /// Headlines and large numbers wear the typeface of the store pictures;
  /// everything that is read, not glanced at, stays in the phone's own font.
  static const String _brandFont = 'Nunito';

  static const TextStyle headline = TextStyle(
    fontFamily: _brandFont,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    height: 1.15,
    letterSpacing: -0.2,
    color: primaryText,
  );

  /// Title of a section or a card.
  static const TextStyle title = TextStyle(
    fontFamily: _brandFont,
    fontSize: 20,
    fontWeight: FontWeight.w800,
    height: 1.25,
    letterSpacing: 0,
    color: primaryText,
  );

  /// A value the patient chose or measured.
  static const TextStyle number = TextStyle(
    fontFamily: _brandFont,
    fontSize: 21,
    fontWeight: FontWeight.w800,
    height: 1.2,
    letterSpacing: 0,
    color: primaryText,
  );

  /// A question, or the name of a list row.
  static const TextStyle label = TextStyle(
    fontSize: 16.5,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0,
    color: primaryText,
  );

  static const TextStyle body = TextStyle(
    fontSize: 16,
    height: 1.4,
    letterSpacing: 0,
    color: primaryText,
  );

  /// Longer explanations under a title.
  static const TextStyle detail = TextStyle(
    fontSize: 15,
    height: 1.45,
    letterSpacing: 0,
    color: secondaryText,
  );

  /// Short remarks and captions.
  static const TextStyle note = TextStyle(
    fontSize: 14,
    height: 1.4,
    letterSpacing: 0,
    color: secondaryText,
  );

  // ---- Shapes -------------------------------------------------------------
  /// Content never grows wider than this, so lines stay readable on an iPad.
  static const double maxContentWidth = 640;

  static BoxDecoration cardDecoration({Color? color, double radius = 22}) {
    return BoxDecoration(
      color: color ?? card,
      borderRadius: BorderRadius.circular(radius),
    );
  }

  // ---- Inputs -------------------------------------------------------------
  /// Rounded filled text field with an accent focus ring.
  static InputDecoration appleInputDecoration([String? hint]) {
    return InputDecoration(
      hint: hint == null
          ? null
          : FittedText(
              hint,
              style: body.copyWith(color: secondaryText),
              oneLine: true,
            ),
      filled: true,
      fillColor: controlFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: accent, width: 1.6),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  // ---- Theme --------------------------------------------------------------
  static ThemeData theme() {
    final ThemeData base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: accent).copyWith(
        primary: accent,
        onPrimary: Colors.white,
        surface: surface,
        onSurface: primaryText,
        onSurfaceVariant: secondaryText,
        error: destructiveText,
        outline: outline,
        outlineVariant: track,
      ),
      scaffoldBackgroundColor: surface,
      // Material's own styles are widely spaced; a phone's system font is not.
      textTheme: TextTheme(
        bodyLarge: body,
        bodyMedium: note.copyWith(color: primaryText),
        labelLarge: label.copyWith(fontSize: 16),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: primaryText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: title.copyWith(fontSize: 18),
      ),
      dividerTheme: const DividerThemeData(
        color: track,
        thickness: 1,
        space: 1,
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: const BorderSide(color: outline, width: 1.8),
      ),
    );
    // Dialogs and messages take a style as it is, so theirs must name the
    // phone's font: the theme has added it.
    final TextStyle bodyLarge = base.textTheme.bodyLarge!;
    return base.copyWith(
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: title,
        contentTextStyle: bodyLarge.copyWith(color: secondaryText),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: primaryText,
        contentTextStyle: bodyLarge.copyWith(fontSize: 15, color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
