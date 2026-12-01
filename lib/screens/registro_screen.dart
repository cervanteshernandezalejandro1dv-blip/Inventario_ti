import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../utils/validaciones.dart';
import '../widgets/modo_demo.dart';

// Pantalla para crear una cuenta (queda pendiente de autorización).
// Partes:
// - Campos de nombre, correo y contraseñas.
// - Checkbox de términos.
// - Botón Crear cuenta y diálogos de aviso.
class RegistroScreen extends StatefulWidget {
  // Se puede cambiar en las pruebas para no llamar a Supabase.
  final Future<RespuestaAuth> Function({
    required String nombre,
    required String correo,
    required String contrasena,
  })? registrar;

  const RegistroScreen({super.key, this.registrar});

  @override
  State<RegistroScreen> createState() => _RegistroScreenState();
}

class _RegistroScreenState extends State<RegistroScreen> {
  String _nombre = '';
  String _correo = '';
  String _contrasena = '';
  String _confirmar = '';

  bool _aceptaTerminos = false;
  bool _verContrasena = false;
  bool _verConfirmacion = false;
  bool _cargando = false;
  String? _error;

  // Aquí se evalúa que el nombre no esté vacío.
  bool get _nombreOk => _nombre.trim().isNotEmpty;
  // Aquí se evalúa la validación del correo.
  bool get _correoOk => correoValido(_correo);
  // Aquí se evalúa que la contraseña tenga al menos 8 caracteres.
  bool get _contrasenaOk => _contrasena.length >= 8;
  // Aquí se evalúa que las dos contraseñas sean iguales.
  bool get _confirmacionOk =>
      _confirmar.isNotEmpty && _confirmar == _contrasena;
  // Aquí se juntan todas las validaciones y los términos aceptados.
  bool get _valido =>
      _nombreOk &&
      _correoOk &&
      _contrasenaOk &&
      _confirmacionOk &&
      _aceptaTerminos;

  // Aquí se evalúa si ya se puede mandar; si sí, creo la cuenta en Supabase.
  // Crea la cuenta real; queda pendiente de autorización.
  Future<void> _crearCuenta() async {
    if (!_valido || _cargando) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _cargando = true;
      _error = null;
    });

    final respuesta = await (widget.registrar ?? AuthService.registrar)(
      nombre: _nombre,
      correo: _correo,
      contrasena: _contrasena,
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

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Solicitud de cuenta'),
          content: Text(respuesta.mensaje),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Volver al login'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    Navigator.pop(context);
  }

  void _mostrarTerminos() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Términos de uso'),
          content: const Text(
            'Al crear una cuenta aceptas usar la aplicación solo para '
            'consultar y administrar el inventario de la organización. '
            'La cuenta quedará pendiente hasta que una persona encargada '
            'la autorice.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Entendido'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final nombreInvalido = _nombre.isNotEmpty && !_nombreOk;
    // Aquí se decide si el campo del correo se marca con error.
    final correoInvalido = _correo.isNotEmpty && !_correoOk;
    final contrasenaInvalida = _contrasena.isNotEmpty && !_contrasenaOk;
    final confirmacionInvalida = _confirmar.isNotEmpty && !_confirmacionOk;

    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const ModoDemo(
              texto: 'Cuenta real en Supabase · Queda pendiente de autorización.',
            ),
            const SizedBox(height: 20),
            // Datos de la cuenta.
            TextField(
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              onChanged: (valor) {
                setState(() => _nombre = valor);
              },
              decoration: InputDecoration(
                labelText: 'Nombre completo',
                prefixIcon: const Icon(Icons.person_outline),
                errorText: nombreInvalido
                    ? 'Escribe tu nombre completo.'
                    : null,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              onChanged: (valor) {
                setState(() => _correo = valor);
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
            // Contraseñas.
            TextField(
              obscureText: !_verContrasena,
              textInputAction: TextInputAction.next,
              onChanged: (valor) {
                setState(() => _contrasena = valor);
              },
              decoration: InputDecoration(
                labelText: 'Contraseña',
                prefixIcon: const Icon(Icons.lock_outline),
                helperText: 'Mínimo ocho caracteres.',
                errorText: contrasenaInvalida
                    ? 'Usa al menos ocho caracteres.'
                    : null,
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
                    setState(() => _verContrasena = !_verContrasena);
                  },
                  icon: Icon(
                    _verContrasena
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              obscureText: !_verConfirmacion,
              textInputAction: TextInputAction.done,
              onChanged: (valor) {
                setState(() => _confirmar = valor);
              },
              decoration: InputDecoration(
                labelText: 'Confirmar',
                prefixIcon: const Icon(Icons.lock_outline),
                errorText: confirmacionInvalida
                    ? 'Las contraseñas no coinciden.'
                    : null,
                suffixIcon: IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  tooltip: _verConfirmacion
                      ? 'Ocultar contraseña'
                      : 'Mostrar contraseña',
                  onPressed: () {
                    setState(() => _verConfirmacion = !_verConfirmacion);
                  },
                  icon: Icon(
                    _verConfirmacion
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Términos y botón de crear cuenta.
            Row(
              children: [
                Checkbox(
                  value: _aceptaTerminos,
                  onChanged: (valor) {
                    setState(() => _aceptaTerminos = valor ?? false);
                  },
                ),
                const Expanded(
                  child: Text(
                    'Acepto los términos',
                    style: TextStyle(fontSize: 13, color: texto),
                  ),
                ),
                TextButton(
                  onPressed: _mostrarTerminos,
                  child: const Text('Ver términos'),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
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
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _valido && !_cargando ? _crearCuenta : null,
                child: _cargando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Crear cuenta'),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Ya tengo cuenta'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
