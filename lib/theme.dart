import 'package:material_ui/material_ui.dart';

/// ألوان التطبيق الخاصة (بتتغير مع الوضع الفاتح/الغامق).
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.headerGradient,
    required this.entry,
    required this.entrySoft,
    required this.exit,
    required this.exitSoft,
    required this.cardShadow,
  });

  final List<Color> headerGradient;
  final Color entry;
  final Color entrySoft;
  final Color exit;
  final Color exitSoft;
  final Color cardShadow;

  static const light = AppColors(
    headerGradient: [Color(0xFF14286B), Color(0xFF1F4FB8), Color(0xFF0E9AA7)],
    entry: Color(0xFF0E9F6E),
    entrySoft: Color(0xFFDDF6EC),
    exit: Color(0xFFF06A1D),
    exitSoft: Color(0xFFFFEADB),
    cardShadow: Color(0x1A1B2A55),
  );

  static const dark = AppColors(
    headerGradient: [Color(0xFF0B1638), Color(0xFF15327A), Color(0xFF0B6E78)],
    entry: Color(0xFF34D399),
    entrySoft: Color(0xFF103A2D),
    exit: Color(0xFFFF8A47),
    exitSoft: Color(0xFF45240F),
    cardShadow: Color(0x00000000),
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;

  @override
  AppColors copyWith({
    List<Color>? headerGradient,
    Color? entry,
    Color? entrySoft,
    Color? exit,
    Color? exitSoft,
    Color? cardShadow,
  }) =>
      AppColors(
        headerGradient: headerGradient ?? this.headerGradient,
        entry: entry ?? this.entry,
        entrySoft: entrySoft ?? this.entrySoft,
        exit: exit ?? this.exit,
        exitSoft: exitSoft ?? this.exitSoft,
        cardShadow: cardShadow ?? this.cardShadow,
      );

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      headerGradient: [
        for (var i = 0; i < headerGradient.length; i++)
          Color.lerp(headerGradient[i], other.headerGradient[i], t)!,
      ],
      entry: Color.lerp(entry, other.entry, t)!,
      entrySoft: Color.lerp(entrySoft, other.entrySoft, t)!,
      exit: Color.lerp(exit, other.exit, t)!,
      exitSoft: Color.lerp(exitSoft, other.exitSoft, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
    );
  }
}

const brandSeed = Color(0xFF1F4FB8);

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: brandSeed,
    brightness: brightness,
    primary: dark ? const Color(0xFF8DB4FF) : const Color(0xFF1F4FB8),
    secondary: dark ? const Color(0xFF5EEAD4) : const Color(0xFF0E9AA7),
    surface: dark ? const Color(0xFF0D1424) : const Color(0xFFF3F6FC),
    surfaceContainerLow: dark ? const Color(0xFF151F35) : Colors.white,
  );
  final base = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: 'Cairo',
    scaffoldBackgroundColor: scheme.surface,
  );
  final text = base.textTheme;
  return base.copyWith(
    extensions: [dark ? AppColors.dark : AppColors.light],
    textTheme: text.copyWith(
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    appBarTheme: AppBarTheme(
      centerTitle: true,
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: text.titleLarge?.copyWith(
          fontFamily: 'Cairo',
          fontWeight: FontWeight.w800,
          color: scheme.onSurface),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      margin: EdgeInsets.zero,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? const Color(0xFF111A2E) : Colors.white,
      indicatorColor: scheme.primary.withValues(alpha: .14),
      elevation: 3,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontFamily: 'Cairo',
            fontSize: 12,
            fontWeight:
                s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
            color: s.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          )),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          )),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        textStyle: const TextStyle(
            fontFamily: 'Cairo', fontWeight: FontWeight.w700, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        textStyle: const TextStyle(
            fontFamily: 'Cairo', fontWeight: FontWeight.w700, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      extendedTextStyle: const TextStyle(
          fontFamily: 'Cairo', fontWeight: FontWeight.w800, fontSize: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      labelStyle: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF151F35) : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      contentTextStyle:
          const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w600),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      showDragHandle: true,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
  );
}
