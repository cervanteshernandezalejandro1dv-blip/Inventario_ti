import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'estado_simulado_screen.dart';

// Ejemplo de pantalla con error del servidor.
// Usa EstadoSimuladoScreen con el texto y el icono de este estado.
class ErrorServidorScreen extends StatelessWidget {
  const ErrorServidorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const EstadoSimuladoScreen(
      titulo: 'No pudimos completar la solicitud',
      mensaje: 'Intenta nuevamente en unos momentos',
      icono: Icons.warning_amber_rounded,
      color: rojo,
    );
  }
}
