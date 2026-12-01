import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/articulo.dart';
import '../models/catalogo.dart';
import '../models/equipo.dart';
import '../models/movimiento.dart';

// Consultas y operaciones del inventario en Supabase.
class InventarioService {
  static SupabaseClient get _cliente => Supabase.instance.client;

  static const String _camposEquipo =
      'id, codigo, nombre, marca, modelo, numero_serie, estado, observaciones, '
      'categoria_id, ubicacion_id, responsable_id, fecha_registro, '
      'categorias(nombre), ubicaciones(nombre, sedes(nombre)), '
      'responsables(nombre)';

  static const String _camposArticulo =
      'id, codigo, nombre, marca, modelo, unidad_medida, descripcion, '
      'categoria_id, fecha_registro, categorias(nombre)';

  static const String _camposExistencia =
      'id, articulo_id, ubicacion_id, cantidad, stock_minimo, '
      'articulos(codigo, nombre, unidad_medida), '
      'ubicaciones(nombre, sedes(nombre))';

  static const String _camposMovimiento =
      'id, equipo_id, articulo_id, codigo_referencia, nombre_referencia, '
      'tipo, cantidad, ubicacion_origen_id, ubicacion_destino_id, '
      'responsable_origen_id, responsable_destino_id, usuario_id, '
      'observaciones, fecha';

  // ---------- Lectura ----------

  // Trae equipos con categoría, ubicación/sede y responsable.
  static Future<List<Equipo>> cargarEquipos() async {
    final datos = await _cliente
        .from('equipos')
        .select(_camposEquipo)
        .order('codigo');

    return datos.map((json) => Equipo.fromJson(json)).toList();
  }

  // Trae un equipo por id para refrescar el detalle.
  static Future<Equipo> obtenerEquipo(int id) async {
    final datos = await _cliente
        .from('equipos')
        .select(_camposEquipo)
        .eq('id', id)
        .single();

    return Equipo.fromJson(datos);
  }

  // Trae el catálogo de artículos.
  static Future<List<Articulo>> cargarArticulos() async {
    final datos = await _cliente
        .from('articulos')
        .select(_camposArticulo)
        .order('codigo');

    return datos.map((json) => Articulo.fromJson(json)).toList();
  }

  static Future<Articulo> obtenerArticulo(int id) async {
    final datos = await _cliente
        .from('articulos')
        .select(_camposArticulo)
        .eq('id', id)
        .single();

    return Articulo.fromJson(datos);
  }

  // Trae el stock de todos los artículos por ubicación.
  static Future<List<Existencia>> cargarExistencias() async {
    final datos = await _cliente
        .from('existencias')
        .select(_camposExistencia)
        .order('id');

    return datos.map((json) => Existencia.fromJson(json)).toList();
  }

  // Trae solo el stock de un artículo.
  static Future<List<Existencia>> cargarExistenciasArticulo(
    int articuloId,
  ) async {
    final datos = await _cliente
        .from('existencias')
        .select(_camposExistencia)
        .eq('articulo_id', articuloId)
        .order('ubicacion_id');

    return datos.map((json) => Existencia.fromJson(json)).toList();
  }

  // Catálogos que se usan en los selectores.
  static Future<List<Categoria>> cargarCategorias() async {
    final datos = await _cliente
        .from('categorias')
        .select('id, nombre, descripcion')
        .order('nombre');

    return datos.map((json) => Categoria.fromJson(json)).toList();
  }

  // Sedes para los filtros y formularios.
  static Future<List<Sede>> cargarSedes() async {
    final datos = await _cliente
        .from('sedes')
        .select('id, nombre, direccion')
        .order('nombre');

    return datos.map((json) => Sede.fromJson(json)).toList();
  }

  // Ubicaciones con el nombre de su sede.
  static Future<List<Ubicacion>> cargarUbicaciones() async {
    final datos = await _cliente
        .from('ubicaciones')
        .select('id, sede_id, nombre, descripcion, sedes(nombre)')
        .order('nombre');

    return datos.map((json) => Ubicacion.fromJson(json)).toList();
  }

  // Responsables posibles para asignar equipos.
  static Future<List<Responsable>> cargarResponsables() async {
    final datos = await _cliente
        .from('responsables')
        .select('id, numero_empleado, nombre, departamento, correo')
        .order('nombre');

    return datos.map((json) => Responsable.fromJson(json)).toList();
  }

  // Trae el historial y cambia IDs por nombres.
  static Future<List<Movimiento>> cargarMovimientos({
    Map<int, String> ubicaciones = const {},
    Map<int, String> responsables = const {},
  }) async {
    final datos = await _cliente
        .from('movimientos')
        .select(_camposMovimiento)
        .order('fecha', ascending: false);

    return datos
        .map(
          (json) => Movimiento.fromJson(
            json,
            ubicaciones: ubicaciones,
            responsables: responsables,
          ),
        )
        .toList();
  }

  // ---------- Equipos ----------

  // RPC: guarda el equipo y su movimiento de Entrada.
  static Future<int> crearEquipo({
    required String codigo,
    required String nombre,
    required String marca,
    required String modelo,
    String? numeroSerie,
    required String estado,
    required int categoriaId,
    required int ubicacionId,
    int? responsableId,
    String? observaciones,
  }) async {
    final resultado = await _cliente.rpc(
      'crear_equipo',
      params: {
        'p_codigo': codigo,
        'p_nombre': nombre,
        'p_marca': marca,
        'p_modelo': modelo,
        'p_numero_serie': numeroSerie,
        'p_estado': estado,
        'p_categoria_id': categoriaId,
        'p_ubicacion_id': ubicacionId,
        'p_responsable_id': responsableId,
        'p_observaciones': observaciones,
      },
    );

    if (resultado is num) return resultado.toInt();
    if (resultado is List && resultado.isNotEmpty) {
      return (resultado.first as num).toInt();
    }
    throw Exception('La base no devolvió el id del equipo.');
  }

  // RPC: actualiza y registra traslado/asignación/devolución/baja.
  static Future<void> actualizarEquipo({
    required int id,
    required String codigo,
    required String nombre,
    required String marca,
    required String modelo,
    String? numeroSerie,
    required String estado,
    required int categoriaId,
    required int ubicacionId,
    int? responsableId,
    String? observaciones,
  }) async {
    await _cliente.rpc(
      'actualizar_equipo',
      params: {
        'p_id': id,
        'p_codigo': codigo,
        'p_nombre': nombre,
        'p_marca': marca,
        'p_modelo': modelo,
        'p_numero_serie': numeroSerie,
        'p_estado': estado,
        'p_categoria_id': categoriaId,
        'p_ubicacion_id': ubicacionId,
        'p_responsable_id': responsableId,
        'p_observaciones': observaciones,
      },
    );
  }

  // RPC: borra el equipo y conserva el historial.
  static Future<void> eliminarEquipo(int id) async {
    await _cliente.rpc('eliminar_equipo', params: {'p_id': id});
  }

  // RPC: asigna responsable y ubicación, y crea el movimiento.
  static Future<void> asignarEquipo({
    required int equipoId,
    required int responsableId,
    required int ubicacionId,
    String? observaciones,
  }) async {
    await _cliente.rpc(
      'asignar_equipo',
      params: {
        'p_equipo_id': equipoId,
        'p_responsable_id': responsableId,
        'p_ubicacion_id': ubicacionId,
        'p_observaciones': observaciones,
      },
    );
  }

  // RPC: libera al responsable y deja el equipo Disponible.
  static Future<void> devolverEquipo({
    required int equipoId,
    String? observaciones,
  }) async {
    await _cliente.rpc(
      'devolver_equipo',
      params: {
        'p_equipo_id': equipoId,
        'p_observaciones': observaciones,
      },
    );
  }

  // RPC: cambia la ubicación y crea el Traslado.
  static Future<void> trasladarEquipo({
    required int equipoId,
    required int ubicacionId,
    String? observaciones,
  }) async {
    await _cliente.rpc(
      'trasladar_equipo',
      params: {
        'p_equipo_id': equipoId,
        'p_ubicacion_id': ubicacionId,
        'p_observaciones': observaciones,
      },
    );
  }

  // RPC: marca el equipo como Baja sin borrar el historial.
  static Future<void> darBajaEquipo({
    required int equipoId,
    String? observaciones,
  }) async {
    await _cliente.rpc(
      'dar_baja_equipo',
      params: {
        'p_equipo_id': equipoId,
        'p_observaciones': observaciones,
      },
    );
  }

  // ---------- Artículos ----------

  // Inserta un artículo directamente en su tabla.
  static Future<int> crearArticulo({
    required String codigo,
    required String nombre,
    required int categoriaId,
    required String marca,
    required String modelo,
    required String unidadMedida,
    String? descripcion,
  }) async {
    final datos = await _cliente
        .from('articulos')
        .insert({
          'codigo': codigo,
          'nombre': nombre,
          'categoria_id': categoriaId,
          'marca': marca,
          'modelo': modelo,
          'unidad_medida': unidadMedida,
          'descripcion': descripcion,
        })
        .select('id')
        .single();

    return (datos['id'] as num).toInt();
  }

  // Actualiza los datos del artículo.
  static Future<void> actualizarArticulo({
    required int id,
    required String codigo,
    required String nombre,
    required int categoriaId,
    required String marca,
    required String modelo,
    required String unidadMedida,
    String? descripcion,
  }) async {
    await _cliente.from('articulos').update({
      'codigo': codigo,
      'nombre': nombre,
      'categoria_id': categoriaId,
      'marca': marca,
      'modelo': modelo,
      'unidad_medida': unidadMedida,
      'descripcion': descripcion,
    }).eq('id', id);
  }

  // No deja borrar si todavía tiene existencias o historial.
  static Future<void> eliminarArticulo(int id) async {
    // No se borran existencias ni historial automáticamente.
    final existencias = await _cliente
        .from('existencias')
        .select('id')
        .eq('articulo_id', id)
        .limit(1);

    if (existencias.isNotEmpty) {
      throw Exception(
        'No se puede eliminar: el artículo todavía tiene existencias. '
        'Primero deja la cantidad en cero o conserva el historial.',
      );
    }

    final movimientos = await _cliente
        .from('movimientos')
        .select('id')
        .eq('articulo_id', id)
        .limit(1);

    if (movimientos.isNotEmpty) {
      throw Exception(
        'No se puede eliminar: el artículo tiene movimientos en el historial.',
      );
    }

    await _cliente.from('articulos').delete().eq('id', id);
  }

  // ---------- Existencias (RPC transaccionales) ----------

  // RPC: suma stock y registra la Entrada.
  static Future<void> entradaArticulo({
    required int articuloId,
    required int ubicacionId,
    required int cantidad,
    required int stockMinimo,
    String? observaciones,
  }) async {
    await _cliente.rpc(
      'registrar_entrada_articulo',
      params: {
        'p_articulo_id': articuloId,
        'p_ubicacion_id': ubicacionId,
        'p_cantidad': cantidad,
        'p_stock_minimo': stockMinimo,
        'p_observaciones': observaciones,
      },
    );
  }

  // RPC: resta stock y registra la Salida.
  static Future<void> salidaArticulo({
    required int articuloId,
    required int ubicacionId,
    required int cantidad,
    String? observaciones,
  }) async {
    await _cliente.rpc(
      'registrar_salida_articulo',
      params: {
        'p_articulo_id': articuloId,
        'p_ubicacion_id': ubicacionId,
        'p_cantidad': cantidad,
        'p_observaciones': observaciones,
      },
    );
  }

  // RPC: resta en origen, suma en destino y registra Traslado.
  static Future<void> trasladoArticulo({
    required int articuloId,
    required int origenId,
    required int destinoId,
    required int cantidad,
    String? observaciones,
  }) async {
    await _cliente.rpc(
      'registrar_traslado_articulo',
      params: {
        'p_articulo_id': articuloId,
        'p_origen_id': origenId,
        'p_destino_id': destinoId,
        'p_cantidad': cantidad,
        'p_observaciones': observaciones,
      },
    );
  }

  // ---------- Catálogos ----------

  static Future<void> crearCategoria(String nombre, String? descripcion) async {
    await _cliente.from('categorias').insert({
      'nombre': nombre,
      'descripcion': descripcion,
    });
  }

  static Future<void> actualizarCategoria(
    int id,
    String nombre,
    String? descripcion,
  ) async {
    await _cliente.from('categorias').update({
      'nombre': nombre,
      'descripcion': descripcion,
    }).eq('id', id);
  }

  static Future<void> eliminarCategoria(int id) async {
    await _cliente.from('categorias').delete().eq('id', id);
  }

  static Future<void> crearSede(String nombre, String? direccion) async {
    await _cliente.from('sedes').insert({
      'nombre': nombre,
      'direccion': direccion,
    });
  }

  static Future<void> actualizarSede(
    int id,
    String nombre,
    String? direccion,
  ) async {
    await _cliente.from('sedes').update({
      'nombre': nombre,
      'direccion': direccion,
    }).eq('id', id);
  }

  static Future<void> eliminarSede(int id) async {
    await _cliente.from('sedes').delete().eq('id', id);
  }

  static Future<void> crearUbicacion(
    int sedeId,
    String nombre,
    String? descripcion,
  ) async {
    await _cliente.from('ubicaciones').insert({
      'sede_id': sedeId,
      'nombre': nombre,
      'descripcion': descripcion,
    });
  }

  static Future<void> actualizarUbicacion(
    int id,
    int sedeId,
    String nombre,
    String? descripcion,
  ) async {
    await _cliente.from('ubicaciones').update({
      'sede_id': sedeId,
      'nombre': nombre,
      'descripcion': descripcion,
    }).eq('id', id);
  }

  static Future<void> eliminarUbicacion(int id) async {
    await _cliente.from('ubicaciones').delete().eq('id', id);
  }

  static Future<void> crearResponsable({
    required String numeroEmpleado,
    required String nombre,
    String? departamento,
    String? correo,
  }) async {
    await _cliente.from('responsables').insert({
      'numero_empleado': numeroEmpleado,
      'nombre': nombre,
      'departamento': departamento,
      'correo': correo,
    });
  }

  static Future<void> actualizarResponsable({
    required int id,
    required String numeroEmpleado,
    required String nombre,
    String? departamento,
    String? correo,
  }) async {
    await _cliente.from('responsables').update({
      'numero_empleado': numeroEmpleado,
      'nombre': nombre,
      'departamento': departamento,
      'correo': correo,
    }).eq('id', id);
  }

  static Future<void> eliminarResponsable(int id) async {
    await _cliente.from('responsables').delete().eq('id', id);
  }

  // ---------- Errores ----------

  // Revisa si el error es de sesión vencida.
  static bool esSesionVencida(Object error) {
    if (error is AuthException) return true;
    if (error is PostgrestException) {
      final texto = '${error.code} ${error.message}'.toLowerCase();
      return texto.contains('pgrst301') ||
          texto.contains('jwt') ||
          texto.contains('session');
    }
    final texto = error.toString().toLowerCase();
    return texto.contains('jwt') || texto.contains('session');
  }

  // Traduce errores de Supabase a mensajes entendibles.
  static String mensajeError(Object error) {
    if (error is Exception) {
      final texto = error.toString().replaceFirst('Exception: ', '');
      if (texto.startsWith('No se puede eliminar')) return texto;
    }

    if (error is PostgrestException) {
      if (error.code == '23505') {
        final texto = error.message.toLowerCase();
        if (texto.contains('numero_serie')) {
          return 'Ya existe un equipo con ese número de serie.';
        }
        if (texto.contains('codigo')) {
          return 'Ya existe un registro con ese código.';
        }
        if (texto.contains('ubicacion')) {
          return 'Ya existe una ubicación con ese nombre en la sede.';
        }
        if (texto.contains('numero_empleado')) {
          return 'Ya existe un responsable con ese número de empleado.';
        }
        return 'Ya existe un registro con esos datos.';
      }

      if (error.code == '23503') {
        return 'No se puede eliminar porque tiene registros relacionados. '
            'Quita primero esas relaciones.';
      }

      if (error.code == '23514') {
        return 'La cantidad no puede ser negativa ni quedar por debajo de cero.';
      }

      if (error.code == '42501' ||
          error.message.toLowerCase().contains('no autorizado') ||
          error.message.toLowerCase().contains('permission denied')) {
        return 'No tienes permiso para esta operación. Revisa tu autorización '
            'y las políticas de Supabase.';
      }

      if (error.code == 'P0001') return error.message;

      if (error.code == 'PGRST116') {
        return 'El registro ya no existe. Actualiza la lista.';
      }

      if (error.code == 'PGRST301' ||
          error.message.toLowerCase().contains('jwt')) {
        return 'Tu sesión venció. Vuelve a iniciar sesión.';
      }

      return 'Supabase respondió con un error. Revisa los permisos e '
          'inténtalo de nuevo.';
    }

    if (error is AuthException) {
      return 'Tu sesión venció. Vuelve a iniciar sesión.';
    }

    if (error is TimeoutException) {
      return 'La operación tardó demasiado. Revisa tu conexión.';
    }

    return 'No se pudo conectar con Supabase. Revisa tu internet.';
  }
}
