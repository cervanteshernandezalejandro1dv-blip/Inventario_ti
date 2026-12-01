import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../utils/validaciones.dart';
import '../widgets/modo_demo.dart';

// Pantalla para recuperar la contraseña (simulada).
// Partes:
// - Campo de correo con validación.
// - Botón Enviar enlace.
// - Mensaje de confirmación y botón para volver.
class RecuperarScreen extends StatefulWidget {
  final Future<RespuestaAuth> Function(String correo)? enviar;

  const RecuperarScreen({super.key, this.enviar});

  @override
  State<RecuperarScreen> createState() => _RecuperarScreenState();
}

class _RecuperarScreenState extends State<RecuperarScreen> {
  String _correo = '';
  bool _cargando = false;
  bool _enviado = false;
  String? _mensaje;
  String? _error;

  // Aquí se evalúa la validación del correo.
  bool get _correoOk => correoValido(_correo);

  // Aquí se revisa si el correo está bien antes de mandarlo a Supabase.
  // Pide a Supabase el correo de recuperación.
  Future<void> _enviar() async {
    if (!_correoOk || _cargando) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _cargando = true;
      _enviado = false;
      _error = null;
      _mensaje = null;
    });

    final respuesta = await (widget.enviar ?? AuthService.enviarRecuperacion)(
      _correo,
    );

    if (!mounted) return;

    setState(() {
      _cargando = false;
      _enviado = respuesta.ok;
      _mensaje = respuesta.ok ? respuesta.mensaje : null;
      _error = respuesta.ok ? null : respuesta.mensaje;
    });
  }

  @override
  Widget build(BuildContext context) {
    final correoInvalido = _correo.isNotEmpty && !_correoOk;

    return Scaffold(
      appBar: AppBar(title: const Text('Recuperar contraseña')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 6),
            const Text(
              'Recupera tu contraseña',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: texto,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Escribe el correo de tu cuenta y te enviaremos un enlace para '
              'cambiar la contraseña.',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.4,
                color: textoSecundario,
              ),
            ),
            const SizedBox(height: 18),
            const ModoDemo(
              texto: 'Se enviará un correo real · Revisa también la carpeta de spam.',
            ),
            const SizedBox(height: 20),
            TextField(
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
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
              onSubmitted: (_) => _enviar(),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _correoOk && !_cargando ? _enviar : null,
                child: _cargando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Enviar enlace'),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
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
                    const Icon(Icons.error_outline, color: rojo, size: 18),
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
            if (_enviado) ...[
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: azulClaro,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.mark_email_read_outlined,
                      color: azul,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _mensaje ??
                                'Si el correo está registrado, recibirás un '
                                    'enlace para cambiar tu contraseña.',
                            style: const TextStyle(
                              fontSize: 12.5,
                              height: 1.45,
                              color: azulOscuro,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'El enlace abre la pantalla para escribir la nueva contraseña.',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: textoSecundario,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Volver al login'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
