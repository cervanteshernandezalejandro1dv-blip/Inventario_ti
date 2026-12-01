import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// Aquí elijo iconos y colores según la categoría, el estado o el movimiento.

// Elijo el icono según la categoría del equipo.
IconData iconoPorCategoria(String categoria) {
  return switch (categoria) {
    'CPU' => Icons.computer,
    'Monitor' => Icons.monitor,
    'Teclado' => Icons.keyboard,
    'Impresora' => Icons.print,
    'Laptop' => Icons.laptop_mac,
    'Celular' => Icons.smartphone,
    _ => Icons.devices,
  };
}

// Verde si está disponible y naranja si está en uso.
Color colorPorEstado(String estado) {
  return switch (estado) {
    'Disponible' => verde,
    'En uso' => naranja,
    'En mantenimiento' => const Color(0xFFB45309),
    'Baja' => rojo,
    _ => textoSecundario,
  };
}

Color fondoPorEstado(String estado) {
  return switch (estado) {
    'Disponible' => verdeFondo,
    'En uso' => naranjaFondo,
    'En mantenimiento' => const Color(0xFFFEF3C7),
    'Baja' => const Color(0xFFFEE2E2),
    _ => const Color(0xFFF1F5F9),
  };
}

// Flechas distintas para entrada, salida, traslado, asignación, etc.
Color colorPorTipoMovimiento(String tipo) {
  return switch (tipo) {
    'Entrada' => verde,
    'Salida' => naranja,
    'Traslado' => morado,
    'Asignación' => azul,
    'Devolución' => const Color(0xFF0F766E),
    'Baja' => rojo,
    _ => textoSecundario,
  };
}

IconData iconoPorTipoMovimiento(String tipo) {
  return switch (tipo) {
    'Entrada' => Icons.arrow_downward,
    'Salida' => Icons.arrow_upward,
    'Traslado' => Icons.swap_horiz,
    'Asignación' => Icons.person_add_alt_1,
    'Devolución' => Icons.assignment_return,
    'Baja' => Icons.remove_circle_outline,
    _ => Icons.swap_vert,
  };
}
