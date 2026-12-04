import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// ── Design Tokens (exact colors as provided) ─────────────────────────────────
class FD {
  FD._();

  // Primary
  static const Color primary     = Color(0xFF20BFAE);
  static const Color primaryDark = Color(0xFF168F83);

  // Backgrounds
  static const Color background = Color(0xFFFFFFFF);
  static const Color softMint   = Color(0xFFE2F7F3);
  static const Color iceBlue    = Color(0xFFEAF3FF);
  static const Color lightGrey  = Color(0xFFF4F6F8);

  // Text
  static const Color heading       = Color(0xFF183247);
  static const Color secondaryText = Color(0xFF7A8995);

  // Borders
  static const Color border = Color(0xFFE5EAEE);

  // Status
  static const Color success = Color(0xFF22A06B);
  static const Color offer   = Color(0xFFFFB45C);
  static const Color error   = Color(0xFFE05252);

  // ── Convenience aliases used across the codebase ───────────────────────────
  static const Color bg         = background;
  static const Color bgCard     = background;
  static const Color bgElevated = lightGrey;
  static const Color bgInput    = lightGrey;
  static const Color bgMuted    = lightGrey;    // kept for compat

  static const Color textPrimary   = heading;
  static const Color textSecondary = secondaryText;
  static const Color textMuted     = secondaryText;
  static const Color textLight     = Color(0xFFB0BEC5);

  static const Color violet  = primary;      // map old accent to primary teal
  static const Color cyan    = primary;
  static const Color teal    = primary;
  static const Color green   = success;
  static const Color orange  = offer;
  static const Color pink    = Color(0xFFF06292);
  static const Color info    = Color(0xFF2979FF);
  static const Color warning = offer;

  static const Color borderGlass = Color(0xFFE5EAEE);

  // ── Gradients ──────────────────────────────────────────────────────────────
  static const LinearGradient primaryGrad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF20BFAE), Color(0xFF168F83)],
  );

  static const LinearGradient heroGrad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF20BFAE), Color(0xFF2979FF)],
  );

  static const LinearGradient sellGrad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF20BFAE), Color(0xFF168F83)],
  );

  static const LinearGradient buyGrad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2979FF), Color(0xFF20BFAE)],
  );

  static const LinearGradient repairGrad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF22A06B), Color(0xFF20BFAE)],
  );

  static const LinearGradient cardGrad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFFFF), Color(0xFFF4F6F8)],
  );

  // ── Shadow helpers ─────────────────────────────────────────────────────────
  static List<BoxShadow> get glowViolet => [
    BoxShadow(
        color: primary.withOpacity(0.18),
        blurRadius: 16,
        spreadRadius: -4,
        offset: const Offset(0, 4)),
  ];
  static List<BoxShadow> get glowCyan => glowViolet;
  static List<BoxShadow> get glowGreen => [
    BoxShadow(
        color: success.withOpacity(0.18),
        blurRadius: 16,
        spreadRadius: -4,
        offset: const Offset(0, 4)),
  ];
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
        color: const Color(0xFF183247).withOpacity(0.08),
        blurRadius: 16,
        offset: const Offset(0, 4)),
  ];

  // ── Glass decoration ───────────────────────────────────────────────────────
  static BoxDecoration glassDeco({
    double radius = 16,
    Color? borderColor,
    List<Color>? gradColors,
  }) =>
      BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: background,
        border: Border.all(color: borderColor ?? border),
        boxShadow: cardShadow,
      );
}

/// ── Theme ──────────────────────────────────────────────────────────────────
class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme => _build();

  static ThemeData _build() {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: FD.lightGrey,
      colorScheme: ColorScheme.fromSeed(
        seedColor: FD.primary,
        primary: FD.primary,
        secondary: FD.primaryDark,
        surface: FD.background,
        error: FD.error,
        onPrimary: Colors.white,
        onSurface: FD.heading,
        brightness: Brightness.light,
      ),
      textTheme: _textTheme(base.textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: FD.background,
        foregroundColor: FD.heading,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          systemNavigationBarColor: Color(0xFFF4F6F8),
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        titleTextStyle: GoogleFonts.poppins(
          color: FD.heading,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: const IconThemeData(color: FD.heading),
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: FD.background,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: FD.border, width: 1),
        ),
        margin: EdgeInsets.zero,
        shadowColor: const Color(0xFF183247),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return FD.border;
            return FD.primary; // solid primary teal by default
          }),
          foregroundColor: WidgetStateProperty.all(Colors.white),
          elevation: WidgetStateProperty.all(0),
          minimumSize:
              WidgetStateProperty.all(const Size(double.infinity, 52)),
          padding: WidgetStateProperty.all(
              const EdgeInsets.symmetric(horizontal: 24, vertical: 14)),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          overlayColor:
              WidgetStateProperty.all(Colors.white.withOpacity(0.15)),
          textStyle: WidgetStateProperty.all(
            GoogleFonts.poppins(
                fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: FD.primary,
          side: const BorderSide(color: FD.primary, width: 1.5),
          minimumSize: const Size(double.infinity, 52),
          padding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.poppins(
              fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: FD.primary,
          textStyle: GoogleFonts.poppins(
              fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: FD.lightGrey,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FD.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FD.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FD.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: FD.error),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: GoogleFonts.poppins(
            color: FD.secondaryText, fontSize: 14),
        labelStyle: GoogleFonts.poppins(
            color: FD.secondaryText, fontSize: 14),
        prefixIconColor: FD.secondaryText,
        suffixIconColor: FD.secondaryText,
      ),
      dividerTheme: const DividerThemeData(
          color: FD.border, thickness: 1, space: 0),
      chipTheme: ChipThemeData(
        backgroundColor: FD.lightGrey,
        selectedColor: FD.softMint,
        labelStyle: GoogleFonts.poppins(
            fontSize: 12, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10)),
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        side: const BorderSide(color: FD.border),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: FD.heading,
        contentTextStyle: GoogleFonts.poppins(
            fontSize: 13, color: Colors.white),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: FD.background,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: FD.primary,
        linearTrackColor: FD.softMint,
      ),
    );
  }

  static TextTheme _textTheme(TextTheme base) {
    return base.copyWith(
      displayLarge: GoogleFonts.poppins(
          fontSize: 36,
          fontWeight: FontWeight.w800,
          color: FD.heading),
      displayMedium: GoogleFonts.poppins(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          color: FD.heading),
      headlineLarge: GoogleFonts.poppins(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: FD.heading),
      headlineMedium: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: FD.heading),
      headlineSmall: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: FD.heading),
      titleLarge: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: FD.heading),
      titleMedium: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: FD.heading),
      titleSmall: GoogleFonts.poppins(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: FD.secondaryText),
      bodyLarge: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: FD.heading),
      bodyMedium: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: FD.heading),
      bodySmall: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: FD.secondaryText),
      labelLarge: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: FD.heading),
      labelSmall: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: FD.secondaryText),
    );
  }
}

// Keep FC alias for backward compat
class FC extends FD {
  FC._() : super._();
}
