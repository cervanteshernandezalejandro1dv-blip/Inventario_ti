import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/modo_demo.dart';
import 'error_servidor_screen.dart';
import 'sin_conexion_screen.dart';

// Menú para ver los estados de ejemplo.
// Partes:
// - Aviso de que son simulaciones de diseño.
// - Accesos a Sin conexión y Error de servidor.
class EstadosDemoScreen extends StatelessWidget {
  const EstadosDemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Estados de ejemplo')),
      body: Container(
        decoration: const BoxDecoration(gradient: gradienteFondo),
        child: SafeArea(
          child: FadeSlideIn(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const ModoDemo(
                  texto: 'Estados de ejemplo · No usan Supabase ni cambian '
                      'el inventario real.',
                ),
                const SizedBox(height: 18),
                _EstadoAcceso(
                  titulo: 'Sin conexión',
                  subtitulo: 'Revisa cómo se vería la app sin red.',
                  icono: Icons.wifi_off_rounded,
                  color: naranja,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SinConexionScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                _EstadoAcceso(
                  titulo: 'Error de servidor',
                  subtitulo: 'Revisa cómo se vería una falla de la solicitud.',
                  icono: Icons.warning_amber_rounded,
                  color: rojo,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ErrorServidorScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EstadoAcceso extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final IconData icono;
  final Color color;
  final VoidCallback onTap;

  const _EstadoAcceso({
    required this.titulo,
    required this.subtitulo,
    required this.icono,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shadowColor: const Color(0x140B2A6B),
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: borde),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 8,
        ),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withValues(alpha: 0.16),
                Colors.white,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icono, color: color, size: 23),
        ),
        title: Text(
          titulo,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: texto,
          ),
        ),
        subtitle: Text(
          subtitulo,
          style: const TextStyle(fontSize: 11, color: textoSecundario),
        ),
        trailing: const Icon(
          Icons.chevron_right,
          color: textoSecundario,
          size: 20,
        ),
      ),
    );
  }
}
