import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// Tarjeta translúcida reutilizable (estilo Liquid Glass).
// Caja de cristal con desenfoque para el diseño Liquid Glass.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radio;
  final Color? color;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radio = 22,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final contenido = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? cristal,
        borderRadius: BorderRadius.circular(radio),
        border: Border.all(color: bordeCristal),
        boxShadow: sombraSuave,
      ),
      child: child,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: onTap == null
            ? contenido
            : InkWell(
                borderRadius: BorderRadius.circular(radio),
                onTap: onTap,
                child: contenido,
              ),
      ),
    );
  }
}

// Fondo degradado lavanda, azul y rosa para todas las pantallas.
// Fondo degradado que comparten las pantallas.
class GlassBackground extends StatelessWidget {
  final Widget child;

  const GlassBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: gradienteFondo),
      child: child,
    );
  }
}
