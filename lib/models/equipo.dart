// Datos de un equipo del inventario.
class Equipo {
  final int? id;
  final int? categoriaId;
  final int? ubicacionId;
  final int? responsableId;
  final DateTime? fechaRegistro;

  final String codigo;
  final String nombre;
  final String categoria;
  final String marca;
  final String modelo;
  final String numeroSerie;
  final String ubicacion;
  final String sede;
  final String estado;
  final String? observaciones;
  final String? responsable;

  const Equipo({
    this.id,
    this.categoriaId,
    this.ubicacionId,
    this.responsableId,
    this.fechaRegistro,
    required this.codigo,
    required this.nombre,
    required this.categoria,
    required this.marca,
    required this.modelo,
    required this.numeroSerie,
    required this.ubicacion,
    required this.sede,
    required this.estado,
    this.observaciones,
    this.responsable,
  });

  // Supabase a veces manda un join como mapa y a veces como lista.
  static Map<String, dynamic>? _mapa(dynamic valor) {
    if (valor is Map<String, dynamic>) return valor;
    if (valor is List && valor.isNotEmpty && valor.first is Map<String, dynamic>) {
      return valor.first as Map<String, dynamic>;
    }
    return null;
  }

  // Convierte la fila de Supabase en un objeto Equipo.
  factory Equipo.fromJson(Map<String, dynamic> json) {
    final categoriaDatos = _mapa(json['categorias']);
    final ubicacionDatos = _mapa(json['ubicaciones']);
    final sedeDatos = _mapa(ubicacionDatos?['sedes']);
    final responsableDatos = _mapa(json['responsables']);

    return Equipo(
      id: (json['id'] as num?)?.toInt(),
      categoriaId: (json['categoria_id'] as num?)?.toInt(),
      ubicacionId: (json['ubicacion_id'] as num?)?.toInt(),
      responsableId: (json['responsable_id'] as num?)?.toInt(),
      fechaRegistro: DateTime.tryParse(
        json['fecha_registro'] as String? ?? '',
      )?.toLocal(),
      codigo: json['codigo'] as String,
      nombre: json['nombre'] as String,
      categoria: categoriaDatos?['nombre'] as String? ?? '',
      marca: json['marca'] as String,
      modelo: json['modelo'] as String,
      numeroSerie: json['numero_serie'] as String? ?? '',
      ubicacion: ubicacionDatos?['nombre'] as String? ?? '',
      sede: sedeDatos?['nombre'] as String? ?? '',
      estado: json['estado'] as String,
      observaciones: json['observaciones'] as String?,
      responsable: responsableDatos?['nombre'] as String?,
    );
  }

  // Texto corto para mostrar la sede y la ubicación juntas.
  String get lugar {
    if (sede.isEmpty) return ubicacion;
    if (ubicacion.isEmpty) return sede;
    return '$sede · $ubicacion';
  }
}
