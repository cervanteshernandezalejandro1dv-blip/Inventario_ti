import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../widgets/fade_slide_in.dart';

// Pantalla que se abre desde el enlace del correo para cambiar la contraseña.
class NuevaContrasenaScreen extends StatefulWidget {
  final VoidCallback onListo;
  final Future<RespuestaAuth> Function(String contrasena)? actualizar;

  const NuevaContrasenaScreen({
    super.key,
    required this.onListo,
    this.actualizar,
  });

  @override
  State<NuevaContrasenaScreen> createState() => _NuevaContrasenaScreenState();
}

class _NuevaContrasenaScreenState extends State<NuevaContrasenaScreen> {
  String _contrasena = '';
  String _confirmar = '';
  bool _verContrasena = false;
  bool _verConfirmacion = false;
  bool _cargando = false;
  String? _error;

  bool get _valido =>
      _contrasena.length >= 8 &&
      _confirmar.isNotEmpty &&
      _confirmar == _contrasena;

  // Guarda la nueva contraseña y cierra esa sesión.
  Future<void> _guardar() async {
    if (!_valido || _cargando) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _cargando = true;
      _error = null;
    });

    final respuesta = await (widget.actualizar ??
        AuthService.actualizarContrasena)(_contrasena);

    if (!mounted) return;

    if (!respuesta.ok) {
      setState(() {
        _cargando = false;
        _error = respuesta.mensaje;
      });
      return;
    }

    try {
      await AuthService.cerrarSesion();
    } catch (_) {
      // Si falla el cierre, igual mostramos el aviso y volvemos al inicio.
    }
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Contraseña actualizada'),
          content: const Text(
            'Ya puedes iniciar sesión con tu nueva contraseña.',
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
    widget.onListo();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva contraseña')),
      body: Container(
        decoration: const BoxDecoration(gradient: gradienteFondo),
        child: SafeArea(
          child: FadeSlideIn(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SizedBox(height: 6),
                const Text(
                  'Escribe tu nueva contraseña',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: texto,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Usa al menos ocho caracteres. Después podrás entrar con '
                  'tu correo y esta contraseña.',
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: textoSecundario,
                  ),
                ),
                const SizedBox(height: 22),
                TextField(
                  obscureText: !_verContrasena,
                  textInputAction: TextInputAction.next,
                  onChanged: (valor) {
                    setState(() {
                      _contrasena = valor;
                      _error = null;
                    });
                  },
                  decoration: InputDecoration(
                    labelText: 'Nueva contraseña',
                    prefixIcon: const Icon(Icons.lock_outline),
                    helperText: 'Mínimo ocho caracteres.',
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
                    setState(() {
                      _confirmar = valor;
                      _error = null;
                    });
                  },
                  decoration: InputDecoration(
                    labelText: 'Confirmar contraseña',
                    prefixIcon: const Icon(Icons.lock_outline),
                    errorText: _confirmar.isNotEmpty && _confirmar != _contrasena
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
                  onSubmitted: (_) => _guardar(),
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
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _valido && !_cargando ? _guardar : null,
                    child: _cargando
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Guardar contraseña'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
