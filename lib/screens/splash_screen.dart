import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import 'bienvenida_screen.dart';
import 'main_shell.dart';
import 'onboarding_screen.dart';

// Pantalla de inicio que aparece mientras carga la app.
// Partes:
// - Fondo con gradiente y círculos decorativos.
// - Ilustración, título y subtítulo.
// - Spinner de carga.
// Espera 2 segundos y decide si va al onboarding, al inicio o a bienvenida.
class SplashScreen extends StatefulWidget {
  final bool introVista;
  final VoidCallback onIntroVista;

  const SplashScreen({
    super.key,
    required this.introVista,
    required this.onIntroVista,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _temporizador;

  // initState se ejecuta una vez al abrir la pantalla.
  @override
  void initState() {
    super.initState();
    // Timer espera 2 segundos y después llama a _continuar.
    _temporizador = Timer(const Duration(seconds: 2), _continuar);
  }

  // dispose cancela el timer cuando la pantalla se cierra.
  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }

  // Espero dos segundos y decido qué pantalla mostrar.
  // Espera 2 segundos y decide qué pantalla mostrar.
  Future<void> _continuar() async {
    if (!mounted) return;

    // Si es la primera vez, muestro el onboarding.
    if (!widget.introVista) {
      // pushReplacement cambia la pantalla y no deja regresar a esta.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OnboardingScreen(
            pagina: 1,
            onFinish: _irABienvenida,
          ),
        ),
      );
      return;
    }

    final sesion = Supabase.instance.client.auth.currentSession;

    if (sesion == null) {
      _irABienvenida(context);
      return;
    }

    // Hay sesión guardada: reviso que la cuenta siga autorizada.
    bool autorizado;
    try {
      autorizado = await AuthService.estaAutorizado();
    } catch (error) {
      final mensaje = AuthService.mensajeAutorizacion(error);
      await AuthService.cerrarSesion();
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('No se pudo comprobar tu cuenta'),
            content: Text(mensaje),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Entendido'),
              ),
            ],
          );
        },
      );

      if (!mounted) return;
      _irABienvenida(context);
      return;
    }

    if (!mounted) return;

    if (autorizado) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainShell()),
      );
      return;
    }

    await AuthService.cerrarSesion();
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cuenta pendiente'),
          content: const Text(
            'Tu cuenta todavía no está autorizada para ver el inventario. '
            'Pide a la persona encargada que la apruebe.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Entendido'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    _irABienvenida(context);
  }

  void _irABienvenida(BuildContext context) {
    widget.onIntroVista();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const BienvenidaScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Fondo azul con la ilustración y el spinner.
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: gradienteHeader),
        child: Stack(
          children: [
            Positioned(
              top: -90,
              right: -60,
              child: _Circulo(
                size: 250,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
            Positioned(
              bottom: -80,
              left: -50,
              child: _Circulo(
                size: 220,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.82, end: 1),
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) {
                          return Opacity(
                            opacity: value.clamp(0, 1),
                            child: Transform.scale(scale: value, child: child),
                          );
                        },
                        child: Container(
                          width: 220,
                          height: 220,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(34),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x66000000),
                                blurRadius: 40,
                                offset: Offset(0, 20),
                              ),
                            ],
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.20),
                              width: 1.5,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(32),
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
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Control interno de equipos',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 38),
                      const SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.6,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Preparando tu inventario…',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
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
