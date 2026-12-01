import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'estado_simulado_screen.dart';

// Ejemplo de pantalla sin conexión.
// Usa EstadoSimuladoScreen con el texto y el icono de este estado.
class SinConexionScreen extends StatelessWidget {
  const SinConexionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const EstadoSimuladoScreen(
      titulo: 'Sin conexión',
      mensaje: 'Revisa tu conexión e intenta nuevamente',
      icono: Icons.wifi_off_rounded,
      color: naranja,
    );
  }
}
