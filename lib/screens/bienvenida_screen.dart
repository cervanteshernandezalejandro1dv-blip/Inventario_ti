import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/fade_slide_in.dart';
import 'login_screen.dart';
import 'main_shell.dart';

// Pantalla de bienvenida con el botón para entrar.
// Partes:
// - Círculos decorativos.
// - Ilustración, título y subtítulo.
// - Botón Entrar y aviso de acceso con cuenta.
class BienvenidaScreen extends StatelessWidget {
  const BienvenidaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: gradienteFondo),
        child: Stack(
          children: [
            Positioned(
              top: -90,
              right: -70,
              child: _Circulo(
                size: 230,
                color: azulClaro.withValues(alpha: 0.9),
              ),
            ),
            Positioned(
              bottom: 40,
              left: -80,
              child: _Circulo(
                size: 200,
                color: moradoFondo.withValues(alpha: 0.8),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Spacer(),
                    FadeSlideIn(
                      duration: const Duration(milliseconds: 700),
                      child: Container(
                        width: 300,
                        height: 300,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(38),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x330B2A6B),
                              blurRadius: 38,
                              offset: Offset(0, 20),
                            ),
                          ],
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.8),
                            width: 1.5,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(36),
                          child: Image.asset(
                            'assets/images/bienvenida_hero.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'Inventario TI',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: texto,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Control interno de equipos',
                      style: TextStyle(
                        fontSize: 16,
                        color: textoSecundario,
                      ),
                    ),
                    const Spacer(),
                    // Al entrar abro el login y, si todo sale bien, el inventario.
                    _BotonGradiente(
                      texto: 'Entrar',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LoginScreen(
                              onLogin: (loginContext) {
                                Navigator.of(loginContext).pushAndRemoveUntil(
                                  MaterialPageRoute(
                                    builder: (_) => const MainShell(),
                                  ),
                                  (route) => false,
                                );
                              },
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Acceso con cuenta · Inventario en Supabase',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: textoSecundario,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Circulo extends StatelessWidget {
  final double size;
  final Color color;

  const _Circulo({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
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
