import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/fade_slide_in.dart';

// Dos pantallas que explican de qué trata la app.
// Partes:
// - Fila superior con el logo y Omitir.
// - Ilustración, título y descripción.
// - Puntos de página y botón Siguiente/Comenzar.
class OnboardingScreen extends StatelessWidget {
  final int pagina;
  final void Function(BuildContext context) onFinish;

  const OnboardingScreen({
    super.key,
    required this.pagina,
    required this.onFinish,
  });

  bool get _primera => pagina == 1;

  // Paso a la segunda página.
  void _siguiente(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OnboardingScreen(
          pagina: 2,
          onFinish: onFinish,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titulo = _primera
        ? 'Consulta tus equipos'
        : 'Mantén tu inventario organizado';
    final descripcion = _primera
        ? 'Revisa su información, sede y estado desde un solo lugar.'
        : 'Identifica equipos y consulta sus movimientos.';
    final imagen = _primera
        ? 'assets/images/onboarding_equipos.png'
        : 'assets/images/onboarding_organizacion.png';

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: gradienteFondo),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // En pantallas pequeñas hago la imagen más chica.
              final imageSize = constraints.maxHeight < 700 ? 210.0 : 250.0;
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - 30),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        // Fila superior: logo y botón Omitir.
                        Row(
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        Colors.white.withValues(alpha: 0.82),
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: sombraSuave,
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.inventory_2,
                                        color: azul,
                                        size: 17,
                                      ),
                                      SizedBox(width: 7),
                                      Flexible(
                                        child: Text(
                                          'Inventario TI',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: azul,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => onFinish(context),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                minimumSize: const Size(0, 40),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text('Omitir'),
                            ),
                          ],
                        ),
                        const Spacer(),
                        // Ilustración de la página.
                        FadeSlideIn(
                          child: Container(
                            width: imageSize,
                            height: imageSize,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(36),
                              boxShadow: sombraSuave,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.9),
                                width: 1.5,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(28),
                              child: Image.asset(
                                imagen,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        FadeSlideIn(
                          duration: const Duration(milliseconds: 650),
                          child: Text(
                            titulo,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 25,
                              height: 1.14,
                              fontWeight: FontWeight.w800,
                              color: texto,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        FadeSlideIn(
                          duration: const Duration(milliseconds: 700),
                          child: Text(
                            descripcion,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.45,
                              color: textoSecundario,
                            ),
                          ),
                        ),
                        const Spacer(),
                        // Puntos de página.
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _Punto(activo: _primera),
                            const SizedBox(width: 8),
                            _Punto(activo: !_primera),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Botón para avanzar o terminar.
                        _BotonGradiente(
                          texto: _primera ? 'Siguiente' : 'Comenzar',
                          onPressed: _primera
                              ? () => _siguiente(context)
                              : () => onFinish(context),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Punto extends StatelessWidget {
  final bool activo;

  const _Punto({required this.activo});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      width: activo ? 26 : 9,
      height: 9,
      decoration: BoxDecoration(
        color: activo ? azul : const Color(0xFFCBD5E1),
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }
}

class _BotonGradiente extends StatelessWidget {
  final String texto;
  final VoidCallback onPressed;

  const _BotonGradiente({
    required this.texto,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: gradienteBoton,
        borderRadius: BorderRadius.circular(14),
        boxShadow: sombraBoton,
      ),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(texto),
      ),
    );
  }
}
