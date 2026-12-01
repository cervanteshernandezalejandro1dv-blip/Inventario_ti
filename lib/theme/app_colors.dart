import 'package:flutter/material.dart';

// Paleta Liquid Glass: lavanda, azul y rosa suave.
const Color azul = Color(0xFF3B4CC0);
const Color azulOscuro = Color(0xFF26307A);
const Color azulProfundo = Color(0xFF1E1B4B);
const Color azulClaro = Color(0xFFE8EEFF);
const Color violeta = Color(0xFF7C3AED);
const Color rosa = Color(0xFFDB2777);
const Color fondo = Color(0xFFF6F1FF);
const Color borde = Color(0xFFE2E8F0);
const Color texto = Color(0xFF14142B);
const Color textoSecundario = Color(0xFF5B5B7A);

const Color verde = Color(0xFF15803D);
const Color verdeFondo = Color(0xFFDCFCE7);
const Color naranja = Color(0xFFC2410C);
const Color naranjaFondo = Color(0xFFFFEDD5);
const Color rojo = Color(0xFFB91C1C);
const Color morado = Color(0xFF7C3AED);
const Color moradoFondo = Color(0xFFF3E8FF);

const Color cristal = Color(0x8CFFFFFF);
const Color cristalFuerte = Color(0xBFFFFFFF);
const Color bordeCristal = Color(0xCCFFFFFF);

const LinearGradient gradienteHeader = LinearGradient(
  colors: [Color(0xFF312E81), Color(0xFF4F46E5), Color(0xFFDB2777)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient gradienteBoton = LinearGradient(
  colors: [Color(0xFF4F46E5), Color(0xFF9333EA), Color(0xFFEC4899)],
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
);

const LinearGradient gradienteFondo = LinearGradient(
  colors: [
    Color(0xFFF3E8FF),
    Color(0xFFE0F2FE),
    Color(0xFFFCE7F3),
  ],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient gradienteTarjeta = LinearGradient(
  colors: [Color(0xD9FFFFFF), Color(0x99FFFFFF)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const List<BoxShadow> sombraSuave = [
  BoxShadow(
    color: Color(0x1A312E81),
    blurRadius: 24,
    offset: Offset(0, 10),
  ),
];

const List<BoxShadow> sombraBoton = [
  BoxShadow(
    color: Color(0x334F46E5),
    blurRadius: 18,
    offset: Offset(0, 8),
  ),
];
