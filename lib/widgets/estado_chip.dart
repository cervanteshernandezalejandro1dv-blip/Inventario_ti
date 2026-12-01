import 'package:flutter/material.dart';

import '../utils/equipo_ui.dart';

// Etiqueta de "Disponible" o "En uso".
// Cambia de color según el estado y puede ser compacta.
class EstadoChip extends StatelessWidget {
  final String estado;
  final bool compacto;

  const EstadoChip({
    super.key,
    required this.estado,
    this.compacto = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compacto ? 8 : 10,
        vertical: compacto ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: fondoPorEstado(estado),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        estado,
        style: TextStyle(
          color: colorPorEstado(estado),
          fontSize: compacto ? 10 : 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
