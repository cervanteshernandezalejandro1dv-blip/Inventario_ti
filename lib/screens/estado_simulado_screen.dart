import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/modo_demo.dart';

// Pantalla que simula un error o una falla de conexión.
// Partes:
// - Icono, título y mensaje.
// - Botón Reintentar con simulación.
// - Botón Volver.
class EstadoSimuladoScreen extends StatefulWidget {
  final String titulo;
  final String mensaje;
  final IconData icono;
  final Color color;

  const EstadoSimuladoScreen({
    super.key,
    required this.titulo,
    required this.mensaje,
    required this.icono,
    required this.color,
  });

  @override
  State<EstadoSimuladoScreen> createState() => _EstadoSimuladoScreenState();
}

class _EstadoSimuladoScreenState extends State<EstadoSimuladoScreen> {
  bool _reintentando = false;
  bool _finalizado = false;

  // Simulo que intento de nuevo.
  Future<void> _reintentar() async {
    if (_reintentando) {
      return;
    }

    setState(() {
      _reintentando = true;
      _finalizado = false;
    });
    await Future.delayed(const Duration(milliseconds: 900));

    if (!mounted) {
      return;
    }

    setState(() {
      _reintentando = false;
      _finalizado = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.titulo)),
      body: Container(
        decoration: const BoxDecoration(gradient: gradienteFondo),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: FadeSlideIn(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const ModoDemo(
                      texto: 'Simulación de diseño · No usa Supabase ni toca '
                          'el inventario real.',
                    ),
                    const SizedBox(height: 28),
                    Container(
                      width: 108,
                      height: 108,
                      decoration: BoxDecoration(
                        color: widget.color.withValues(alpha: 0.11),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.color.withValues(alpha: 0.18),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: widget.color.withValues(alpha: 0.18),
                            blurRadius: 28,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Icon(
                        widget.icono,
                        color: widget.color,
                        size: 52,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      widget.titulo,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: texto,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.mensaje,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: textoSecundario,
                      ),
                    ),
                    if (_finalizado) ...[
                      const SizedBox(height: 22),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: verdeFondo,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: verde.withValues(alpha: 0.18),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.check_circle, color: verde, size: 20),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Simulación finalizada',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: verde,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 26),
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: gradienteBoton,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: sombraBoton,
                      ),
                      child: FilledButton(
                        onPressed: _reintentando ? null : _reintentar,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _reintentando
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Reintentar'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _reintentando
                            ? null
                            : () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Volver'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
