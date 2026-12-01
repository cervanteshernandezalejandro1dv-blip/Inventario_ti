import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Respuesta sencilla para mostrar un mensaje en las pantallas.
class RespuestaAuth {
  final bool ok;
  final String mensaje;

  const RespuestaAuth.exito(this.mensaje) : ok = true;
  const RespuestaAuth.error(this.mensaje) : ok = false;
}

// Aquí van las operaciones de Supabase Auth.
class AuthService {
  static SupabaseClient get _cliente => Supabase.instance.client;

  // Inicia sesión y revisa que la cuenta esté autorizada.
  // Revisa correo/contraseña y que la cuenta esté autorizada.
  static Future<RespuestaAuth> autenticar(
    String correo,
    String contrasena,
  ) async {
    try {
      await _cliente.auth.signInWithPassword(
        email: correo.trim(),
        password: contrasena,
      );
    } on AuthException catch (error) {
      return RespuestaAuth.error(_mensajeAuth(error));
    } catch (_) {
      return const RespuestaAuth.error(
        'No se pudo iniciar sesión. Revisa tu conexión e inténtalo de nuevo.',
      );
    }

    bool autorizado;
    try {
      autorizado = await estaAutorizado();
    } catch (error) {
      await _cliente.auth.signOut();
      return RespuestaAuth.error(mensajeAutorizacion(error));
    }

    if (!autorizado) {
      await _cliente.auth.signOut();
      return const RespuestaAuth.error(
        'Tu cuenta está pendiente de autorización. '
        'Pide a la persona encargada que la apruebe.',
      );
    }

    return const RespuestaAuth.exito('Sesión iniciada.');
  }

  // Consulta la tabla de autorización del usuario actual.
  // Consulta usuarios_autorizados para el usuario actual.
  static Future<bool> estaAutorizado() async {
    final usuario = _cliente.auth.currentUser;
    if (usuario == null) return false;

    final datos = await _cliente
        .from('usuarios_autorizados')
        .select('autorizado')
        .eq('user_id', usuario.id)
        .maybeSingle();

    return datos?['autorizado'] == true;
  }

  // Crea la cuenta en Supabase Auth; todavía queda pendiente de autorización.
  // Crea la cuenta; queda pendiente hasta que la autoricen.
  static Future<RespuestaAuth> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
  }) async {
    try {
      final respuesta = await _cliente.auth.signUp(
        email: correo.trim(),
        password: contrasena,
        data: {'nombre': nombre.trim()},
      );

      // Si Supabase ya abrió sesión, la cerramos para que no entre sin aprobar.
      if (respuesta.session != null) {
        await _cliente.auth.signOut();
      }

      final requiereConfirmar = respuesta.user?.emailConfirmedAt == null;
      return RespuestaAuth.exito(
        requiereConfirmar
            ? 'Cuenta creada. Revisa tu correo para confirmarla y espera la '
                'autorización de la persona encargada.'
            : 'Cuenta creada. Espera la autorización de la persona encargada '
                'antes de iniciar sesión.',
      );
    } on AuthException catch (error) {
      return RespuestaAuth.error(_mensajeAuth(error));
    } catch (_) {
      return const RespuestaAuth.error(
        'No se pudo crear la cuenta. Revisa tu conexión e inténtalo de nuevo.',
      );
    }
  }

  // Envía el correo de recuperación con el enlace de regreso a la app.
  // Manda el correo con el enlace de recuperación.
  static Future<RespuestaAuth> enviarRecuperacion(String correo) async {
    try {
      await _cliente.auth.resetPasswordForEmail(
        correo.trim(),
        redirectTo: _enlaceRecuperacion(),
      );
      return const RespuestaAuth.exito(
        'Si el correo está registrado, recibirás un enlace para cambiar tu '
        'contraseña. Revisa también la carpeta de spam.',
      );
    } on AuthException catch (error) {
      return RespuestaAuth.error(_mensajeAuth(error));
    } catch (_) {
      return const RespuestaAuth.error(
        'No se pudo enviar el correo. Revisa tu conexión e inténtalo de nuevo.',
      );
    }
  }

  // Guarda la nueva contraseña cuando la persona abre el enlace del correo.
  // Guarda la contraseña nueva desde el enlace del correo.
  static Future<RespuestaAuth> actualizarContrasena(String contrasena) async {
    try {
      await _cliente.auth.updateUser(
        UserAttributes(password: contrasena),
      );
      return const RespuestaAuth.exito('Contraseña actualizada.');
    } on AuthException catch (error) {
      return RespuestaAuth.error(_mensajeAuth(error));
    } catch (_) {
      return const RespuestaAuth.error(
        'No se pudo cambiar la contraseña. Abre de nuevo el enlace del correo.',
      );
    }
  }

  // Cierra la sesión de Supabase.
  static Future<void> cerrarSesion() async {
    await _cliente.auth.signOut();
  }

  // Mensaje cuando no se puede consultar la tabla de autorización.
  // Explica si falló por permisos o por conexión.
  static String mensajeAutorizacion(Object error) {
    if (error is PostgrestException) {
      if (error.code == '42501' ||
          error.message.toLowerCase().contains('permission denied')) {
        return 'No se pudo comprobar tu autorización porque faltan permisos '
            'en Supabase. Pide que se ejecute el SQL de la práctica.';
      }
      return 'No se pudo comprobar tu autorización. Inténtalo de nuevo.';
    }
    return 'No se pudo comprobar tu autorización. Revisa tu conexión.';
  }

  // Nombre que se muestra en Inicio. Sale del perfil autorizado.
  // Busca el nombre del perfil autorizado.
  static Future<String> nombreActual() async {
    final usuario = _cliente.auth.currentUser;
    if (usuario == null) return '';

    try {
      final perfil = await _cliente
          .from('usuarios_autorizados')
          .select('nombre')
          .eq('user_id', usuario.id)
          .maybeSingle();

      final nombrePerfil = perfil?['nombre'] as String?;
      if (nombrePerfil != null && nombrePerfil.trim().isNotEmpty) {
        return nombrePerfil.trim();
      }
    } catch (_) {
      // Si falla, uso el nombre de la metadata o el correo.
    }

    final nombre = usuario.userMetadata?['nombre'] as String?;
    if (nombre != null && nombre.trim().isNotEmpty) return nombre.trim();
    return usuario.email?.split('@').first ?? '';
  }

  // En web se regresa a la misma página; en celular se usa un esquema propio.
  static String _enlaceRecuperacion() {
    if (kIsWeb) return Uri.base.origin;
    return 'io.supabase.inventario://login-callback';
  }

  static String _mensajeAuth(AuthException error) {
    final texto = error.message.toLowerCase();

    if (texto.contains('invalid login credentials') ||
        texto.contains('invalid credentials')) {
      return 'Correo o contraseña incorrectos.';
    }
    if (texto.contains('email not confirmed')) {
      return 'Primero confirma tu correo desde el enlace que te enviamos.';
    }
    if (texto.contains('user already registered')) {
      return 'Ya existe una cuenta con ese correo.';
    }
    if (texto.contains('password should be') ||
        texto.contains('password is too short')) {
      return 'La contraseña es demasiado corta. Usa al menos 8 caracteres.';
    }
    if (texto.contains('rate limit') || texto.contains('too many')) {
      return 'Se hicieron muchos intentos. Espera un momento y vuelve a probar.';
    }
    if (texto.contains('network') || texto.contains('socket')) {
      return 'No hay conexión con el servidor. Revisa tu internet.';
    }
    return 'No se pudo completar la operación. Inténtalo de nuevo.';
  }
}
