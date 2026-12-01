import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/nueva_contrasena_screen.dart';
import 'screens/splash_screen.dart';
import 'theme/app_colors.dart';

// Punto de entrada: conexión, preferencias y arranque.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Si el enlace del correo trae type=recovery, abrimos el cambio de contraseña.
  final recuperacion = Uri.base.fragment.contains('type=recovery') ||
      Uri.base.queryParameters['type'] == 'recovery';

  await Supabase.initialize(
    url: 'https://luhulxicfjkljrbsbzzq.supabase.co',
    publishableKey: 'sb_publishable_dsyNcAuHd6-FO5AW8qICAA_LAtvehZV',
  );

  final prefs = await SharedPreferences.getInstance();
  final introVista = prefs.getBool('intro_vista') ?? false;

  runApp(
    MiAppInventario(
      introVista: introVista,
      recuperacion: recuperacion,
    ),
  );
}

// Comandos que uso seguido:
// setState -> vuelve a dibujar la pantalla con los datos nuevos.
// initState -> se ejecuta una vez al abrir la pantalla.
// mounted -> revisa que la pantalla siga abierta.
// Navigator.push -> abre otra pantalla encima de la actual.

class MiAppInventario extends StatefulWidget {
  const MiAppInventario({
    super.key,
    this.introVista = false,
    this.recuperacion = false,
  });

  final bool introVista;
  final bool recuperacion;

  @override
  State<MiAppInventario> createState() => _MiAppInventarioState();
}

class _MiAppInventarioState extends State<MiAppInventario> {
  late bool _introVista = widget.introVista;
  late bool _recuperacion = widget.recuperacion;
  late final StreamSubscription<AuthState> _suscripcion;

  @override
  // Escucha si el usuario llega desde el enlace de recuperación.
  void initState() {
    super.initState();

    _suscripcion = Supabase.instance.client.auth.onAuthStateChange.listen(
      (estado) {
        if (estado.event == AuthChangeEvent.passwordRecovery && mounted) {
          setState(() => _recuperacion = true);
        }
      },
    );
  }

  @override
  void dispose() {
    _suscripcion.cancel();
    super.dispose();
  }

  // Aquí se guarda que ya vio la introducción.
  // Guarda que ya vio el onboarding.
  Future<void> _marcarIntroVista() async {
    if (!mounted) return;
    setState(() => _introVista = true);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('intro_vista', true);
  }

  @override
  // Tema general y decisión entre Splash o nueva contraseña.
  Widget build(BuildContext context) {
    // Tema general: colores, botones y barra de navegación.
    final scheme = ColorScheme.fromSeed(
      seedColor: azul,
    ).copyWith(primary: azul, secondary: azulOscuro);

    return MaterialApp(
      title: 'Inventario TI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: fondo,
        appBarTheme: const AppBarTheme(
          backgroundColor: azul,
          foregroundColor: Colors.white,
          elevation: 0,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: borde),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: borde),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: azul, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: rojo),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: rojo, width: 1.5),
          ),
          labelStyle: const TextStyle(color: textoSecundario),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: azul,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: azul,
            minimumSize: const Size(0, 48),
            side: const BorderSide(color: azul),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: azul,
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: azulClaro,
          elevation: 2,
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            return TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: states.contains(WidgetState.selected)
                  ? azul
                  : textoSecundario,
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            return IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? azul
                  : textoSecundario,
            );
          }),
        ),
      ),
      home: _recuperacion
          ? NuevaContrasenaScreen(
              onListo: () => setState(() => _recuperacion = false),
            )
          : SplashScreen(
              introVista: _introVista,
              onIntroVista: _marcarIntroVista,
            ),
    );
  }
}
