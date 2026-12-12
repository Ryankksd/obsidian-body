import 'package:material_ui/material_ui.dart';

/// Paleta OBSIDIAN BODY.
/// Obsidiana: pretos e grafites vítreos com reflexo frio arroxeado.
/// Lava: acento incandescente, usado com moderação.
abstract final class AppColors {
  // Obsidiana — superfícies (do mais profundo ao mais elevado)
  static const Color obsidian0 = Color(0xFF08080A);
  static const Color obsidian1 = Color(0xFF121215);
  static const Color obsidian2 = Color(0xFF1C1C21);
  static const Color obsidian3 = Color(0xFF26262D);
  static const Color obsidian4 = Color(0xFF34343D);

  /// Reflexo vítreo frio (brilho de obsidiana polida).
  static const Color sheen = Color(0xFF8B7FD1);
  static const Color sheenSoft = Color(0x1F8B7FD1);

  // Lava — acento
  static const Color lava = Color(0xFFFF5F1F);
  static const Color ember = Color(0xFFFFA43A);
  static const Color magma = Color(0xFFC2360C);
  static const Color lavaGlow = Color(0x66FF5F1F);

  // Texto
  static const Color textPrimary = Color(0xFFF3F0EB);
  static const Color textSecondary = Color(0xFFA5A3B0);
  static const Color textMuted = Color(0xFF6E6C7A);

  // Estados
  static const Color success = Color(0xFF4ADE9B);
  static const Color warning = Color(0xFFFFC94D);
  static const Color danger = Color(0xFFFF4D5E);
  static const Color info = Color(0xFF6BB8FF);

  // Light (alternativo, não é a identidade principal)
  static const Color basalt0 = Color(0xFFF4F2EF);
  static const Color basalt1 = Color(0xFFFFFFFF);
  static const Color basalt2 = Color(0xFFE9E6E1);
  static const Color ink = Color(0xFF15141A);

  static const LinearGradient lavaGradient = LinearGradient(
    colors: [magma, lava, ember],
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
  );

  static const LinearGradient obsidianSurface = LinearGradient(
    colors: [Color(0xFF1E1D25), obsidian1, Color(0xFF0E0E12)],
    stops: [0, 0.55, 1],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Cores por grupo muscular (gráficos e mapa de calor usam a escala de lava).
  static const Map<String, Color> muscleColors = {
    'chest': Color(0xFFFF7A3D),
    'back': Color(0xFF8B7FD1),
    'shoulders': Color(0xFFFFB547),
    'biceps': Color(0xFF5CC8FF),
    'triceps': Color(0xFF4ADE9B),
    'forearms': Color(0xFF9AD15C),
    'quads': Color(0xFFFF4D5E),
    'hamstrings': Color(0xFFE879F9),
    'glutes': Color(0xFFF472B6),
    'calves': Color(0xFF38BDF8),
    'abs': Color(0xFFFACC15),
    'traps': Color(0xFFA78BFA),
    'lowerBack': Color(0xFF94A3B8),
    'adductors': Color(0xFFFB923C),
    'cardio': Color(0xFF2DD4BF),
  };

  /// Escala de calor (0..1) — da pedra fria até a lava.
  static Color heat(double t) {
    final v = t.clamp(0.0, 1.0);
    if (v <= 0) return obsidian3;
    if (v < 0.33) return Color.lerp(const Color(0xFF3A2A3F), magma, v / 0.33)!;
    if (v < 0.66) return Color.lerp(magma, lava, (v - 0.33) / 0.33)!;
    return Color.lerp(lava, ember, (v - 0.66) / 0.34)!;
  }
}
