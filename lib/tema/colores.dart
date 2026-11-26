// Sistema de diseño de Tanextli: los mismos colores --tx-* de styles/tema.css (claro y oscuro).
import 'package:flutter/material.dart';

class Tx {
  static const verde900 = Color(0xFF0F2E22);
  static const verde800 = Color(0xFF1A4533);
  static const verde700 = Color(0xFF1F5C41);
  static const verde600 = Color(0xFF2B7A56);
  static const verde500 = Color(0xFF3A9A6C);
  static const verde400 = Color(0xFF5CC489);
  static const naranja500 = Color(0xFFF08C2B);
  static const morado500 = Color(0xFF7C5CD6);
  static const azul500 = Color(0xFF2F80D1);
  static const rojo500 = Color(0xFFD64545);
  static const radio = 16.0;
  static const radioL = 24.0;
}

@immutable
class TxColores extends ThemeExtension<TxColores> {
  const TxColores({
    required this.oscuro,
    required this.fondo,
    required this.fondo2,
    required this.superficie,
    required this.borde,
    required this.texto,
    required this.textoSuave,
    required this.textoTenue,
    required this.primario,
    required this.sobrePrimario,
    required this.verde100,
    required this.verde200,
    required this.naranja100,
    required this.rojo100,
  });

  final bool oscuro;
  final Color fondo;
  final Color fondo2;
  final Color superficie;
  final Color borde;
  final Color texto;
  final Color textoSuave;
  final Color textoTenue;
  final Color primario;
  final Color sobrePrimario;
  final Color verde100;
  final Color verde200;
  final Color naranja100;
  final Color rojo100;

  static const claro = TxColores(
    oscuro: false,
    fondo: Color(0xFFF6FAF4),
    fondo2: Color(0xFFFFFFFF),
    superficie: Color(0xC7FFFFFF),
    borde: Color(0x1F1F5C41),
    texto: Color(0xFF15291F),
    textoSuave: Color(0xFF4D6559),
    textoTenue: Color(0xFF7C9086),
    primario: Tx.verde700,
    sobrePrimario: Color(0xFFFFFFFF),
    verde100: Color(0xFFE6F7EC),
    verde200: Color(0xFFC8EFD6),
    naranja100: Color(0xFFFDEBD6),
    rojo100: Color(0xFFFBE3E3),
  );

  static const noche = TxColores(
    oscuro: true,
    fondo: Color(0xFF0C1712),
    fondo2: Color(0xFF12211A),
    superficie: Color(0xC714241C),
    borde: Color(0x248CDCB4),
    texto: Color(0xFFE7F5EC),
    textoSuave: Color(0xFFA9C4B5),
    textoTenue: Color(0xFF7D988A),
    primario: Tx.verde400,
    sobrePrimario: Color(0xFF0C1712),
    verde100: Color(0x245CC489),
    verde200: Color(0x4D5CC489),
    naranja100: Color(0x29F08C2B),
    rojo100: Color(0x2ED64545),
  );

  @override
  TxColores copyWith() => this;

  @override
  TxColores lerp(covariant TxColores? other, double t) => other == null || t < 0.5 ? this : other;

  // Color de cada categoría: el tono y el color de su texto (menu.css: .categoria-morado, ...)
  Color colorCategoria(String color) => switch (color) {
        'morado' => Tx.morado500,
        'azul' => Tx.azul500,
        'naranja' => Tx.naranja500,
        _ => oscuro ? Tx.verde500 : Tx.verde600,
      };

  Color textoCategoria(String color) => switch (color) {
        'morado' => oscuro ? const Color(0xFFB9A5F5) : const Color(0xFF5B3FB5),
        'azul' => oscuro ? const Color(0xFF8FC0F2) : const Color(0xFF1C63C4),
        'naranja' => oscuro ? const Color(0xFFF5B06B) : const Color(0xFFB8520A),
        _ => oscuro ? Tx.verde400 : Tx.verde700,
      };
}

extension ContextoTx on BuildContext {
  TxColores get tx => Theme.of(this).extension<TxColores>()!;
}

ThemeData construirTema(TxColores c) {
  final esquema = ColorScheme.fromSeed(
    seedColor: Tx.verde700,
    brightness: c.oscuro ? Brightness.dark : Brightness.light,
  ).copyWith(primary: c.primario, onPrimary: c.sobrePrimario, surface: c.fondo2, onSurface: c.texto);

  OutlineInputBorder borde(Color color, [double ancho = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: ancho),
      );

  final base = ThemeData(useMaterial3: true, colorScheme: esquema, brightness: esquema.brightness);
  return base.copyWith(
    scaffoldBackgroundColor: c.fondo,
    extensions: [c],
    textTheme: base.textTheme.apply(bodyColor: c.texto, displayColor: c.texto),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.fondo2,
      hintStyle: TextStyle(color: c.textoTenue),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: borde(c.borde),
      enabledBorder: borde(c.borde),
      focusedBorder: borde(c.primario, 2),
      errorBorder: borde(Tx.rojo500),
      prefixIconColor: c.textoTenue,
      suffixIconColor: c.textoTenue,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.primario,
        foregroundColor: c.sobrePrimario,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.texto,
        side: BorderSide(color: c.borde),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
