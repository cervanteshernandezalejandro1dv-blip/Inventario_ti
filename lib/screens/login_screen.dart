import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../utils/validaciones.dart';
import '../widgets/glass_card.dart';
import 'recuperar_screen.dart';
import 'registro_screen.dart';

typedef OnLogin = void Function(BuildContext context);

// Login con tarjeta de cristal sobre el degradado lavanda/rosa.
class LoginScreen extends StatefulWidget {
  final OnLogin onLogin;
  final Future<RespuestaAuth> Function(String correo, String contrasena)?
      autenticar;

  const LoginScreen({
    super.key,
    required this.onLogin,
    this.autenticar,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String _correo = '';
  String _contrasena = '';
  bool _verContrasena = false;
  bool _cargando = false;
  String? _error;

  bool get _correoOk => correoValido(_correo);
  bool get _valido => _correoOk && _contrasena.isNotEmpty;

  // Llama a Supabase Auth y solo navega si la cuenta está autorizada.
  Future<void> _entrar() async {
    if (!_valido || _cargando) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _cargando = true;
      _error = null;
    });

    final respuesta = await (widget.autenticar ?? AuthService.autenticar)(
      _correo,
      _contrasena,
    );

    if (!mounted) return;

    if (!respuesta.ok) {
      setState(() {
        _cargando = false;
        _error = respuesta.mensaje;
      });
      return;
    }

    setState(() => _cargando = false);
    widget.onLogin(context);
  }

  @override
  Widget build(BuildContext context) {
    final correoInvalido = _correo.isNotEmpty && !_correoOk;

    return Scaffold(
      appBar: AppBar(title: const Text('Iniciar sesión')),
      body: GlassBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
            children: [
              GlassCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Bienvenido',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: texto,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Ingresa con tu cuenta para consultar el inventario.',
                      style: TextStyle(
                        fontSize: 13,
                        color: textoSecundario,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      onChanged: (valor) {
                        setState(() {
                          _correo = valor;
                          _error = null;
                        });
                      },
                      decoration: InputDecoration(
                        labelText: 'Correo',
                        prefixIcon: const Icon(Icons.mail_outline),
                        errorText: correoInvalido
                            ? 'Escribe un correo válido.'
                            : null,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      obscureText: !_verContrasena,
                      textInputAction: TextInputAction.done,
                      onChanged: (valor) {
                        setState(() {
                          _contrasena = valor;
                          _error = null;
                        });
                      },
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          tooltip: _verContrasena
                              ? 'Ocultar contraseña'
                              : 'Mostrar contraseña',
                          onPressed: () {
                            setState(
                              () => _verContrasena = !_verContrasena,
                            );
                          },
                          icon: Icon(
                            _verContrasena
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                      onSubmitted: (_) => _entrar(),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: rojo,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  height: 1.4,
                                  color: rojo,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: gradienteBoton,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: sombraBoton,
                        ),
                        child: FilledButton(
                          onPressed: _valido && !_cargando ? _entrar : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _cargando
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Iniciar sesión'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const RecuperarScreen(),
                            ),
                          );
                        },
                        child: const Text('Recuperar contraseña'),
                      ),
                    ),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      children: [
                        const Text(
                          '¿No tienes cuenta?',
                          style: TextStyle(
                            color: textoSecundario,
                            fontSize: 12.5,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const RegistroScreen(),
                              ),
                            );
                          },
                          child: const Text('Crear cuenta'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Acceso con Supabase · Solo cuentas autorizadas',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  color: textoSecundario,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
